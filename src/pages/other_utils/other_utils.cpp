// SPDX-FileCopyrightText: 2025-2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

#include "other_utils.h"
#include "console.h"
#include "data.h"
#include "k_config.h"
#include "utils.h"

#include <QDate>
#include <QJsonDocument>
#include <QJsonObject>
#include <qjsonparseerror.h>
#include <qjsonvalue.h>
#include <qjsvalue.h>
#include <qlogging.h>
#include <qprocess.h>
#include <qstandardpaths.h>
#include <qtmetamacros.h>

OtherUtilsBackend::OtherUtilsBackend(QObject *parent)
    : QObject(parent)
{
    addToSteamAvailable = QFileInfo(u"/usr/bin/steamos-add-to-steam"_s).isExecutable();

    m_console = new Console::Model(this);
}

// ROLLBACK
void OtherUtilsBackend::rollbackImage(QJSValue callback)
{
    if (!callback.isCallable()) {
        qDebug() << "Callback is not callable, command run refused";
        return;
    }

    if (!appState.allowCommands() || m_console->processRunning) {
        qDebug() << "Command called when not allowed, ignored";
        return;
    }

    appState.setRollbackRunning(true);

    auto cmd = appConfig()->systemRollbackCommand().split(u' ');

    auto onFinish = [=](int exit_code) {
        appState.setRollbackRunning(false);
        if (exit_code == 0)
            appState.setCommandSucceeded(true);

        callback.call({exit_code});
    };

    auto onError = [=, this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            m_console->newLine(i18n("Rollback program was not found or failed to start."), Console::LogLevel::ErrorCritical);

        appState.setRollbackRunning(false);
        callback.call({1});
    };

    m_console->runProcess(cmd, onFinish, onError);
}

void OtherUtilsBackend::addToSteam(QJSValue callback)
{
    if (!callback.isCallable()) {
        qDebug() << "Callback is not callable, command run refused";
        return;
    }

    if (m_console->processRunning) {
        qDebug() << "Command called when not allowed, ignored";
        return;
    }

    const QStringList cmd = {u"/usr/bin/steamos-add-to-steam"_s, QStandardPaths::findExecutable(u"bazzite-updater"_s)};

    auto onFinish = [=, this](int exit_code) {
        if (exit_code == 0)
            m_console->newLine( //
                i18n("If steam is open, you must restart it before %1 will appear in your library.", appConfig()->appName()),
                Console::LogLevel::Info);

        callback.call({exit_code});
    };

    auto onError = [=, this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            m_console->newLine(i18n("steamos-add-to-steam program was not found or failed to start."), Console::LogLevel::ErrorCritical);

        callback.call({1});
    };

    m_console->runProcess(cmd, onFinish, onError);
}

void OtherUtilsBackend::rpmOstreeRemove(QStringList packages, QJSValue callback)
{
    if (!callback.isCallable()) {
        qDebug() << "Callback is not callable, command run refused";
        return;
    }

    if (!appState.allowCommands() || m_console->processRunning) {
        qDebug() << "Command called when not allowed, ignored";
        return;
    }

    QStringList cmd = {u"pkexec"_s, u"rpm-ostree"_s, u"remove"_s, u"--idempotent"_s};
    cmd.append(packages);

    // Don't set commandSucceeded because a user would run this when an update fails and then start an update again
    auto onFinish = [=](int exit_code) {
        appState.setRemoveRunning(false);
        appData->reloadOstree();
        callback.call({exit_code});
    };

    auto onError = [=, this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            m_console->newLine(i18n("rpm-ostree failed to start or was not found."), Console::LogLevel::ErrorCritical);

        appState.setRemoveRunning(false);
        callback.call({1});
    };

    appState.setRemoveRunning(true);
    m_console->runProcess(cmd, onFinish, onError);
}

void OtherUtilsBackend::rpmOstreeReset(QJSValue callback)
{
    if (!callback.isCallable()) {
        qDebug() << "Callback is not callable, command run refused";
        return;
    }

    if (!appState.allowCommands() || m_console->processRunning) {
        qDebug() << "Command called when not allowed, ignored";
        return;
    }

    const QStringList cmd = {u"pkexec"_s, u"rpm-ostree"_s, u"reset"_s};

    // Don't set commandSucceeded because a user would run this when an update fails and then start an update again
    auto onFinish = [=](int exit_code) {
        appState.setResetRunning(false);
        appData->reloadOstree();
        callback.call({exit_code});
    };

    auto onError = [=, this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            m_console->newLine(i18n("rpm-ostree was not found or failed to start."), Console::LogLevel::ErrorCritical);

        appState.setResetRunning(false);
        callback.call({1});
    };

    appState.setResetRunning(true);
    m_console->runProcess(cmd, onFinish, onError);
}
