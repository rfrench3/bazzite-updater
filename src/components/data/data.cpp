// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

#include "data.h"
#include <KAboutData>
#include <algorithm>
#include <qchar.h>
#include <qcontainerfwd.h>
#include <qjsonobject.h>
#include <qlogging.h>
#include <qtconcurrentrun.h>
#include <qtmetamacros.h>

// mimic basic jq json pathing
QJsonValue jq(const QJsonValue &root, QStringView path)
{
    QJsonValue cur = root;
    for (const QStringView key : path.tokenize(u'.', Qt::SkipEmptyParts))
        cur = cur.toObject().value(key);
    return cur;
}

AppData::AppData(QObject *parent)
    : QObject(parent)
{
    reloadOstree();
    loadBestDrivers();
    loadOsRelease();
    loadStorageSpace();
    loadUblueImageInfo();
};

StorageSpace StorageSpace::load()
{
    for (const QString &path : {u"/sysroot"_s, u"/var"_s}) {
        if (!QDir(path).exists())
            continue;

        QStorageInfo info(path);
        if (!info.isValid() || !info.isReady())
            continue;

        return StorageSpace{info.bytesTotal(), info.bytesTotal() - info.bytesFree()};
    }
    return {};
}

void AppData::loadStorageSpace()
{
    QtConcurrent::run([]() {
        return StorageSpace::load();
    }).then(this, [this](StorageSpace data) {
        storageSpace = data;
        Q_EMIT storageSpaceChanged();
    });
}

// (ex: u"config.ini"_s) Returns the full path to the config file that should be used.
QString findConfigFile(const QString &filename)
{
    QStringList bases;

    /* do NOT check the home config path. Any app with home folder access could
     * run arbitrary code in place of the normal system update. Only look for
     * configs in the standard places under /etc and /usr
     */

    bases.append({u"/etc/teal-updater"_s, //
                  u"/etc/bazzite-updater"_s,
                  u"/usr/local/etc/teal-updater"_s,
                  u"/usr/local/etc/bazzite-updater"_s,
                  u"/usr/share/teal-updater"_s,
                  u"/usr/share/bazzite-updater"_s,
                  u"/usr/etc/teal-updater"_s,
                  u"/usr/etc/bazzite-updater"_s});

    // append XDG_CONFIG_DIRS last because any user (or malicious program run by the user) can change it
    const QStringList xdg_dirs = qEnvironmentVariable("XDG_CONFIG_DIRS").split(u':', Qt::SkipEmptyParts);
    if (xdg_dirs.isEmpty()) {
        bases.append(u"/etc/xdg/teal-updater"_s);
        bases.append(u"/etc/xdg/bazzite-updater"_s);
    } else {
        for (const QString &dir : xdg_dirs) {
            bases.append(dir + u"/teal-updater"_s);
            bases.append(dir + u"/bazzite-updater"_s);
        }
    }

    for (const QString &dir : bases) {
        const QString path = QDir(dir).filePath(filename);
        QFile file(path);

        if (file.exists()) {
            if (file.open(QIODevice::ReadOnly))
                return path;
            else
                qWarning() << "Config found at " << path << " but could not open: " << file.errorString();
        }
    }
    qWarning() << "App Config file not found: " << filename;
    return u""_s;
}

void AppData::loadBestDrivers()
{
    QtConcurrent::run([]() {
        return GpuDrivers::load();
    }).then(this, [this](GpuDrivers g) {
        this->gpu = std::move(g);
        Q_EMIT gpuChanged();
    });
}

GpuDrivers GpuDrivers::load()
{
    const auto path = u"/usr/libexec/bazzite-detect-nvidia-support-status"_s;

    if (!QFile::exists(path))
        return {};

    GpuDrivers result;

    QProcess proc;

    proc.start(path);
    if (!proc.waitForFinished(15000) || proc.exitStatus() != QProcess::NormalExit || proc.exitCode() != 0)
        return {};

    QString output = QString::fromUtf8(proc.readAllStandardOutput()).trimmed();

    if (output == u"supported"_s)
        result.best = Gpu::Drivers::NVIDIA_OPEN;
    else if (output == u"legacy"_s)
        result.best = Gpu::Drivers::NVIDIA;
    else if (output == u"unsupported"_s)
        result.best = Gpu::Drivers::UNSUPPORTED;
    else if (output.isEmpty())
        result.best = Gpu::Drivers::BASE;
    else
        result.best = Gpu::Drivers::UNKNOWN;

    return result;
}

void AppData::reloadOstree(QJSValue callback)
{
    if (ostreeStatus.loading)
        return;

    ostreeStatus.loading = true;
    QtConcurrent::run([]() {
        return Ostree::load();
    })
        .then(this,
              [this, callback](Ostree os) {
                  if (os != Ostree()) {
                      this->ostree = std::move(os);
                      Q_EMIT ostreeChanged();
                      this->ostreeStatus.succeeded = true;
                  }
                  this->ostreeStatus.loading = false;
                  if (callback.isCallable())
                      callback.call();
              })
        .onCanceled(this, [this, callback]() {
            this->ostreeStatus.loading = false;
            if (callback.isCallable())
                callback.call();
        });
}

QJsonObject runJson(const QString &program, const QStringList &args)
{
    QProcess proc;
    proc.start(program, args);

    if (!proc.waitForStarted(5000)) {
        qWarning() << "Failed to start process:" << program << args << "| Error:" << proc.errorString();
        return {};
    }

    if (!proc.waitForFinished(15000)) {
        qWarning() << "Process timed out after 15s:" << program << args;
        proc.kill();
        return {};
    }

    if (proc.exitStatus() != QProcess::NormalExit || proc.exitCode() != 0) {
        const QString stdErr = QString::fromUtf8(proc.readAllStandardError()).trimmed();
        qWarning() << "Process exited with error:" << program << args << "| Exit status:" << proc.exitStatus() << "| Exit code:" << proc.exitCode()
                   << "| stderr:" << stdErr;
        return {};
    }

    return QJsonDocument::fromJson(proc.readAllStandardOutput()).object();
}

// ostree-image-signed:docker://ghcr.io/ublue-os/bazzite-dx:testing
//   => transport=ostree-image-signed:docker://, image=ghcr.io/ublue-os/bazzite-dx, imageName=bazzite-dx, tag=testing
void parseImageReference(OstreeDeployment &dep, const QString &ref)
{
    static const QRegularExpression regex(uR"(^(?:.*://|ostree-[^:]+:)?(?<image>(?:.*/)?(?<name>[^/:@]+))(?::(?<tag>[^/@]+))?(?:@.*)?$)"_s);

    dep.containerImageReference = ref;
    if (const QRegularExpressionMatch match = regex.match(ref); match.hasMatch()) {
        dep.transport = match.captured(u"transport"_s);
        dep.image = match.captured(u"image"_s);
        dep.imageName = match.captured(u"name"_s);
        dep.tag = match.captured(u"tag"_s);
    }
}

Ostree loadRpmOstree()
{
    const QJsonObject root = runJson(u"rpm-ostree"_s, {u"status"_s, u"--json"_s});
    const auto arr = root.value(u"deployments"_s).toArray();

    if (arr.isEmpty())
        return {};

    Ostree result;
    result.valid = true;
    for (const QJsonValue &v : arr) {
        const QJsonObject d = v.toObject();
        OstreeDeployment dep;
        dep.isValid = true;
        dep.isCurrent = d.value(u"booted"_s).toBool();
        dep.isStaged = d.value(u"staged"_s).toBool();
        dep.version = d.value(u"version"_s).toString();

        parseImageReference(dep, d.value(u"container-image-reference"_s).toString());

        for (const QJsonValue &p : d.value(u"requested-packages"_s).toArray())
            dep.layeredPackages << p.toString();
        for (const QJsonValue &p : d.value(u"requested-local-packages"_s).toArray())
            dep.layeredPackages << p.toString();
        result.deployments << dep;
    }
    return result;
}

Ostree loadBootc()
{
    Ostree result;

    // TODO: bootc status needs root
    //       Also review the aurora update script for handling this
    // https://github.com/get-aurora-dev/common/blob/f813004dd14804a674ea22f45dd538f0d4b56f08/system_files/shared/usr/share/ublue-os/just/update.just#L54
    const QJsonObject status = runJson(u"bootc"_s, {u"status"_s, u"--json"_s}).value(u"status"_s).toObject();

    // bootc reports up to three slots, each an object or null.
    // Same order as rpm-ostree: staged, booted, rollback.
    auto add = [&](const QString &key, bool current, bool staged) {
        const QJsonValue val = status.value(key);
        if (!val.isObject())
            return;

        const QJsonObject obj = val.toObject();
        const QString ref = jq(obj, u".image.image.image"_s).toString();

        OstreeDeployment dep;
        dep.isCurrent = current;
        dep.isStaged = staged;
        dep.version = jq(obj, u".image.version"_s).toString();
        dep.isValid = !obj.value(u"incompatible"_s).toBool() && !ref.isEmpty();
        if (!ref.isEmpty()) {
            parseImageReference(dep, ref);
            dep.transport = jq(obj, u".image.image.transport"_s).toString();
        }

        result.deployments << dep;
    };

    add(u"staged"_s, false, true);
    add(u"booted"_s, true, false);
    add(u"rollback"_s, false, false);

    result.valid = std::ranges::any_of(result.deployments, &OstreeDeployment::isValid);
    return result;
}

Ostree Ostree::load()
{
    if (!QStandardPaths::findExecutable(u"rpm-ostree"_s).isEmpty())
        return loadRpmOstree();
    if (!QStandardPaths::findExecutable(u"bootc"_s).isEmpty())
        return loadBootc();
    return {};
}

void AppData::loadOsRelease()
{
    if (osReleaseStatus.loading)
        return;

    osReleaseStatus.loading = true;
    QtConcurrent::run([this]() {
        QJsonObject data;

        // load /usr/lib/os-release and then override it with anything in /etc/os-release
        for (const auto &path : {u"/usr/lib/os-release"_s, u"/etc/os-release"_s}) {
            QFile file(path);

            if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
                continue;

            while (!file.atEnd()) {
                const QByteArray arr = file.readLine();
                const auto line = QString::fromUtf8(arr).trimmed();

                if (line.isEmpty() || line.startsWith(u'#'))
                    continue;

                int split = line.indexOf(u'=');
                if (split == -1)
                    continue;

                auto key = line.left(split);
                auto value = line.mid(split + 1);

                // Remove surrounding quotations, if there are any
                if (value.length() >= 2 && ((value.startsWith(u'"') && value.endsWith(u'"')) || (value.startsWith(u'\'') && value.endsWith(u'\'')))) {
                    value = value.sliced(1, value.length() - 2);
                }

                data.insert(key, value);
            }
        }

        loadAboutDataOs(data);

        return data;
    })
        .then(this,
              [this](QJsonObject data) {
                  if (data != QJsonObject()) {
                      this->osRelease = std::move(data);
                      Q_EMIT osReleaseChanged();
                      this->osReleaseStatus.succeeded = true;
                  }
                  this->osReleaseStatus.loading = false;
                  Q_EMIT aboutDataOsChanged();
              })
        .onCanceled(this, [this]() {
            this->osReleaseStatus.loading = false;
            Q_EMIT aboutDataOsChanged();
        });
}

void AppData::loadAboutDataOs(const QJsonObject &osRelease)
{
    aboutDataOsStatus.loading = true;

    QFile aboutData(findConfigFile(u"KAboutData_OS.json"_s));
    if (!aboutData.open(QIODevice::ReadOnly | QIODevice::Text)) {
        qWarning() << "Failed to open KAboutData_OS";
        aboutDataOs[u"displayName"_s] = u"Failed to fetch information."_s;
    } else {
        QByteArray file = aboutData.readAll();
        QJsonDocument doc = QJsonDocument::fromJson(file);
        aboutDataOs = doc.object();

        // Replace "%OsRelease.VARIABLE" and "%CurrentYear" placeholders
        static constexpr QStringView osReleasePrefix = u"%OsRelease.";
        static constexpr auto currentYearPlaceholder = "%CurrentYear"_L1;
        const QString currentYear = QString::number(QDate::currentDate().year());

        for (auto it = aboutDataOs.begin(); it != aboutDataOs.end(); ++it) {
            if (!it.value().isString())
                continue;

            QString value = it.value().toString();
            if (value.startsWith(osReleasePrefix)) {
                const QStringView varName = QStringView{value}.sliced(osReleasePrefix.size());
                if (osRelease.contains(varName))
                    it.value() = osRelease[varName];
                else
                    it.value() = u"Unknown"_s;
            } else if (value.contains(currentYearPlaceholder)) {
                value.replace(currentYearPlaceholder, currentYear);
                it.value() = value;
            }
        }

        // fill licenses
        if (aboutDataOs.contains(u"licenses"_s) && aboutDataOs[u"licenses"_s].isArray()) {
            QJsonArray licenses = aboutDataOs[u"licenses"_s].toArray();
            for (QJsonValueRef license : licenses) {
                QJsonObject licenseObj = license.toObject();

                const QString spdx = licenseObj[u"spdx"_s].toString();
                if (spdx.isEmpty())
                    continue;

                const KAboutLicense kLicense = KAboutLicense::byKeyword(spdx);
                if (kLicense.key() == KAboutLicense::Unknown || kLicense.key() == KAboutLicense::Custom)
                    continue;

                licenseObj[u"name"_s] = kLicense.name(KAboutLicense::FullName);
                licenseObj[u"text"_s] = kLicense.text();
                license = licenseObj;
            }
            aboutDataOs.insert(u"licenses"_s, licenses);
        }

        aboutData.close();
        aboutDataOsStatus.succeeded = true;
    }

    aboutDataOsStatus.loading = false;
}

void AppData::loadUblueImageInfo()
{
    if (ublueImageInfoStatus.loading)
        return;

    ublueImageInfoStatus.loading = true;
    QtConcurrent::run([]() {
        QJsonObject data = {};
        auto file = QFile(u"/usr/share/ublue-os/image-info.json"_s);

        if (file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            QJsonParseError parseError;
            const auto doc = QJsonDocument::fromJson(file.readAll(), &parseError);
            if (parseError.error == QJsonParseError::NoError && doc.isObject()) {
                data = doc.object();
                data.insert(u"valid"_s, true);
            }
        }

        return data;
    })
        .then(this,
              [this](QJsonObject data) {
                  if (!data.isEmpty()) {
                      this->ublueImageInfo = std::move(data);
                      this->ublueImageInfoStatus.succeeded = true;
                  }
                  this->ublueImageInfoStatus.loading = false;
                  Q_EMIT ublueImageInfoChanged();
              })
        .onCanceled(this, [this]() {
            this->ublueImageInfoStatus.loading = false;
            Q_EMIT ublueImageInfoChanged();
        });
}
