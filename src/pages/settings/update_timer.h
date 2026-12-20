// SPDX-FileCopyrightText: 2026 jedace07
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <QObject>
#include <QQmlEngine>
#include <optional>

class UpdateTimer : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(State state READ state NOTIFY stateChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)

public:
    enum State {
        Unavailable,
        Disabled,
        Enabled
    };
    Q_ENUM(State)

    State state() const
    {
        return m_state;
    }
    bool busy() const
    {
        return m_busy;
    }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setEnabled(bool enabled);

Q_SIGNALS:
    void stateChanged();
    void busyChanged();
    void changeFailed();

private:
    void run(std::optional<bool> requested);

    State m_state = Unavailable;
    bool m_busy = false;
};
