#pragma once
#include <QJSEngine>
#include <QObject>
#include <QString>
#include <QVariant>
#include <QVariantMap>
#include <QtQml/qqml.h>

class QTimer;

// Tiny persistent key/value store for runtime state that survives a shell restart
// (wallpaper mode, night light toggle); lives in the XDG state dir, debounced.
class StateStore final : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    static StateStore *create(QQmlEngine *, QJSEngine *) {
        QJSEngine::setObjectOwnership(&instance(), QJSEngine::CppOwnership);
        return &instance();
    }
    static StateStore &instance();

    Q_INVOKABLE QVariant get(const QString &key, const QVariant &fallback = {}) const;
    Q_INVOKABLE void set(const QString &key, const QVariant &value);
    void remove(const QString &key);
    // write a pending change now instead of after the debounce
    Q_INVOKABLE void flush();

private:
    explicit StateStore(QObject *parent = nullptr);
    ~StateStore() override;

    void load();
    void scheduleSave();
    void save();

    QString m_path;
    QVariantMap m_values;
    QTimer *m_saveTimer = nullptr;
};
