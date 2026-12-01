// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami

import io.github.rfrench3.bazzite_updater
import io.github.rfrench3.controllable as GP

Kirigami.OverlayDrawer {
    id: root

    required property var model
    default property alias extraColumnItems: columnAdditional.data

    property alias buttonClipboard: copy
    property alias buttonClose: closeBtn

    property string includeAtStart: ""

    onOpened: innerRow.forceActiveFocus(Qt.TabFocusReason)

    modal: false
    drawerOpen: UserSettings.preferConsole

    edge: Qt.BottomEdge
    interactiveResizeEnabled: true
    maximumSize: parent.height - Kirigami.Units.gridUnit * 2.5
    preferredSize: parent.height * 0.5

    contentItem: RowLayout {
        id: innerRow
        focus: true

        Keys.onPressed: event => {
            switch (event.key) {
            case GP.GamepadKeys.SECONDARY:
                copy.animateClick();
                event.accepted = true;
                break;
            case GP.GamepadKeys.TERTIARY:
                closeBtn.animateClick();
                event.accepted = true;
                break;
            default:
                // Overlay drawers don't naturally bubble events up to their parent page, so do it manually
                let target = root.parent;
                while (target && !event.accepted) {
                    if (target.Keys) {
                        target.Keys.pressed(event);
                    }
                    target = target.parent;
                }
                break;
            }
        }

        ConsoleView {
            id: consoleView
            model: root.model
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.horizontalStretchFactor: 1
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignTop

            Button {
                id: copy

                Layout.fillWidth: true
                text: i18n("Copy to Clipboard") + GP.Labels.spacer + GP.Labels.west
                onClicked: {
                    root.model.copyToClipboard(root.includeAtStart + "\n");
                    showPassiveNotification(i18n("Text Copied"), Kirigami.short);
                }
            }

            Button {
                id: closeBtn
                Layout.fillWidth: true
                text: i18n("Close") + GP.Labels.spacer + GP.Labels.north
                onClicked: root.close()
            }

            ColumnLayout {
                id: columnAdditional
                Layout.alignment: Qt.AlignTop
            }
        }
    }
}
