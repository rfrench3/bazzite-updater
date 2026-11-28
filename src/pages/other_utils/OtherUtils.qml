// SPDX-FileCopyrightText: 2025-2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FC

import io.github.rfrench3.bazzite_updater
import io.github.rfrench3.controllable as GP

AppPage {
    id: page

    title: GP.Labels.east + GP.Labels.spacer_large + i18n("Other Utilities")

    drawer: consoleDrawer
    actionToggleDrawer: toggleConsole

    actions: [
        Kirigami.Action {
            id: toggleConsole
            text: i18n("Toggle Console") + GP.Labels.spacer + GP.Labels.north
            shortcut: "F12"
            onTriggered: consoleDrawer.drawerOpen = !consoleDrawer.drawerOpen
        }
    ]

    // If a ScrollView of a FCSystemImage is focused, it is stored here
    property Item focusedViewCard: null

    Loader {
        asynchronous: true
        Layout.fillWidth: true

        sourceComponent: ColumnLayout {
            spacing: 0

            FC.FormHeader {
                title: i18n("Rollback Last Update")
                visible: rollbackFC.visible
            }

            FC.FormCard {
                id: rollbackFC

                visible: AppConfig.ini.Commands.systemRollbackCommand || ""

                FC.FormTextDelegate {
                    text: i18n("This will revert the last update to your system. Your user-level files such as documents and games will not be affected.")
                    textItem.wrapMode: Text.Wrap
                }

                FormDelegateSeparatorFixed {}

                FC.FormCheckDelegate {
                    id: rollbackConfirm
                    text: i18n("Confirm")

                    enabled: AppState.allowCommands
                }

                FormDelegateSeparatorFixed {}

                FC.FormButtonDelegate {
                    text: i18n("Initiate Rollback")
                    enabled: rollbackConfirm.checked && rollbackConfirm.enabled

                    onClicked: {
                        showPassiveNotification(i18n("Rollback Started"), Kirigami.short);
                        OtherUtilsBackend.rollbackImage(function (callback) {
                            if (callback != 0) {
                                showPassiveNotification(i18n("Rollback Failed."), Kirigami.long, i18n("Open console") + GP.Labels.spacer + GP.Labels.north, consoleDrawer.open);
                            } else {
                                showPassiveNotification(i18n("Rollback Succeeded!"), Kirigami.short);
                            }
                        });
                    }

                    trailing: BusyIndicator {
                        id: rollbackBusyIndicator
                        running: AppState.rollbackRunning
                    }
                    trailingLogo.visible: !rollbackBusyIndicator.running
                }
            }

            FC.FormHeader {
                title: i18n("Layered Packages")
                visible: layeredPackagesFC.visible
            }
            FCLayeredPackages {
                id: layeredPackagesFC

                onListViewFocused: item => {
                    page.focusedViewCard = item;
                }

                onRpmOstreeRemoveClicked: packages => {
                    removeRunning = true;

                    OtherUtilsBackend.rpmOstreeRemove(packages, exit => {
                        removeRunning = false;
                        if (exit === 0) {
                            removeCompleted = true;
                            showPassiveNotification(i18n("If those layered packages caused updates to fail, you should now be able to update successfully."), Kirigami.short);
                        } else {
                            showPassiveNotification(i18n("Removing layered packages failed. Check console for more details."), Kirigami.long, i18n("Open console") + GP.Labels.spacer + GP.Labels.north, () => {
                                toggleConsole.trigger();
                            });
                        }
                    });
                }

                onRpmOstreeResetClicked: {
                    resetRunning = true;

                    OtherUtilsBackend.rpmOstreeReset(exit => {
                        resetRunning = false;
                        if (exit === 0) {
                            resetCompleted = true;

                            // TODO: this could be handled better, but a reset means all removable packages are gone
                            removeCompleted = true;
                            showPassiveNotification(i18n("If layered packages caused updates to fail, you should now be able to update successfully."), Kirigami.short);
                        } else {
                            showPassiveNotification(i18n("Removing layered packages failed. Check console for more details."), Kirigami.long, i18n("Open console") + GP.Labels.spacer + GP.Labels.north, () => {
                                toggleConsole.trigger();
                            });
                        }
                    });
                }
            }

            FC.FormHeader {
                title: i18n("System Image Information")
                visible: imageCard.visible
            }
            FCSystemInfo {
                id: imageCard
            }

            FC.FormHeader {
                title: i18n("General Utilities")
                visible: addToSteamFC.visible
            }
            FC.FormCard {
                id: addToSteamFC

                visible: OtherUtilsBackend.addToSteamAvailable

                FC.FormButtonDelegate {
                    id: steamButton
                    text: i18n("Add Bazzite Updater to your Steam library")
                    description: i18n("You will need to restart Steam if it is running for Bazzite Updater to appear in your library.")
                    enabled: !OtherUtilsBackend.consoleModel.processRunning && !__ran
                    property bool __ran: false

                    onClicked: {
                        OtherUtilsBackend.addToSteam(function (callback) {
                            __ran = true;
                            if (callback != 0) {
                                showPassiveNotification(i18n("Adding Bazzite Updater to Steam Failed."), Kirigami.long, i18n("Open console") + GP.Labels.spacer + GP.Labels.north, consoleDrawer.open);
                            } else {
                                showPassiveNotification(i18n("Adding Bazzite Updater to Steam Succeeded!"), Kirigami.short);
                            }
                        });
                    }

                    trailing: BusyIndicator {
                        id: steamBusy
                        running: !steamButton.enabled && !steamButton.__ran
                    }
                    trailingLogo.visible: !steamBusy.running
                }
            }

            FC.FormHeader {
                title: i18nc("card to display info from os-release", "Additional Information")
            }
            FCOsRelease {}
        }
    }

    ConsoleDrawer {
        id: consoleDrawer
        model: OtherUtilsBackend.consoleModel
    }
}
