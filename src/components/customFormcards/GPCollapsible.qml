// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Layouts
import io.github.rfrench3.controllable as GP
import io.github.rfrench3.bazzite_updater

FormDelegateCollapsible {
    id: root

    default property alias content: focusContainer.data

    readonly property var focusReason: GP.Gamepad.state !== GP.Gamepad.Inactive ? Qt.TabFocusReason : Qt.OtherFocusReason

    ColumnLayout {
        id: focusContainer
        Layout.fillWidth: true
        spacing: 0
        enabled: root.expanded

        GP.KeyNav.onBack: {
            root.expanded = false;
            root.button.forceActiveFocus(root.focusReason)
        }
    }
}
