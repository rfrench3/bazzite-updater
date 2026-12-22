// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <QObject>
#include <QQmlEngine>
#include <QVariantList>
#include <QVariantMap>
#include <optional>

using std::nullopt;
using std::optional;

using namespace Qt::Literals::StringLiterals;

struct image {
    Q_GADGET
    QML_VALUE_TYPE(osImage)

    Q_PROPERTY(QString url MEMBER url CONSTANT)
    Q_PROPERTY(QString name MEMBER name CONSTANT)
    Q_PROPERTY(QStringList features MEMBER features CONSTANT)
    Q_PROPERTY(QStringList tags MEMBER tags CONSTANT)
    Q_PROPERTY(QVariant currentTag READ getCurrentTag CONSTANT) // string or null

public:
    image() = default;
    image(const QString &url, const QString &name, const QStringList &features, const QStringList &tags, const optional<QString> &currentTag = nullopt)
        : url(url)
        , name(name)
        , features(features)
        , tags(tags)
        , currentTag(currentTag)
        , valid(true)
    {
    }

    QString url, name;
    QStringList features, tags;
    optional<QString> currentTag;
    bool valid = false;

    QVariant getCurrentTag() const
    {
        return currentTag.has_value() ? QVariant(currentTag.value()) : QVariant();
    }

    explicit operator bool() const
    {
        return valid;
    }
    friend bool operator==(const image &lhs, const image &rhs) = default;
};

class AppConfig : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_DISABLE_COPY_MOVE(AppConfig)
    AppConfig();

public:
    static AppConfig *instance()
    {
        static AppConfig *s_instance = new AppConfig();
        return s_instance;
    }

    static AppConfig *create(QQmlEngine *qmlEngine, QJSEngine *jsEngine)
    {
        Q_UNUSED(jsEngine)
        AppConfig *instancePtr = instance();
        qmlEngine->setObjectOwnership(instancePtr, QQmlEngine::CppOwnership);
        return instancePtr;
    }

    Q_PROPERTY(QList<image> rebaseTargets MEMBER rebaseTargets CONSTANT)
    QList<image> rebaseTargets;

    Q_PROPERTY(QString appName READ appName CONSTANT)
    QString appName() const
    { // sourced from the .desktop file
        return m_appName;
    }

    Q_PROPERTY(QString rssFeedType READ rssFeedType CONSTANT)
    QString rssFeedType() const
    {
        return getValue(u"General"_s, u"rssFeedType"_s, u"atom"_s);
    }

    Q_PROPERTY(QString rssFeed READ rssFeed CONSTANT)
    QString rssFeed() const
    {
        return getValue(u"General"_s, u"rssFeed"_s);
    }

    Q_PROPERTY(bool allowEarlyExit READ allowEarlyExit CONSTANT)
    bool allowEarlyExit() const
    {
        return isTrue(getValue(u"Commands"_s, u"allowEarlyExit"_s, u"false"_s).trimmed());
    }

    Q_PROPERTY(QString systemUpdateCommand READ systemUpdateCommand CONSTANT)
    QString systemUpdateCommand() const
    {
        return getValue(u"Commands"_s, u"systemUpdateCommand"_s);
    }

    Q_PROPERTY(QString systemRollbackCommand READ systemRollbackCommand CONSTANT)
    QString systemRollbackCommand() const
    {
        return getValue(u"Commands"_s, u"systemRollbackCommand"_s);
    }

    Q_PROPERTY(bool rebaseEnabled READ rebaseEnabled CONSTANT)
    bool rebaseEnabled() const
    {
        return isTrue(getValue(u"Rebase"_s, u"enabled"_s, u"false"_s).trimmed());
    }

    Q_PROPERTY(QString automaticUpdateTimer READ automaticUpdateTimer CONSTANT)
    QString automaticUpdateTimer() const
    {
        return getValue(u"AutomaticUpdates"_s, u"automaticUpdateTimer"_s).trimmed();
    }

    Q_PROPERTY(bool disableAutoUpdateNotification READ disableAutoUpdateNotification CONSTANT)
    bool disableAutoUpdateNotification() const
    {
        return isTrue(getValue(u"AutomaticUpdates"_s, u"disableAutoUpdateNotification"_s, u"false"_s).trimmed());
    }

    Q_PROPERTY(bool allowChangingAutoUpdates READ allowChangingAutoUpdates CONSTANT)
    bool allowChangingAutoUpdates() const
    {
        return isTrue(getValue(u"AutomaticUpdates"_s, u"allowChangingAutoUpdates"_s, u"false"_s).trimmed());
    }

private:
    QString getValue(const QString &group, const QString &key, const QString &fallback = QString()) const;
    bool isTrue(const QString &text) const;
    void loadIni();
    void loadRebaseTargets();
    void loadAppName();

    QVariantMap m_ini;
    QString m_appName;
};

inline AppConfig *appConfig()
{
    return AppConfig::instance();
}
