// SPDX-FileCopyrightText: 2025-2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <KLocalizedString>
#include <QClipboard>
#include <QFileInfo>
#include <QJSValue>
#include <QProcess>
#include <QQmlEngine>
#include <qcontainerfwd.h>
#include <qjsvalue.h>
#include <qqmlintegration.h>
#include <qtmetamacros.h>

#include "console.h"

using namespace Qt::Literals::StringLiterals;

class OtherUtilsBackend : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_DISABLE_COPY_MOVE(OtherUtilsBackend)
    OtherUtilsBackend(QObject *parent = nullptr);

public: // singleton methods
    static OtherUtilsBackend *instance()
    {
        static OtherUtilsBackend *s_instance = new OtherUtilsBackend();
        return s_instance;
    }

    static OtherUtilsBackend *create(QQmlEngine *qmlEngine, QJSEngine *jsEngine)
    {
        Q_UNUSED(jsEngine)
        OtherUtilsBackend *instancePtr = instance();
        qmlEngine->setObjectOwnership(instancePtr, QQmlEngine::CppOwnership);
        return instancePtr;
    }

    Q_PROPERTY(Console::Model *consoleModel MEMBER m_console CONSTANT)

public:
    bool commandInProgress = false;

    Q_INVOKABLE void rollbackImage(QJSValue callback);

    Q_INVOKABLE void rpmOstreeRemove(QStringList packages, QJSValue callback);

    Q_INVOKABLE void rpmOstreeReset(QJSValue callback);

    bool addToSteamAvailable = false;
    Q_PROPERTY(bool addToSteamAvailable MEMBER addToSteamAvailable CONSTANT)
    Q_INVOKABLE void addToSteam(QJSValue callback);

    Console::Model *m_console;
};
