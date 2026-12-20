// SPDX-FileCopyrightText: 2026 jedace07
// SPDX-License-Identifier: GPL-2.0-or-later

#include "update_timer.h"
#include "k_config.h"
#include <QProcess>
#include <QRegularExpression>
#include <QtConcurrentRun>

static UpdateTimer::State timerState(const QString &unit)
{
    QProcess process;
    process.start(u"systemctl"_s, {u"is-enabled"_s, u"--"_s, unit});
    if (!process.waitForFinished() || process.exitStatus() != QProcess::NormalExit)
        return UpdateTimer::Unavailable;

    // A disabled timer also gives a nonzero exit code. Only offer states we can toggle.
    const auto state = process.readAllStandardOutput().trimmed();
    if (state == "enabled")
        return UpdateTimer::Enabled;
    if (state == "disabled")
        return UpdateTimer::Disabled;
    return UpdateTimer::Unavailable;
}

void UpdateTimer::refresh()
{
    run(std::nullopt);
}

void UpdateTimer::setEnabled(bool enabled)
{
    if (m_state != Unavailable && enabled != (m_state == Enabled))
        run(enabled);
}

void UpdateTimer::run(std::optional<bool> requested)
{
    const auto unit = appConfig()->automaticUpdateTimer();
    static const QRegularExpression timerName(u"^[a-zA-Z0-9_:@.-]+\\.timer$"_s);
    if (m_busy || !timerName.match(unit).hasMatch())
        return;

    m_busy = true;
    Q_EMIT busyChanged();

    QtConcurrent::run([unit, requested]() {
        bool success = true;
        if (requested.has_value()) {
            const auto command = *requested ? u"enable"_s : u"disable"_s;
            success = QProcess::execute(u"systemctl"_s, {command, u"--now"_s, u"--"_s, unit}) == 0;
        }

        // Even if starting or stopping the timer fails, systemd may have changed its enablement.
        return std::pair{timerState(unit), success};
    }).then(this, [this, requested](std::pair<State, bool> result) {
        const auto [state, success] = result;
        m_state = state;
        m_busy = false;
        Q_EMIT stateChanged();
        Q_EMIT busyChanged();
        if (requested.has_value() && (!success || state != (*requested ? Enabled : Disabled)))
            Q_EMIT changeFailed();
    });
}
