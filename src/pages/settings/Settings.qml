// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FC

import io.github.rfrench3.bazzite_updater
import io.github.rfrench3.controllable as GP

AppPage {
    id: page

    title: GP.Labels.back + GP.Labels.spacer_large + i18n("Settings")

    FC.FormHeader {
        title: i18n("Interface Settings")
    }

    FC.FormCard {
        FC.FormSwitchDelegate {
            text: i18n("Reboot on exit reminder")
            description: i18n("Display a popup when exiting the app after a command completes, reminding you to reboot to apply changes.")

            checked: UserSettings.showRebootReminder

            onToggled: {
                UserSettings.showRebootReminder = checked;

                // Assigning to checked drops the binding, put it back
                checked = Qt.binding(() => UserSettings.showRebootReminder);
            }
        }

        FormDelegateSeparatorFixed {}

        FC.FormSwitchDelegate {
            text: i18n("Default fullscreen state")
            description: i18n("Should the application launch in fullscreen mode?")

            checked: UserSettings.preferFullscreen

            onToggled: {
                UserSettings.preferFullscreen = checked;

                // Assigning to checked drops the binding, put it back
                checked = Qt.binding(() => UserSettings.preferFullscreen);
            }
        }

        FormDelegateSeparatorFixed {}

        FC.FormSwitchDelegate {
            text: i18n("Default console state")
            description: i18n("Should the console panels start opened?")

            checked: UserSettings.preferConsole

            onToggled: {
                UserSettings.preferConsole = checked;

                // Assigning to checked drops the binding, put it back
                checked = Qt.binding(() => UserSettings.preferConsole);
            }
        }

        FormDelegateSeparatorFixed {}

        FC.FormTextDelegate {
            text: i18n("Navigation Drawer State")
            description: i18n("Should the navigation panel remain open, or should it close?")
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing

            Repeater {
                model: [
                    {
                        label: i18nc("@option:radio", "Automatic"),
                        value: SettingsEnums.Modality.Auto
                    },
                    {
                        label: i18nc("@option:radio", "Always Open"),
                        value: SettingsEnums.Modality.NonModal
                    },
                    {
                        label: i18nc("@option:radio", "Manually Opened"),
                        value: SettingsEnums.Modality.Modal
                    }
                ]

                delegate: Button {
                    id: optionButton
                    required property var modelData

                    text: modelData.label
                    Layout.fillWidth: true
                    checkable: true
                    autoExclusive: true
                    flat: true

                    Binding {
                        target: optionButton
                        property: "checked"
                        value: UserSettings.drawerModality === optionButton.modelData.value
                    }

                    onClicked: UserSettings.drawerModality = modelData.value
                }
            }
        }

        /*
            TODO: send patch upstream to make the RadioButton respond to keyboard focus
                 instead of just mouse hover. Until it is sent/accepted, the proper component cannot be used.
            FC.FormRadioSelectorDelegate {
                id: drawerModalityDelegate

                readonly property int currentModality: {
                    switch (UserSettings.drawerModality) {
                    case SettingsEnums.Modality.Auto:
                        return 0;
                    case SettingsEnums.Modality.NonModal:
                        return 1;
                    case SettingsEnums.Modality.Modal:
                        return 2;
                    }
                }

                Binding {
                    target: drawerModalityDelegate
                    property: "selectedIndex"
                    value: drawerModalityDelegate.currentModality
                }

                // Radio delegates don't automatically bind based on selectedIndex, so do it manually
                Binding {
                    target: autoAction
                    property: "checked"
                    value: UserSettings.drawerModality === SettingsEnums.Modality.Modal
                }
                Binding {
                    target: nonmodalAction
                    property: "checked"
                    value: UserSettings.drawerModality === SettingsEnums.Modality.Modal
                }
                Binding {
                    target: modalAction
                    property: "checked"
                    value: UserSettings.drawerModality === SettingsEnums.Modality.Modal
                }
                selectedIndex: currentModality
                actions: [
                    Kirigami.Action {
                        id: autoAction
                        text: i18nc("@option:radio", "Automatic")
                        onTriggered: UserSettings.drawerModality = SettingsEnums.Modality.Auto
                    },
                    Kirigami.Action {
                        id: nonmodalAction
                        text: i18nc("@option:radio", "Always Open")
                        onTriggered: UserSettings.drawerModality = SettingsEnums.Modality.NonModal
                    },
                    Kirigami.Action {
                        id: modalAction
                        text: i18nc("@option:radio", "Manually Opened")
                        onTriggered: UserSettings.drawerModality = SettingsEnums.Modality.Modal
                    }
                ]
                }
            */
    }

    FC.FormCard {
        Layout.topMargin: Kirigami.Units.mediumSpacing

        FC.FormButtonDelegate {
            text: i18n("Restore Defaults")
            icon.name: "edit-undo-symbolic"
            enabled: !UserSettings.isDefault

            onClicked: UserSettings.restoreDefaults()
        }
    }

    FC.FormHeader {
        title: i18n("OS Settings")
        // This needs to be visible when any OS-level togglable setting is visible, for now there's only one of those
        visible: loader_autoUpdateCard.active && loader_autoUpdateCard.item.visible
    }

    Component {
        id: component_autoUpdateCard
        FC.FormCard {

            property alias autoUpdateDialog: inner_autoUpdateDialog
            property alias disableAutoUpdateConfirm: inner_disableAutoUpdateConfirm
            property alias disableAutoUpdateCheckbox: inner_disableAutoUpdateCheckbox
    
            id: autoUpdateCard
            visible: UpdateTimer.state !== UpdateTimer.Unavailable
    
            Component.onCompleted: UpdateTimer.refresh()
    
            FC.FormSwitchDelegate {
                text: i18n("Automatic updates")
                description: AppState.isGamescopeSession
                    ? i18n("Open Settings in desktop mode to change automatic updates.")
                    : i18n("Install updates automatically for all users.")
                enabled: !UpdateTimer.busy && !AppState.isGamescopeSession
    
                checked: UpdateTimer.state === UpdateTimer.Enabled
                onToggled: {
                    if (checked === true)
                        UpdateTimer.setEnabled(checked)
                    else
                        AppDialogManager.show(autoUpdateDialog)
                    checked = Qt.binding(() => UpdateTimer.state === UpdateTimer.Enabled)
                }
            }
    
            Connections {
                target: UpdateTimer
    
                function onChangeFailed() {
                    showPassiveNotification(i18n("Could not change automatic updates."), Kirigami.long);
                }
            }
    
            AppDialog {
                id: inner_autoUpdateDialog
    
                titleStart: i18n("Disable Automatic Updates?")
                subtitle: i18n("If you disable automatic updates you will miss out on automatic fixes for security vulnerabilities and bugs, new features, improved hardware support, and more.<br><b>There will be no reminders if you forget to update. You should not leave automatic updates off for long periods of time.</b>")
                standardButtons: Kirigami.Dialog.NoButton
    
                onAccepted: UpdateTimer.setEnabled(false)
                onRejected: UpdateTimer.setEnabled(true)
    
                CheckBox {
                    id: inner_disableAutoUpdateCheckbox
    
                    checked: false
                    text: i18n("I understand the risks.") + GP.Labels.spacer + GP.Labels.tertiary
                    onToggled: disableAutoUpdateConfirm.enabled = checked
                }
        
                Shortcut {
                    sequences: [GP.GamepadKeys.toString(GP.GamepadKeys.TERTIARY)]
                    context: Qt.ApplicationShortcut
                    enabled: autoUpdateDialog.opened
                    onActivated: disableAutoUpdateCheckbox.animateClick()
                }
    
                acceptEnabled: disableAutoUpdateConfirm.enabled
                customFooterActions: [
                    Kirigami.Action {
                        id: inner_disableAutoUpdateConfirm
                        enabled: false
                        text: i18nc("Dialog confirmation", "Ok") + GP.Labels.spacer + GP.Labels.primary
                        onTriggered: autoUpdateDialog.accept()
                    },
                    Kirigami.Action {
                        text: i18n("Cancel") + GP.Labels.spacer + GP.Labels.back
                        onTriggered: autoUpdateDialog.reject()
                    }
                ]
            }
        }
    }
    Loader {
        id: loader_autoUpdateCard
        
        active: AppConfig.allowChangingAutoUpdates && UpdateTimer.state !== UpdateTimer.Unavailable
        visible: active
        sourceComponent: component_autoUpdateCard
        Layout.fillWidth: true
    }


    FC.FormHeader {
        title: i18n("OS Settings (read-only)")
    }

    FC.FormCard {
        FC.FormTextDelegate {
            text: AppConfig.systemUpdateCommand || i18n("No system update command is defined.")
            description: i18n("System Update Command")
        }

        FormDelegateSeparatorFixed {}

        FC.FormTextDelegate {
            text: AppConfig.systemRollbackCommand || i18n("No system rollback command is defined.")
            description: i18n("System Rollback Command")
        }

        FormDelegateSeparatorFixed {}

        FC.FormTextDelegate {
            text: AppConfig.allowEarlyExit
            description: i18n("Allow commands to be cancelled early?")
        }

        FormDelegateSeparatorFixed {}

        FC.FormTextDelegate {
            text: AppConfig.rssFeed || i18n("No announcements/changelogs source is set.")
            description: i18n("Changelogs RSS feed")
        }

        FormDelegateSeparatorFixed {}

        FC.FormTextDelegate {
            text: AppConfig.rebaseEnabled
            description: i18n("Enable the system rebase page")
        }
    }
}
