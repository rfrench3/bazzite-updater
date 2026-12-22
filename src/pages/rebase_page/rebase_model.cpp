// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

#include "rebase_model.h"
#include "console.h"
#include "data.h"
#include "k_config.h"
#include "utils.h"
#include <qcontainerfwd.h>
#include <qguiapplication.h>
#include <qhashfunctions.h>
#include <qjsengine.h>
#include <qjsonarray.h>
#include <qjsondocument.h>
#include <qjsonobject.h>
#include <qjsonvalue.h>
#include <qjsvalue.h>
#include <qprocess.h>
#include <qqmlengine.h>
#include <qtconcurrentrun.h>
#include <qvariant.h>

QStringList listFromSet(QStringSet set)
{
    QStringList list;
    list.reserve(set.size());
    for (auto item : set)
        list.append(item);
    return list;
}
QStringSet setFromList(QStringList list)
{
    QStringSet set;
    set.reserve(list.size());
    for (auto item : list)
        set.insert(item);
    return set;
}

// TODO: pass around the image as the actual image data type instead of parsing strings
RebaseModel::RebaseModel()
{
    m_console = new Console::Model(this);

    const auto currentDep = appData->getOstree().getCurrentDeployment();

    // look for currentImage to set features and tags
    for (const image &img : appConfig()->rebaseTargets) {
        if (u"%1/%2"_s.arg(img.url, img.name) != currentDep.image)
            continue;

        int sep = currentDep.image.lastIndexOf(u'/');
        currentImage = image(currentDep.image.left(sep), currentDep.imageName, img.features, img.tags, currentDep.tag);
        break;
    }

    for (const image &img : appConfig()->rebaseTargets) {
        for (auto feature : img.features)
            allFeatures.insert(feature);

        // current image is displayed separately
        if (img.url == currentImage.url && img.name == currentImage.name)
            continue;

        bool currentGnome = currentImage.features.contains(u"gnome"_s);
        bool currentKde = currentImage.features.contains(u"kde"_s);
        bool imgGnome = img.features.contains(u"gnome"_s);
        bool imgKde = img.features.contains(u"kde"_s);

        // stop rebasing between kde and gnome due to the many issues it causes
        if ((currentKde && imgGnome) || (currentGnome && imgKde))
            continue;

        targets.append(img);
    }

    filtered = targets;
}

void RebaseModel::setFeatures(QStringList features)
{
    m_features.clear();
    m_features = setFromList(features);

    updateFiltered();
    Q_EMIT featuresChanged();
}

void RebaseModel::updateFiltered()
{
    filtered.clear();

    if (m_features.isEmpty()) {
        filtered = targets;
    } else {
        for (const image &img : targets) {
            QStringSet feats;
            for (auto item : img.features)
                feats.insert(item);
            if (feats.contains(m_features))
                filtered.append(img);
        }
    }

    Q_EMIT filteredChanged();
}

void RebaseModel::runRebase(QString image, QJSValue callback = QJSValue())
{
    if (!appState.allowCommands()) {
        return;
    }

    checkRebaseProgram();

    if (rebaseProgram == UNDEFINED) {
        callback.call({1});
        return;
    }

    auto onFinish = [=, this](int exit_code) {
        const auto conclude = [=](int code, bool command) {
            callback.call({code});
            appState.setRebaseRunning(false);
            appState.setCommandSucceeded(command);
            return;
        };

        // Check for errors
        if (exit_code != 0) {
            conclude(1, false);
            qWarning() << "Rebase failed with exit code " << exit_code;
            m_console->newLine(u"The rebase has failed. Read the above output for more details."_s, Console::LogLevel::Error);
            return;
        }
        conclude(0, true);
    };

    auto onError = [=](QProcess::ProcessError error) {
        qWarning() << "Rebase errored with ProcessError " << error;
        callback.call({1});
        appState.setRebaseRunning(false);
    };

    appState.setRebaseRunning(true);

    // TODO: ideally this would use run0
    // https://github.com/bootc-dev/bootc/issues/2422
    QStringList program{u"pkexec"_s};

    if (rebaseProgram == RPM_OSTREE) {
        if (!image.contains(u"://"_s) && !image.startsWith(u"ostree-"_s))
            image.prepend(u"ostree-image-signed:docker://"_s);
        program << u"rpm-ostree rebase %1"_s.arg(image);
    } else {
        if (image.contains(u"docker://"_s))
            image = image.mid(image.indexOf(u"docker://"_s) + 9);
        program << u"bootc switch --enforce-container-sigpolicy %1"_s.arg(image);
    }

    // TODO: potentially try the default "bazzite" password before prompting user, if possible?
    m_console->runProcess(program, onFinish, onError);
}

// TODO: Move to src/components/data and make async
void RebaseModel::checkRebaseProgram()
{
    const bool hasBootc = !QStandardPaths::findExecutable(QStringLiteral("bootc")).isEmpty();
    const bool hasRpmOstree = !QStandardPaths::findExecutable(QStringLiteral("rpm-ostree")).isEmpty();

    if (!hasBootc && !hasRpmOstree) {
        rebaseProgram = UNDEFINED;
        return;
    }
    if (hasBootc && !hasRpmOstree) {
        rebaseProgram = BOOTC;
        return;
    }
    if (!hasBootc && hasRpmOstree) {
        rebaseProgram = RPM_OSTREE;
        return;
    }

    // Avoids bootc status needing root privileges
    const bool hasBootcHelper = !QStandardPaths::findExecutable(QStringLiteral("bootc-status-json")).isEmpty();

    QProcess proc;

    if (hasBootcHelper)
        proc.start(QStringLiteral("bootc-status-json"));
    else
        proc.start(QStringLiteral("run0"), {QStringLiteral("bootc"), QStringLiteral("status"), QStringLiteral("--json")});

    bool bootedIncompatible = false;
    if (proc.waitForStarted() && proc.waitForFinished(-1) && proc.exitCode() == 0) {
        const QByteArray out = proc.readAllStandardOutput();

        const QJsonObject booted = QJsonDocument::fromJson(out).object().value(u"status").toObject().value(u"booted").toObject();
        const QJsonValue incompatible = booted.value(u"incompatible");
        bootedIncompatible = incompatible.isBool() && incompatible.toBool();
    }

    rebaseProgram = bootedIncompatible ? RPM_OSTREE : BOOTC;
}

void RebaseModel::getAllTags(QString url, QJSValue callback)
{
    if (QStandardPaths::findExecutable(u"skopeo"_s).isEmpty()) {
        callback.call({1});
        return;
    }

    if (!url.contains(u"docker://"_s))
        url = u"docker://"_s + url;
    else
        url = url.mid(url.indexOf(u"docker://"_s));

    QtConcurrent::run([url]() {
        QProcess proc;
        proc.start(u"skopeo"_s, {u"list-tags"_s, url});
        proc.waitForFinished();

        if (proc.exitCode() != 0)
            return QJsonArray();

        auto doc = QJsonDocument::fromJson(proc.readAllStandardOutput());

        auto result = doc.object().value(u"Tags"_s).toArray();

        for (auto it = result.begin(); it != result.end();) {
            if (it->toString().startsWith(u"sha256"_s)) {
                it = result.erase(it); // Erase returns the iterator to the next element
            } else {
                ++it;
            }
        }

        return result;
    }).then(this, [callback](QJsonArray result) {
        if (result.isEmpty())
            callback.call({1});
        else {
            QJsonDocument doc(result);
            QByteArray jsonString = doc.toJson(QJsonDocument::Compact);

            callback.call(QJSValueList({QString::fromUtf8(jsonString)}));
        }
    });
}
