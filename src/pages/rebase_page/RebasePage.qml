// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FC

import io.github.rfrench3.controllable as GP
import io.github.rfrench3.bazzite_updater

AppPage {
    id: page

    readonly property osImage currentImage: RebaseModel.currentImage

    title: GP.Labels.back + GP.Labels.spacer_large + i18n("Rebase Helper")

    actions: [
        Kirigami.Action {
            id: toggleConsole
            text: i18n("Toggle Console") + GP.Labels.spacer + GP.Labels.tertiary
            shortcut: "F12"
            onTriggered: consoleDrawer.drawerOpen = !consoleDrawer.drawerOpen
            checked: consoleDrawer.drawerOpen
        }
    ]

    GP.KeyNav.onTertiary: toggleConsole.trigger()

    ColumnLayout {
        spacing: 0

        Item {
            visible: AppState.isGamescopeSession
            implicitHeight: Kirigami.Units.largeSpacing * 4
        }

        Loader {
            active: AppState.isGamescopeSession
            visible: active
            Layout.fillWidth: true
            sourceComponent: FC.FormCard {
                visible: AppState.isGamescopeSession
                FC.FormTextDelegate {
                    textItem.font.bold: true
                    textItem.wrapMode: Text.WordWrap
                    text: i18n("Certain features, such as managing layered packages and rebasing, require your password and are only available in desktop mode. Please open %1 in desktop mode to access these features.", AppConfig.appName)
                }
            }
        }

        FC.FormHeader {
            title: i18n("Current System Image")
        }

        FCSystemImage {
            id: currentImage

            image: page.currentImage

            onTagClicked: tag => {
                if (tag === currentTag)
                    return;
                rebaseDialog.imageRef = ref;
                rebaseDialog.tag = tag;
                AppDialogManager.show(rebaseDialog);
            }
        }

        FC.FormHeader {
            title: i18n("Available System Images")
            Layout.topMargin: Kirigami.Units.gridUnit
        }

        FC.FormHeader {
            title: i18n("Filter by Features")
            visible: RebaseModel.allFeatures.length > 0 
        }
        FC.FormCard {
            visible: RebaseModel.allFeatures.length > 0

            GridLayout {
                Layout.fillWidth: true
                columns: 4
                Layout.margins: Kirigami.Units.smallSpacing

                Repeater {
                    // If the current image has gnome/kde listed then all incompatible
                    // images are already removed, so they have no use
                    readonly property var filteredModel: {
                        if (currentImage.features.includes("kde") || currentImage.features.includes("gnome"))
                            return RebaseModel.allFeatures.filter(f => (f !== "kde" && f !== "gnome"));
                        else
                            return RebaseModel.allFeatures;   
                    }

                    model: filteredModel
                    delegate: Button {
                        id: filterDelegate
                        required property string modelData
                        text: modelData
                        Layout.fillWidth: true
                        checkable: true
                        flat: true

                        checked: RebaseModel.features.includes(filterDelegate.modelData)
                        
                        onToggled: {
                            if (checked) {
                                RebaseModel.features = RebaseModel.features.concat([modelData]);
                            } else {
                                RebaseModel.features = RebaseModel.features.filter(f => f !== modelData);
                            }
                            checked = Qt.binding(() => RebaseModel.features.includes(filterDelegate.modelData));
                        }
                    }
                }
            }
        }

        FC.FormHeader {
            title: i18n("Results (%1)", RebaseModel.filtered.length)
        }

        Repeater {
            model: RebaseModel.filtered

            delegate: FCSystemImage {
                id: imageCard
                Layout.topMargin: Kirigami.Units.mediumSpacing
                
                required property osImage modelData
                image: modelData

                onTagClicked: tag => {
                    rebaseDialog.imageRef = ref;
                    rebaseDialog.tag = tag;
                    AppDialogManager.show(rebaseDialog);
                }
            }
        }
    }

    AppDialog {
        id: rebaseDialog

        property string imageRef: ""
        property string tag: ""

        readonly property string subtitleImage: {
            if (imageRef === `${page.currentImage.url}/${page.currentImage.name}`)
                return tag;
            else
                return `${imageRef}:${tag}`;
        }

        titleStart: i18n("Confirm rebase")
        subtitle: i18n("This will take a long time, and you will need to restart afterwards to apply the changes.\nTarget: %1\n\nYou may need to input your password multiple times to proceed. If you rebase to a tag with a date or version, you will not get system-level security and feature updates until you return to a base tag.", subtitleImage)
        standardButtons: Kirigami.Dialog.NoButton

        onAccepted: {
            RebaseModel.runRebase(`${imageRef}:${tag}`, exit_code => {
                if (exit_code === 0)
                    showPassiveNotification(i18n("The rebase succeeded! Restart to apply changes."));
                else
                    showPassiveNotification(i18n("The rebase failed. Check the console for more information."));
            });
        }

        customFooterActions: [
            Kirigami.Action {
                text: i18nc("Dialog confirmation", "Ok") + GP.Labels.spacer + GP.Labels.primary
                onTriggered: rebaseDialog.accept()
            },
            Kirigami.Action {
                text: i18n("Cancel") + GP.Labels.spacer + GP.Labels.back
                onTriggered: rebaseDialog.reject()
            }
        ]
    }

    ConsoleDrawer {
        id: consoleDrawer
        pageFocus: page.activeFocus
        model: RebaseModel.consoleModel
    }
}
