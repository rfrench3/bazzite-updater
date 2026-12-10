// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import org.kde.kirigamiaddons.formcard as FC
import io.github.rfrench3.controllable as GP
import io.github.rfrench3.bazzite_updater

FormDelegateCollapsible {
    id: root

    readonly property var focusReason: GP.Gamepad.gamepadActive ? Qt.TabFocusReason : Qt.OtherFocusReason

    Keys.onPressed: event => {
        if (event.key !== GP.GamepadKeys.BACK)
            return;

        const item = root.Window.activeFocusItem;
        if (!QmlUtils.isDescendentOf(item, root) || item === button)
            return;

        expanded = false;
        button.forceActiveFocus(root.focusReason);
        event.accepted = true;
    }
}
