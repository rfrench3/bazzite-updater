// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import org.kde.kirigamiaddons.formcard as FC
import io.github.rfrench3.controllable as GP
import io.github.rfrench3.bazzite_updater

FC.FormDelegateCollapsible {
    id: root

    Keys.onPressed: event => {
        if (event.key !== GP.GamepadKeys.BACK)
            return;

        const item = root.Window.activeFocusItem;
        if (!QmlUtils.isDescendentOf(item, root) || item === button)
            return;

        expanded = false;
        button.forceActiveFocus(Qt.TabFocusReason);
        event.accepted = true;
    }
}
