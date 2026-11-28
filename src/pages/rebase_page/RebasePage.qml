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

// TODO later
// - try to get the separators working

AppPage {
    id: page

    // If a ScrollView of a FCSystemImage is focused, it is stored here
    property Item focusedViewCard: null

    readonly property var currentImage: ({
            url: RebaseModel.currentImage.url,
            name: RebaseModel.currentImage.name,
            tags: RebaseModel.currentImage.tags,
            features: RebaseModel.currentImage.features,
            currentTag: RebaseModel.currentImage.currentTag,
            ref: `${RebaseModel.currentImage.url}/${RebaseModel.currentImage.name}`
        })

    title: GP.Labels.east + GP.Labels.spacer_large + i18n("Rebase Helper")

    actionToggleDrawer: toggleConsole
    actions: [
        Kirigami.Action {
            id: toggleConsole
            text: i18n("Toggle Console") + GP.Labels.spacer + GP.Labels.north
            shortcut: "F12"
            onTriggered: consoleDrawer.drawerOpen = !consoleDrawer.drawerOpen
        }
    ]

    drawer: consoleDrawer

    Loader {
        asynchronous: true
        Layout.fillWidth: true

        sourceComponent: ColumnLayout {
            id: content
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
                        text: i18n("Certain features, such as managing layered packages and rebasing, require your password and are only available in desktop mode. Please open Bazzite Updater in desktop mode to access these features.")
                    }
                }
            }

            FC.FormHeader {
                title: i18n("Current System Image")
            }

            FCSystemImage {
                id: currentImage

                url: page.currentImage.url
                name: page.currentImage.name
                tags: page.currentImage.tags
                features: page.currentImage.features

                currentTag: page.currentImage.currentTag

                onTagClicked: tag => {
                    if (tag === currentTag)
                        return;
                    rebaseDialog.imageRef = page.currentImage.ref;
                    rebaseDialog.tag = tag;
                    AppDialogManager.show(rebaseDialog);
                }

                onListViewFocused: item => {
                    page.focusedViewCard = item;
                }
            }

            FC.FormHeader {
                title: i18n("Available System Images")
                Layout.topMargin: Kirigami.Units.gridUnit
            }

            property var allFeatures: {
                let set = new Set();
                let targets = AppConfig.rebaseTargets || [];
                for (let t of targets) {
                    for (let img of (t.images || [])) {
                        for (let f of (img.features || []))
                            set.add(f);
                    }
                }
                return Array.from(set).sort();
            }

            FC.FormHeader {
                title: i18n("Filter by Features")
                visible: content.allFeatures.length > 0
            }
            FC.FormCard {
                visible: content.allFeatures.length > 0

                NavGrid {
                    Layout.fillWidth: true
                    columns: 4

                    Repeater {
                        readonly property var filteredModel: {
                            if (currentImage.features.includes("kde") || currentImage.features.includes("gnome"))
                                return content.allFeatures.filter(f => (f !== "kde" && f !== "gnome"));
                            else
                                return content.allFeatures;
                        }

                        model: filteredModel
                        delegate: Button {
                            required property string modelData
                            text: modelData
                            Layout.fillWidth: true
                            checkable: true
                            flat: true
                            visible: enabled

                            onCheckedChanged: {
                                if (checked) {
                                    RebaseModel.features = RebaseModel.features.concat([modelData]);
                                } else {
                                    RebaseModel.features = RebaseModel.features.filter(f => f !== modelData);
                                }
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

                    onTagClicked: tag => {
                        rebaseDialog.imageRef = `${imageCard.url}/${imageCard.name}`;
                        rebaseDialog.tag = tag;
                        AppDialogManager.show(rebaseDialog);
                    }

                    onListViewFocused: item => {
                        page.focusedViewCard = item;
                    }
                }
            }
        }
    }

    AppDialog {
        id: rebaseDialog

        property string imageRef: ""
        property string tag: ""

        readonly property string subtitleImage: {
            if (imageRef === page.currentImage.ref)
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
                id: confirmExit
                text: i18nc("Dialog confirmation", "Ok") + GP.Labels.spacer + GP.Labels.south
                onTriggered: rebaseDialog.accept()
            },
            Kirigami.Action {
                id: cancelExit
                text: i18n("Cancel") + GP.Labels.spacer + GP.Labels.east
                onTriggered: rebaseDialog.reject()
            }
        ]
    }

    ConsoleDrawer {
        id: consoleDrawer
        model: RebaseModel.consoleModel
    }
}
