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
    required property bool pageFocus

    default property alias extraColumnItems: columnAdditional.data

    property alias buttonClipboard: copy
    property alias buttonClose: closeBtn

    property string includeAtStart: ""

    modal: false
    drawerOpen: UserSettings.preferConsole

    edge: Qt.BottomEdge
    interactiveResizeEnabled: true
    maximumSize: parent.height - Kirigami.Units.gridUnit * 2.5
    preferredSize: parent.height * 0.5

    contentItem: RowLayout {
        id: innerRow

        ConsoleView {
            id: consoleView
            model: root.model
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.horizontalStretchFactor: 1
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignTop

            Shortcut {
                sequences: [StandardKey.Copy, GP.GamepadKeys.toString(GP.GamepadKeys.SECONDARY)]
                enabled: root.drawerOpen && root.pageFocus
                onActivated: copy.animateClick()
            }
            Button {
                id: copy

                Layout.fillWidth: true
                text: i18n("Copy to Clipboard") + GP.Labels.spacer + GP.Labels.secondary
                onClicked: {
                    root.model.copyToClipboard(root.includeAtStart + "\n");
                    showPassiveNotification(i18n("Text Copied"), Kirigami.short);
                }
                // animateClick gives the button focus, which interferes with the location of focus
                focusPolicy: Qt.NoFocus
            }

            Shortcut {
                sequences: [GP.GamepadKeys.toString(GP.GamepadKeys.TERTIARY)]
                enabled: root.drawerOpen && root.pageFocus
                onActivated: closeBtn.animateClick()
            }
            Button {
                id: closeBtn
                Layout.fillWidth: true
                text: i18n("Close") + GP.Labels.spacer + GP.Labels.tertiary
                onClicked: root.close()

                focusPolicy: Qt.NoFocus
            }

            ColumnLayout {
                id: columnAdditional
                Layout.alignment: Qt.AlignTop
            }
        }
    }
}
