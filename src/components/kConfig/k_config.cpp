// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

#include "k_config.h"
#include "data.h"
#include <KConfigGroup>
#include <KDesktopFile>
#include <KSharedConfig>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QLoggingCategory>
#include <QStandardPaths>
#include <qjsonarray.h>
#include <qjsonobject.h>

AppConfig::AppConfig()
{
    loadIni();
    loadRebaseTargets();
    loadAppName();
}

void AppConfig::loadIni()
{
    const QString filepath = findConfigFile(u"bazzite-updater/config.ini"_s);
    const QString basePath = QFileInfo(filepath).absolutePath();

    KSharedConfigPtr config = KSharedConfig::openConfig(filepath, KConfig::SimpleConfig);

    for (const QString &group : config->groupList()) {
        const auto map = config->entryMap(group);
        QVariantMap groupMap;

        for (auto it = map.constBegin(); it != map.constEnd(); ++it) {
            QString val = it.value();
            if (val.startsWith(u"./"_s)) {
                val = basePath + val.mid(1);
            }
            groupMap.insert(it.key(), val);
        }

        m_ini.insert(group, groupMap);
    }
}

QStringList stringListFromJsonArray(const QJsonArray &arr)
{
    QStringList res;
    res.reserve(arr.size());
    for (const QJsonValue &v : arr) {
        res.append(v.toString());
    }
    return res;
}

void AppConfig::loadRebaseTargets()
{
    QFile rebaseFile(findConfigFile(u"bazzite-updater/rebase-targets.json"_s));
    if (!rebaseFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        qWarning() << "Failed to open rebase-targets.json";
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(rebaseFile.readAll());
    for (auto val : doc.array()) {
        auto obj = val.toObject();

        const QString url = obj.value(u"url"_s).toString();

        for (auto arr = obj.value(u"images"_s).toArray(); auto val : arr) {
            auto obj = val.toObject();

            const QString name = obj.value(u"name"_s).toString();
            const QStringList features = stringListFromJsonArray(obj.value(u"features"_s).toArray());
            const QStringList tags = stringListFromJsonArray(obj.value(u"tags"_s).toArray());

            rebaseTargets << image(url, name, features, tags);
        }
    }
}

void AppConfig::loadAppName()
{
    m_appName = u"System Updater"_s;

    QString desktopFile = QGuiApplication::desktopFileName();
    if (desktopFile.isEmpty())
        return;

    if (!desktopFile.endsWith(u".desktop"_s))
        desktopFile += u".desktop"_s;

    const QString path = QStandardPaths::locate(QStandardPaths::ApplicationsLocation, desktopFile);
    if (path.isEmpty())
        return;

    KDesktopFile file(path);
    const QString name = file.readName();
    if (!name.isEmpty())
        m_appName = name;
}

QString AppConfig::getValue(const QString &group, const QString &key, const QString &fallback) const
{
    const auto groupIt = m_ini.constFind(group);
    if (groupIt == m_ini.constEnd()) {
        return fallback;
    }

    const QVariantMap groupMap = groupIt.value().toMap();
    const auto keyIt = groupMap.constFind(key);
    return keyIt != groupMap.constEnd() ? keyIt.value().toString() : fallback;
}

bool AppConfig::isTrue(const QString &text) const
{
    return text.compare(u"true"_s, Qt::CaseInsensitive) == 0;
}
