// SPDX-FileCopyrightText: 2025-2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FC

import io.github.rfrench3.bazzite_updater
import io.github.rfrench3.controllable as GP

// The page is split into a lot of "component" blocks only used once because it is significantly easier to read than a massive nested tree.
Kirigami.ScrollablePage {
    id: page

    // Global drawer gamepad labels are placed in the page titles
    title: GP.Labels.back + GP.Labels.spacer_large + i18n("System Update")

    actions: [
        Kirigami.Action {
            id: updateAction
            text: i18n("Start update") + GP.Labels.spacer + GP.Labels.primary
            shortcut: "Return"
            enabled: AppState.allowCommands && !SystemUpdateBackend.blockUpdate && AppConfig.systemUpdateCommand

            onTriggered: {
                sessionStorage.mainText = i18n("System Updating");

                showPassiveNotification(i18n("Update Started"), Kirigami.short);
                SystemUpdateBackend.runUpdate(callback => {
                    if (callback != 0) {
                        if (consoleDrawer.drawerOpen) {
                            showPassiveNotification(i18n("Update Failed."), Kirigami.short);
                        } else {
                            showPassiveNotification(i18n("Update Failed. Check console for more details."), Kirigami.long, i18n("Open console") + GP.Labels.spacer + GP.Labels.tertiary, () => {
                                toggleConsole.trigger();
                            });
                        }
                        sessionStorage.mainText = "";
                        return;
                    }

                    showPassiveNotification(i18n("Update Succeeded!"), Kirigami.short);
                    sessionStorage.updateCompleted = true;
                    sessionStorage.mainText = i18n("System Updated!");

                    AppData.reloadOstree(() => {
                        if (!AppData.ostree.valid)
                            return;
                        else if (!AppData.ostree.onLatestDeployment())
                            showPassiveNotification(i18n("You must reboot to apply changes."), Kirigami.short);
                        else
                            showPassiveNotification(i18n("No reboot necessary."), Kirigami.short);
                    });
                }, errorMessage => {
                    const dialog = errorDialogComponent.createObject(page, {
                        subtitle: errorMessage
                    });
                    AppDialogManager.show(dialog);
                });
            }
        },
        Kirigami.Action {
            id: toggleConsole
            text: i18n("Toggle Console") + GP.Labels.spacer + GP.Labels.tertiary
            shortcut: "F12"
            onTriggered: {
                // hide notifications when opening the drawer
                if (!consoleDrawer.drawerOpen) {
                    for (let i = 0; i < 5; ++i) {
                        hidePassiveNotification();
                    }
                }

                consoleDrawer.drawerOpen = !consoleDrawer.drawerOpen;
            }
            checked: consoleDrawer.drawerOpen
        }
    ]
    GP.KeyNav.onPrimary: updateAction.trigger()
    GP.KeyNav.onTertiary: toggleConsole.trigger()

    Component {
        id: errorDialogComponent

        AppDialog {
            id: errorDialog
            titleStart: i18n("Update Error")
            standardButtons: Kirigami.Dialog.NoButton

            customFooterActions: [
                Kirigami.Action {
                    id: errorDialogConfirm
                    text: i18n("Ok") + GP.Labels.spacer + GP.Labels.primary

                    onTriggered: errorDialog.accept()
                }
            ]

            onClosed: destroy()
        }
    }
    
    component UpdateHeader: RowLayout {
        Item {
            implicitWidth: Kirigami.Units.gridUnit * 5
            implicitHeight: implicitWidth

            Image {
                anchors.fill: parent
                source: (AppData.aboutDataOs.programLogo) ? "file:/" + AppData.aboutDataOs.programLogo : "qrc:/fallbackLogo"
                sourceSize: Qt.size(width, height)
                antialiasing: true
            }
        }

        Kirigami.Heading {
            text: sessionStorage.mainText || i18n("System Update")
        }
    }
    
    component UpdateTrailing: Loader {
        sourceComponent: {
            if (AppState.updateRunning)
                return busyComponent;
            if (AppState.commandSucceeded)
                return checkmarkComponent;
            return labelComponent;
        }

        Component {
            id: busyComponent
            BusyIndicator {
                running: AppState.updateRunning
            }
        }

        Component {
            id: checkmarkComponent
            Kirigami.Icon {
                source: "checkmark-symbolic"
                visible: sessionStorage.updateCompleted || false
            }
        }

        Component {
            id: labelComponent
            Kirigami.Heading {
                text: GP.Labels.primary
            }
        }
    }
    
    component UpdateFormCard: FC.FormCard {
        id: updateFC

        FC.FormButtonDelegate {
            id: updateButton
            text: i18n("Click to update System Image and Software")
            enabled: updateAction.enabled

            onClicked: updateAction.trigger()

            trailing: UpdateTrailing {}
            trailingLogo.visible: !AppState.updateRunning && !AppState.commandSucceeded

            description: {
                const last_update = i18nc("label, last update to the system.", "Last Update") + ": ";
                if (sessionStorage.updateCompleted)
                    return last_update + i18n("Right now!");

                const date = getDate();
                return date ? last_update + date : "";
            }

            function getDate(): string {
                // 8 digits starting with 202 or 203, not part of a longer digit run
                // TODO: fix this before the year 2040
                let match = /(?:^|\D)(20[23]\d{5})(?!\d)/.exec(AppData.osRelease["VERSION"]);
                if (!match)
                    match = /(?:^|\D)(20[23]\d{5})(?!\d)/.exec(AppData.osRelease["VERSION_ID"]);

                if (!match)
                    return "";

                const year = parseInt(match[1].slice(0, 4), 10);
                const month = parseInt(match[1].slice(4, 6), 10);
                const day = parseInt(match[1].slice(6, 8), 10);

                // Make sure the result is a valid date, not any 8-digit string that happens to start with 202/203
                const date = new Date(year, month - 1, day);
                if (date.getFullYear() !== year || date.getMonth() !== month - 1 || date.getDate() !== day)
                    return "";

                return Qt.formatDate(date, "d MMMM yyyy");
            }
        }

        FormDelegateSeparatorFixed {
            visible: errorUpdateNotFound.visible
        }

        FC.FormTextDelegate {
            id: errorUpdateNotFound
            visible: !AppConfig.systemUpdateCommand
            enabled: visible
            text: i18n("The System Update command is not defined.")
            description: i18n("Make sure the config file (/etc/bazzite-updater/config.ini) is present.")
        }
    }

    component PrimaryColumn: ColumnLayout {
        required property real primaryColumnWidth
        spacing: Kirigami.Units.gridUnit

        UpdateHeader {
            Layout.alignment: Qt.AlignHCenter
        }

        UpdateFormCard {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            // Ensures the card does not act like it is width-constrained
            maximumWidth: primaryColumnWidth - Kirigami.Units.smallSpacing
        }
    }

    // The page can scroll when absolutely necessary, but otherwise smoothly transitions between one and two vertical columns.
    // This would be SIGNIFICANTLY less code if I didn't have the smooth animation, but I think it looks very good!
    Item {
        id: contentWrapper
        implicitWidth: pageContents.implicitWidth
        implicitHeight: pageContents.twoColumns
                    ? Math.max(pageContents.implicitHeight, pageContents.availableHeight)
                    : pageContents.implicitHeight
                height: implicitHeight
    
        GridLayout {
            id: pageContents
    
            readonly property real primaryColumnWidth: Math.max(Kirigami.Units.gridUnit * 19, updateSteps.implicitWidth)
            readonly property real singleColumnHeight: primaryColumn.implicitHeight + (updateSteps.visible ? updateSteps.implicitHeight + rowSpacing : 0)
            readonly property real availableHeight: page.flickable.height - page.flickable.topMargin - page.flickable.bottomMargin - page.topPadding - page.bottomPadding
            readonly property real twoColumnWidth: Math.max(primaryColumn.implicitWidth, primaryColumnWidth) + (updateSteps.visible ? updateSteps.implicitWidth + columnSpacing : 0)
    
            readonly property bool twoColumns: updateSteps.visible && singleColumnHeight > availableHeight && contentWrapper.width >= twoColumnWidth
    
            property bool animateLayout: false
    
            onTwoColumnsChanged: {
                animateLayout = true
                layoutAnimTimer.restart()
            }
    
            Timer {
                id: layoutAnimTimer
                interval: Kirigami.Units.longDuration
                onTriggered: pageContents.animateLayout = false
            }

            // anchor to the top if there's one column, vertically center if there's two
            y: twoColumns ? Math.max(0, (contentWrapper.height - height) / 2) : 0
    
            columns: twoColumns ? 2 : 1
            rowSpacing: Kirigami.Units.gridUnit
            columnSpacing: Kirigami.Units.gridUnit * 2
    
            Item {
                id: primarySlot
                implicitWidth: primaryColumn.implicitWidth
                implicitHeight: primaryColumn.implicitHeight
                Layout.alignment: pageContents.twoColumns ? (Qt.AlignVCenter | Qt.AlignHCenter) : (Qt.AlignTop | Qt.AlignHCenter)
                Layout.minimumWidth: pageContents.primaryColumnWidth
            }
    
            Item {
                id: updateStepsSlot
                visible: updateSteps.visible
                implicitWidth: updateSteps.implicitWidth
                implicitHeight: updateSteps.implicitHeight
                Layout.alignment: pageContents.twoColumns ? (Qt.AlignVCenter | Qt.AlignHCenter) : (Qt.AlignTop | Qt.AlignHCenter)
            }
        }
    
        Item {
            anchors.centerIn: parent
            width: 0
            height: 0

            PrimaryColumn {
                id: primaryColumn
                primaryColumnWidth: pageContents.primaryColumnWidth
                x: primarySlot.x - pageContents.width / 2
                y: primarySlot.y - pageContents.height / 2
                width: primarySlot.width
                height: primarySlot.height

                Behavior on x {
                    enabled: pageContents.animateLayout
                    NumberAnimation {
                        duration: Kirigami.Units.longDuration
                        easing.type: Easing.InOutQuad
                    }
                }
                Behavior on y {
                    enabled: pageContents.animateLayout
                    NumberAnimation {
                        duration: Kirigami.Units.longDuration
                        easing.type: Easing.InOutQuad
                    }
                }
            }

            UpdateSteps {
                id: updateSteps
                x: updateStepsSlot.x - pageContents.width / 2
                y: updateStepsSlot.y - pageContents.height / 2
                width: updateStepsSlot.width
                height: updateStepsSlot.height

                Behavior on x {
                    enabled: pageContents.animateLayout
                    NumberAnimation {
                        duration: Kirigami.Units.longDuration
                        easing.type: Easing.InOutQuad
                    }
                }
                Behavior on y {
                    enabled: pageContents.animateLayout
                    NumberAnimation {
                        duration: Kirigami.Units.longDuration
                        easing.type: Easing.InOutQuad
                    }
                }
            }
        }
    }

    footer: StorageFooter {}
    
    ConsoleDrawer {
        id: consoleDrawer
        model: SystemUpdateBackend.consoleModel
        pageFocus: page.activeFocus

        readonly property ostreeDeployment __img: AppData.ostree.currentDeployment
        readonly property int __layeredCount: __img.layeredPackages?.length || 0

        includeAtStart: {
            const list = ["%1 %2".arg(AppConfig.appName).arg(ApplicationVersion)];

            if (RebaseModel.currentImage.name && RebaseModel.currentImage.currentTag)
                list.push(`${RebaseModel.currentImage.name}:${RebaseModel.currentImage.currentTag}`);

            if (OtherUtilsBackend.currentImage.version)
                list.push(OtherUtilsBackend.currentImage.version);

            list.push(i18np("%1 Layered package", "%1 Layered packages", __layeredCount));

            return list.join('\n');
        }

        Item {
            Layout.fillHeight: true
        }

        // displays useful information in a page users usually screenshot when something goes wrong
        Label {
            text: consoleDrawer.includeAtStart
            color: systemPalette.placeholderText
        }

        SystemPalette {
            id: systemPalette
            colorGroup: SystemPalette.Active
        }
    }
}
