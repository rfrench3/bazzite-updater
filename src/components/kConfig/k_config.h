// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <QObject>
#include <QQmlEngine>
#include <QVariantList>
#include <QVariantMap>

using namespace Qt::Literals::StringLiterals;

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

    Q_PROPERTY(QVariantList rebaseTargets MEMBER rebaseTargets CONSTANT)

    Q_PROPERTY(QString appName READ appName CONSTANT)

    Q_PROPERTY(QString rssFeedType READ rssFeedType CONSTANT)
    Q_PROPERTY(QString rssFeed READ rssFeed CONSTANT)
    Q_PROPERTY(bool allowEarlyExit READ allowEarlyExit CONSTANT)
    Q_PROPERTY(QString systemUpdateCommand READ systemUpdateCommand CONSTANT)
    Q_PROPERTY(QString systemRollbackCommand READ systemRollbackCommand CONSTANT)
    Q_PROPERTY(bool rebaseEnabled READ rebaseEnabled CONSTANT)
    Q_PROPERTY(bool disableAutoUpdateNotification READ disableAutoUpdateNotification CONSTANT)

    QVariantList rebaseTargets;

    QString appName() const
    { // sourced from the .desktop file
        return m_appName;
    }

    QString rssFeedType() const
    {
        return getValue(u"General"_s, u"rssFeedType"_s, u"atom"_s);
    }
    QString rssFeed() const
    {
        return getValue(u"General"_s, u"rssFeed"_s);
    }
    bool allowEarlyExit() const
    {
        return isTrue(getValue(u"Commands"_s, u"allowEarlyExit"_s, u"false"_s).trimmed());
    }
    QString systemUpdateCommand() const
    {
        return getValue(u"Commands"_s, u"systemUpdateCommand"_s);
    }
    QString automaticUpdateTimer() const
    {
        return getValue(u"Commands"_s, u"automaticUpdateTimer"_s).trimmed();
    }
    QString systemRollbackCommand() const
    {
        return getValue(u"Commands"_s, u"systemRollbackCommand"_s);
    }
    bool rebaseEnabled() const
    {
        return isTrue(getValue(u"Rebase"_s, u"enabled"_s, u"false"_s).trimmed());
    }
    bool disableAutoUpdateNotification() const
    {
        return isTrue(getValue(u"Commands"_s, u"disableAutoUpdateNotification"_s, u"false"_s).trimmed());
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
