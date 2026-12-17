// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import io.github.rfrench3.bazzite_updater

QQC2.ToolBar {
    id: root

    readonly property real usageRatio: AppData.storageSpace.used / Math.max(1, AppData.storageSpace.total)

    contentItem: Item {
        implicitWidth: centeredRow.implicitWidth
        implicitHeight: centeredRow.implicitHeight

        Row {
            id: centeredRow
            anchors.centerIn: parent
            spacing: Kirigami.Units.gridUnit

            QQC2.Label {
                anchors.verticalCenter: parent.verticalCenter
                // Double arg keeps the confusing "%1%" out of the translation string
                text: i18nc(
                          "progress bar displaying used storage space vs total available space",
                          "System Drive Used (%1)",
                          "%1%".arg(Math.floor(root.usageRatio * 100))
                          )
            }

            QQC2.ProgressBar {
                anchors.verticalCenter: parent.verticalCenter

                value: root.usageRatio

                property color barColor: {
                    const ratio = AppData.storageSpace.used / Math.max(1, AppData.storageSpace.total);
                    if (ratio > 0.9)
                        return root.Kirigami.Theme.negativeTextColor;
                    if (ratio > 0.7)
                        return root.Kirigami.Theme.neutralTextColor;
                    return root.Kirigami.Theme.highlightColor;
                }

                Behavior on barColor {
                    ColorAnimation {
                        duration: Kirigami.Units.longDuration
                        easing.type: Easing.InOutQuad
                    }
                }

                Behavior on value {
                    NumberAnimation {
                        duration: Kirigami.Units.longDuration
                        easing.type: Easing.InOutQuad
                    }
                }

                Kirigami.Theme.inherit: false
                Kirigami.Theme.highlightColor: barColor
                Kirigami.Theme.focusColor: barColor
                Kirigami.Theme.alternateBackgroundColor: barColor

                palette.highlight: barColor
                palette.dark: barColor
            }
        }
    }
}
