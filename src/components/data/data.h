// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <qcontainerfwd.h>
#include <qguiapplication.h>
#include <qjsengine.h>
#include <qjsonobject.h>
#include <qjsvalue.h>
#include <qlist.h>
#include <qmetaobject.h>
#include <qobject.h>
#include <qqmlengine.h>
#include <qqmlintegration.h>
#include <qtmetamacros.h>

#include <QtConcurrent>
#include <qtypes.h>

using namespace Qt::StringLiterals;

struct dataStatus {
    bool loading = false;
    bool succeeded = false;
};

namespace Gpu
{
Q_NAMESPACE
QML_ELEMENT

enum class Drivers {
    UNKNOWN = -1,
    BASE,
    NVIDIA,
    NVIDIA_OPEN,
    UNSUPPORTED
};

Q_ENUM_NS(Drivers)
}

struct GpuDrivers {
    Q_GADGET;
    QML_VALUE_TYPE(gpu);

public:
    Gpu::Drivers best = Gpu::Drivers::UNKNOWN;
    Q_PROPERTY(Gpu::Drivers best READ getBest CONSTANT)
    Gpu::Drivers getBest() const
    {
        return best;
    }

    static GpuDrivers load();
};

struct OstreeDeployment {
    Q_GADGET;
    QML_VALUE_TYPE(ostreeDeployment);

public:
    QStringList layeredPackages;
    QString containerImageReference; // e.g. "ostree-image-signed:docker://ghcr.io/ublue-os/bazzite:stable"
    QString transport; // e.g. ostree-image-signed:docker://
    QString image; // e.g. "ghcr.io/ublue-os/bazzite"
    QString imageName; // e.g. "bazzite"
    QString tag; // e.g. "stable"
    QString version; // e.g. "testing-45.20261217.1"
    bool isCurrent = false;
    bool isStaged = false;
    bool isValid = false;

    Q_PROPERTY(QStringList layeredPackages MEMBER layeredPackages CONSTANT)
    Q_PROPERTY(QString containerImageReference MEMBER containerImageReference CONSTANT)
    Q_PROPERTY(QString image MEMBER image CONSTANT)
    Q_PROPERTY(QString imageName MEMBER imageName CONSTANT)
    Q_PROPERTY(QString tag MEMBER tag CONSTANT)
    Q_PROPERTY(QString version MEMBER version CONSTANT)
    Q_PROPERTY(bool isCurrent MEMBER isCurrent CONSTANT)
    Q_PROPERTY(bool isStaged MEMBER isStaged CONSTANT)
    Q_PROPERTY(bool isValid MEMBER isValid CONSTANT)

    bool operator==(const OstreeDeployment &) const = default;
};

struct Ostree {
    Q_GADGET;
    QML_VALUE_TYPE(ostree);

public:
    bool valid = false;
    QList<OstreeDeployment> deployments;
    Q_PROPERTY(QList<OstreeDeployment> deployments READ getDeployments CONSTANT)
    Q_PROPERTY(OstreeDeployment currentDeployment READ getCurrentDeployment CONSTANT)
    Q_PROPERTY(OstreeDeployment stagedDeployment READ getStagedDeployment CONSTANT)
    Q_PROPERTY(bool valid MEMBER valid CONSTANT)
    const QList<OstreeDeployment> &getDeployments() const
    {
        return deployments;
    }
    Q_INVOKABLE bool onLatestDeployment() const
    {
        if (deployments.isEmpty())
            return false;
        return deployments.first().isCurrent;
    }
    const OstreeDeployment getCurrentDeployment() const
    {
        for (const auto &dep : deployments) {
            if (dep.isCurrent)
                return dep;
        }
        return {};
    }
    const OstreeDeployment getStagedDeployment() const
    {
        for (const auto &dep : deployments) {
            if (dep.isStaged)
                return dep;
        }
        return {};
    }

    static Ostree load();
    bool operator==(const Ostree &) const = default;
};

struct StorageSpace {
    Q_GADGET
    QML_VALUE_TYPE(storageSpace)
public:
    qint64 total = 0;
    qint64 used = 0;
    Q_PROPERTY(qint64 total MEMBER total CONSTANT)
    Q_PROPERTY(qint64 used MEMBER used CONSTANT)

    static StorageSpace load();
};

// Asynchronously loads data
class AppData : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_DISABLE_COPY_MOVE(AppData)
    AppData(QObject *parent = nullptr);

public: // singleton methods
    static AppData *instance()
    {
        static AppData *s_instance = new AppData();
        return s_instance;
    }

    static AppData *create(QQmlEngine *qmlEngine, QJSEngine *jsEngine)
    {
        Q_UNUSED(jsEngine)
        AppData *instancePtr = instance();
        qmlEngine->setObjectOwnership(instancePtr, QQmlEngine::CppOwnership);
        return instancePtr;
    }

public:
    Q_PROPERTY(Ostree ostree READ getOstree NOTIFY ostreeChanged)
    const Ostree &getOstree() const
    {
        return ostree;
    }
    Ostree ostree;
    dataStatus ostreeStatus{};
    Q_INVOKABLE void reloadOstree(QJSValue callback = QJSValue());
    Q_SIGNAL void ostreeChanged();

    Q_PROPERTY(GpuDrivers gpu READ getGpu NOTIFY gpuChanged)
    const GpuDrivers &getGpu() const
    {
        return gpu;
    }
    GpuDrivers gpu;
    void loadBestDrivers();
    Q_SIGNAL void gpuChanged();

    //   /etc/os-release
    Q_PROPERTY(QJsonObject osRelease READ getOsRelease NOTIFY osReleaseChanged)
    QJsonObject osRelease;
    dataStatus osReleaseStatus{};
    const QJsonObject &getOsRelease() const
    {
        return osRelease;
    }
    Q_SIGNAL void osReleaseChanged();
    void loadOsRelease();

    // /usr/share/ublue-os/image-info.json
    Q_PROPERTY(QJsonObject ublueImageInfo READ getUblueImageInfo NOTIFY ublueImageInfoChanged)
    QJsonObject ublueImageInfo;
    dataStatus ublueImageInfoStatus{};
    const QJsonObject &getUblueImageInfo() const
    {
        return ublueImageInfo;
    }
    Q_SIGNAL void ublueImageInfoChanged();
    void loadUblueImageInfo();

    // partially depends on os-release, so it runs in that same thread
    Q_PROPERTY(QJsonObject aboutDataOs READ getAboutDataOs NOTIFY aboutDataOsChanged)
    QJsonObject aboutDataOs;
    dataStatus aboutDataOsStatus{};
    const QJsonObject &getAboutDataOs() const
    {
        return aboutDataOs;
    }
    Q_SIGNAL void aboutDataOsChanged();
    void loadAboutDataOs(const QJsonObject &osRelease); // only run after os-release is completed

    Q_PROPERTY(StorageSpace storageSpace READ getStorageSpace NOTIFY storageSpaceChanged)
    StorageSpace storageSpace;
    const StorageSpace &getStorageSpace() const
    {
        return storageSpace;
    }
    Q_SIGNAL void storageSpaceChanged();
    void loadStorageSpace();
};
inline static AppData *appData = AppData::instance();

QJsonObject runJson(const QString &program, const QStringList &args);

// (ex: u"bazzite-updater/config.ini"_s) Returns the full path to the config file that should be used.
QString findConfigFile(const QString &relativePath);
