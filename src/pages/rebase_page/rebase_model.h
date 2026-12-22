// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include "console.h"
#include "k_config.h"

#include <optional>
#include <qcontainerfwd.h>
#include <qjsengine.h>
#include <qjsonarray.h>
#include <qjsonvalue.h>
#include <qobject.h>
#include <qqmlengine.h>
#include <qqmlintegration.h>
#include <qset.h>
#include <qtclasshelpermacros.h>
#include <qtmetamacros.h>
#include <qvariant.h>

using std::nullopt;
using std::optional;
using QStringSet = QSet<QString>;
QStringList listFromSet(QStringSet set);
QStringSet setFromList(QStringList list);

/*
 * TODO: current issues
 * - bootc switch silently continues in the background on app close
 * - rpm-ostree not yet tested
 * - uses pkexec, run0 would be greatly preferable
 * - creates multiple password prompts (check bootc status for bootc compatibility, runs bootc/rpm-ostree rebase which need another)
 */

class RebaseModel : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_DISABLE_COPY_MOVE(RebaseModel)
    RebaseModel();

public: // singleton methods
    static RebaseModel *instance()
    {
        static RebaseModel *s_instance = new RebaseModel();
        return s_instance;
    }

    static RebaseModel *create(QQmlEngine *qmlEngine, QJSEngine *jsEngine)
    {
        Q_UNUSED(jsEngine)
        RebaseModel *instancePtr = instance();
        qmlEngine->setObjectOwnership(instancePtr, QQmlEngine::CppOwnership);
        return instancePtr;
    }

public:
    Console::Model *m_console;
    Q_PROPERTY(Console::Model *consoleModel MEMBER m_console CONSTANT)

    QList<image> targets;
    Q_PROPERTY(QList<image> targets MEMBER targets CONSTANT)

    QList<image> filtered;
    Q_PROPERTY(QList<image> filtered MEMBER filtered NOTIFY filteredChanged)
    Q_SIGNAL void filteredChanged();
    void updateFiltered();

    // obtained from the list of rebase targets and ostree deployment info
    image currentImage;
    Q_PROPERTY(image currentImage MEMBER currentImage CONSTANT)

    enum RebaseProgram {
        UNDEFINED,
        BOOTC,
        RPM_OSTREE
    };
    RebaseProgram rebaseProgram = UNDEFINED;
    void checkRebaseProgram();
    Q_INVOKABLE void runRebase(QString image, QJSValue callback);

    QStringSet allFeatures;
    Q_PROPERTY(QStringList allFeatures READ getAllFeatures CONSTANT)
    QStringList getAllFeatures() const
    {
        return listFromSet(allFeatures);
    }

    // change this to update filtered
    QStringSet m_features;
    Q_PROPERTY(QStringList features READ features WRITE setFeatures NOTIFY featuresChanged)
    QStringList features() const
    {
        return listFromSet(m_features);
    }
    void setFeatures(QStringList val);
    Q_SIGNAL void featuresChanged();

    // use skopeo list-tags and trim sha256 entries
    Q_INVOKABLE void getAllTags(QString url, QJSValue callback = QJSValue());
};
