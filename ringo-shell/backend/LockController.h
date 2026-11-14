#pragma once

#include <QDBusUnixFileDescriptor>
#include <QObject>
#include <QString>
#include <QtQml/qqml.h>

// PAM-backed lock/unlock for the lockscreen: tryUnlock() runs the system-auth
// stack on a worker thread, so the GUI thread never blocks on it.
class LockController final : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool locked READ locked NOTIFY lockedChanged)
    Q_PROPERTY(bool authenticating READ authenticating NOTIFY authenticatingChanged)

public:
    explicit LockController(QObject *parent = nullptr);

    bool locked() const;
    bool authenticating() const;

    // Shows the lockscreen surface; only a successful tryUnlock() dismisses it.
    Q_INVOKABLE void lock();

    // Asynchronous; the outcome arrives once via unlockResult(). Calls made
    // while a conversation is in flight are ignored.
    Q_INVOKABLE void tryUnlock(const QString &password);

    // LockScreen calls this once the compositor reports the lock drawn; a
    // pending suspend may then go ahead.
    Q_INVOKABLE void lockSecured();

signals:
    void lockedChanged();
    void authenticatingChanged();
    // `message` is PAM's own text when it gave one (e.g. a faillock lockout).
    void unlockResult(bool success, const QString &message);

private slots:
    void onPrepareForSleep(bool goingToSleep);

private:
    void takeSleepInhibitor();
    void setLocked(bool on);
    void setAuthenticating(bool on);

    // Runs on the GUI thread; publishes the outcome.
    void finishUnlock(bool success, const QString &message);

    bool m_locked = false;
    bool m_authenticating = false;
    // logind delay lock: holding it makes a suspend wait (up to
    // InhibitDelayMaxSec) until the lock screen is up
    QDBusUnixFileDescriptor m_sleepInhibitor;
    bool m_sleepPending = false;
};
