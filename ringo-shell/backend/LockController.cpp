#include "LockController.h"
#include "StateStore.h"

#include <QByteArray>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDebug>
#include <QMetaObject>
#include <QPointer>
#include <QThreadPool>

#include <security/pam_appl.h>

#include <cstdlib>
#include <cstring>

namespace {

// Answers the password echo-off prompt with the password from tryUnlock();
// other message styles are left to PAM so it can surface them itself.
struct ConversationData {
    const char *password;
};

int conversation(int numMsg, const struct pam_message **msg,
                 struct pam_response **resp, void *data) {
    auto *convData = static_cast<ConversationData *>(data);
    auto *responses = static_cast<struct pam_response *>(
        calloc(static_cast<size_t>(numMsg), sizeof(struct pam_response)));
    if (responses == nullptr) {
        return PAM_BUF_ERR;
    }

    for (int i = 0; i < numMsg; ++i) {
        const int style = msg[i]->msg_style;
        if (style == PAM_PROMPT_ECHO_OFF || style == PAM_PROMPT_ECHO_ON) {
            responses[i].resp = strdup(convData->password);
            if (responses[i].resp == nullptr) {
                for (int j = 0; j < i; ++j) {
                    free(responses[j].resp);
                }
                free(responses);
                return PAM_BUF_ERR;
            }
        }
    }

    *resp = responses;
    return PAM_SUCCESS;
}

// Runs on the calling (worker) thread; `password` is owned and wiped by the caller.
bool authenticate(const QByteArray &user, const QByteArray &password) {
    ConversationData data{password.constData()};
    struct pam_conv conv = {conversation, &data};
    pam_handle_t *handle = nullptr;

    int result = pam_start("system-auth", user.constData(), &conv, &handle);
    if (result != PAM_SUCCESS) {
        return false;
    }

    result = pam_authenticate(handle, 0);
    if (result == PAM_SUCCESS) {
        result = pam_acct_mgmt(handle, 0);
    }

    pam_end(handle, result);
    return result == PAM_SUCCESS;
}

} // namespace

namespace {
// The login session that is locked. A shell reload, restart or crash starts a
// new LockController; it must come back locked instead of opening the session.
// Keyed by session so a fresh login after a reboot is not locked again.
const QString kLockedSessionKey = QStringLiteral("lock.session");
const QString kLogin1Service = QStringLiteral("org.freedesktop.login1");
const QString kLogin1Path = QStringLiteral("/org/freedesktop/login1");
const QString kLogin1Manager = QStringLiteral("org.freedesktop.login1.Manager");
}

LockController::LockController(QObject *parent)
    : QObject(parent) {
    const QString session = QString::fromLocal8Bit(qgetenv("XDG_SESSION_ID"));
    m_locked = !session.isEmpty()
        && StateStore::instance().get(kLockedSessionKey).toString() == session;

    // Lid close, the power menu's Sleep and idle suspend all go through logind.
    QDBusConnection::systemBus().connect(kLogin1Service, kLogin1Path, kLogin1Manager,
        QStringLiteral("PrepareForSleep"), this, SLOT(onPrepareForSleep(bool)));
    takeSleepInhibitor();
}

void LockController::takeSleepInhibitor() {
    if (m_sleepInhibitor.isValid()) return;
    QDBusMessage msg = QDBusMessage::createMethodCall(kLogin1Service, kLogin1Path, kLogin1Manager,
                                                      QStringLiteral("Inhibit"));
    msg << QStringLiteral("sleep") << QStringLiteral("ringo-shell")
        << QStringLiteral("Lock the screen before sleeping") << QStringLiteral("delay");
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(msg), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher *w) {
        w->deleteLater();
        const QDBusPendingReply<QDBusUnixFileDescriptor> reply = *w;
        if (reply.isValid())
            m_sleepInhibitor = reply.value();
        else
            qWarning() << "ringo-shell: no logind sleep inhibitor; the lock screen may draw after resume:"
                       << reply.error().message();
    });
}

void LockController::onPrepareForSleep(bool goingToSleep) {
    if (!goingToSleep) {
        m_sleepPending = false;
        takeSleepInhibitor(); // for the next suspend
        return;
    }
    m_sleepPending = true;
    if (m_locked) {
        lockSecured(); // already up
        return;
    }
    lock(); // LockScreen reports lockSecured() once the compositor has drawn it
}

void LockController::lockSecured() {
    if (!m_sleepPending) return; // an idle lock while awake keeps the inhibitor
    m_sleepInhibitor = QDBusUnixFileDescriptor(); // closing our copy lets logind suspend
}

bool LockController::locked() const {
    return m_locked;
}

bool LockController::authenticating() const {
    return m_authenticating;
}

void LockController::lock() {
    setLocked(true);
}

void LockController::tryUnlock(const QString &password) {
    // Drop rather than stack a second PAM conversation.
    if (m_authenticating) {
        return;
    }

    const QByteArray user = qgetenv("USER");
    if (user.isEmpty() || password.isEmpty()) {
        emit unlockResult(false);
        return;
    }

    setAuthenticating(true);

    // Guard so a late worker result cannot touch a destroyed object.
    QPointer<LockController> guard(this);
    QThreadPool::globalInstance()->start(
        [guard, user, password = password.toUtf8()]() mutable {
            const bool ok = authenticate(user, password);
            // The password copy lives and dies on this worker thread.
            password.fill('\0');

            if (!guard) {
                return;
            }
            QMetaObject::invokeMethod(
                guard.data(),
                [guard, ok]() {
                    if (LockController *self = guard.data()) {
                        self->finishUnlock(ok);
                    }
                },
                Qt::QueuedConnection);
        });
}

void LockController::finishUnlock(bool success) {
    setAuthenticating(false);
    if (success) {
        setLocked(false);
    }
    emit unlockResult(success);
}

void LockController::setLocked(bool on) {
    if (m_locked == on) {
        return;
    }
    m_locked = on;
    StateStore &store = StateStore::instance();
    if (on) store.set(kLockedSessionKey, QString::fromLocal8Bit(qgetenv("XDG_SESSION_ID")));
    else store.remove(kLockedSessionKey);
    store.flush(); // a crash right after locking must still find the lock on disk
    emit lockedChanged();
}

void LockController::setAuthenticating(bool on) {
    if (m_authenticating == on) {
        return;
    }
    m_authenticating = on;
    emit authenticatingChanged();
}
