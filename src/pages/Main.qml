// SPDX-FileCopyrightText: 2025 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.statefulapp as StatefulApp

import io.github.rfrench3.bazzite_updater
import io.github.rfrench3.controllable as GP

// NOTE: Gamepad.labels.* automatically show/hide themselves depending on the presence of a controller

StatefulApp.StatefulWindow {
    id: root

    // TODO: improve logic for non-atomic systems
    readonly property bool rebootNeeded: {
        if (AppData.ostree.valid)
            return !AppData.ostree.onLatestDeployment();

        return AppState.commandSucceeded;
    }

    title: i18nc("@title:window", "Bazzite Updater")

    windowName: "Bazzite Updater"

    minimumWidth: Kirigami.Units.gridUnit * 20
    minimumHeight: Kirigami.Units.gridUnit * 20

    visibility: (UseFullscreen || UserSettings.preferFullscreen) ? Window.FullScreen : Window.Windowed

    onClosing: close => {
        close.accepted = false;
        actionQuit.triggered();
    }

    // If the focus item is ever the root window, make sure it returns to a place the root Keys.onPressed can see it
    onActiveFocusItemChanged: {
        if (!activeFocusItem || activeFocusItem.parent === null) {
            Qt.callLater(focusCurrentPage);
        }
    }

    GP.GamepadSupport {
        fallbackTarget: root.pageStack
    }

    readonly property var focusReason: GP.Gamepad.gamepadActive ? Qt.TabFocusReason : Qt.OtherFocusReason

    function focusCurrentPage(): void {
        if (drawer.modal)
            drawer.drawerOpen = false;

        const page = root.pageStack.currentItem;
        page.forceActiveFocus(root.focusReason);

        // Step off the page/ScrollView wrapper onto the first focusable child
        const firstControl = root.activeFocusItem?.nextItemInFocusChain(true);
        if (firstControl && QmlUtils.isDescendentOf(firstControl, page)) {
            firstControl.forceActiveFocus(root.focusReason);
        }
    }

    contentItem.Keys.onPressed: event => {
        if (event.key === GP.GamepadKeys.BACK) {
            drawer.focusCheckedAction();
            event.accepted = true;
            return;
        }
    }

    Shortcut {
        sequences: ["F11"]
        context: Qt.ApplicationShortcut
        enabled: !UseFullscreen

        onActivated: {
            if (root.visibility === Window.Windowed)
                root.visibility = Window.FullScreen;
            else if (root.visibility === Window.FullScreen)
                root.visibility = Window.Windowed;
        }
    }

    // Used for the global ScrollHandler. It doesn't find the ConsoleDrawer's scroll view,
    // so that has its own scroll handler, but it works on everything else.
    function findClosestScrollBar(startItem: Item): QQC2.ScrollBar {
        let item = startItem;
        while (item) {
            if (item instanceof Flickable || item instanceof QQC2.ScrollView) {
                const sb = item.QQC2.ScrollBar.vertical;
                if (sb && sb.size < 1.0)
                    return sb as QQC2.ScrollBar;
            }
            item = item.parent;
        }
        return null;
    }

    GP.ScrollHandler {
        target: root.findClosestScrollBar(root.activeFocusItem) ?? (!drawer.activeFocus ? root.pageStack.currentItem?.flickable?.QQC2.ScrollBar.vertical : null) ?? null
        active: target !== null
    }

    // TODO: These need to display for keyboard-only navigation,
    // right now they're just active for controllers
    component DimOverlay: Rectangle {
        required property bool dimmed
        anchors.fill: parent
        z: 999
        color: "black"
        opacity: dimmed ? 0.35 : 0.0
        visible: opacity > 0 && GP.Gamepad.gamepadActive && !drawer.modal

        Behavior on opacity {
            NumberAnimation {
                duration: Kirigami.Units.shortDuration
                easing.type: Easing.InOutQuad
            }
        }
    }

    DimOverlay {
        id: pageOverlay
        parent: root.pageStack
        dimmed: drawer.activeFocus
    }

    globalDrawer: Kirigami.GlobalDrawer {
        id: drawer

        DimOverlay {
            id: drawerOverlay
            parent: drawer.contentItem
            dimmed: root.pageStack.currentItem?.activeFocus ?? false
        }

        modal: {
            switch (UserSettings.drawerModality) {
            case SettingsEnums.Modality.Auto:
                return AppState.isGamescopeSession;
            case SettingsEnums.Modality.Modal:
                return true;
            case SettingsEnums.Modality.NonModal:
                return false;
            }
        }
        drawerOpen: !modal
        interactive: modal

        onModalChanged: drawerOpen = !modal

        // The sidebar looks weird without a header when it is modal,
        // and it looks weird with one when it is not modal
        header: QQC2.ToolBar {
            implicitHeight: root.pageStack.globalToolBar.preferredHeight
            visible: !drawer.modal
            z: 2

            // Make sure the separator elements don't look ugly because of the dim areas
            background: Rectangle {
                Kirigami.Theme.colorSet: Kirigami.Theme.Header
                Kirigami.Theme.inherit: false
                color: Kirigami.Theme.backgroundColor
                anchors.fill: parent
                anchors.rightMargin: -1 // Covers the default vertical separator
        
                // Keep the bottom horizontal divider
                Kirigami.Separator {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                    }
                }

                Kirigami.Separator {
                    readonly property bool expand: pageOverlay.visible || drawerOverlay.visible
                    property real vMargins: expand ? 0 : Kirigami.Units.smallSpacing
                
                    Behavior on vMargins {
                        NumberAnimation {
                            duration: Kirigami.Units.longDuration
                            easing.type: Easing.InOutQuad
                        }
                    }
                
                    anchors {
                        right: parent.right
                        top: parent.top
                        bottom: parent.bottom
                        topMargin: vMargins
                        bottomMargin: vMargins
                    }
                }
            }
        
            contentItem: Kirigami.Heading {
                text: root.title
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                leftPadding: Kirigami.Units.smallSpacing
            }
        }
        
        function moveFocus(forward: bool): void {
            drawer.drawerOpen = true;

            const drawerRoot = drawer.contentItem.parent; // QQuickPopupItem ("GlobalDrawer")
            let current = root.activeFocusItem;
            if (current !== drawerRoot && !QmlUtils.isDescendentOf(current, drawerRoot))
                current = drawer.contentItem;

            const next = current.nextItemInFocusChain(forward);
            if (next && QmlUtils.isDescendentOf(next, drawerRoot)) {
                next.forceActiveFocus(root.focusReason);
            } else {
                drawer.contentItem.forceActiveFocus(root.focusReason);
            }
        }

        function focusCheckedAction(): void {
            drawer.drawerOpen = true;

            const drawerRoot = drawer.contentItem.parent; // QQuickPopupItem ("GlobalDrawer")
            const visited = new Set();
            let item = drawer.contentItem.nextItemInFocusChain(true);

            while (item && !visited.has(item) && QmlUtils.isDescendentOf(item, drawerRoot)) {
                visited.add(item);

                if (item.checked) {
                    item.forceActiveFocus(root.focusReason);
                    return;
                }

                item = item.nextItemInFocusChain(true);
            }

            // Fallback to the first focusable item if no checked action is visible
            moveFocus(true);
        }

        onAboutToShow: focusCheckedAction()

        onClosed: root.focusCurrentPage()

        contentItem.Keys.onPressed: event => {
            switch (event.key) {
            case GP.GamepadKeys.UP:
                moveFocus(false);
                event.accepted = true;
                break;
            case GP.GamepadKeys.DOWN:
                moveFocus(true);
                event.accepted = true;
                break;
            case GP.GamepadKeys.BACK:
            case GP.GamepadKeys.PRIMARY:
                root.focusCurrentPage();
                event.accepted = true;
                break;
            case GP.GamepadKeys.SECONDARY:
                actionQuit.trigger();
                event.accepted = true;
                break;
            case GP.GamepadKeys.TERTIARY:
                actionReboot.trigger();
                event.accepted = true;
                break;
            }
        }

        Behavior on width {
            NumberAnimation {
                duration: Kirigami.Units.shortDuration
                easing.type: Easing.InOutQuad
            }
        }

        QQC2.ActionGroup {
            id: pageSelector
            onTriggered: Qt.callLater(root.focusCurrentPage)
        }

        actions: [
            Kirigami.Action {

                text: i18n("System Update")
                icon.name: "system-software-update-symbolic"

                checkable: true
                QQC2.ActionGroup.group: pageSelector

                checked: true

                onTriggered: root.pageStack.initialPage = Qt.resolvedUrl("SystemUpdate.qml")
            },
            Kirigami.Action {

                text: i18n("Other Utilities")
                icon.name: "applications-accessories-symbolic"

                checkable: true
                QQC2.ActionGroup.group: pageSelector

                onTriggered: root.pageStack.initialPage = Qt.resolvedUrl("OtherUtils.qml")
            },
            Kirigami.Action {
                enabled: AppConfig.ini.Rebase?.enabled === "true"
                visible: enabled

                text: i18n("Rebase Helper")
                icon.name: "system-reboot-symbolic"

                checkable: true
                QQC2.ActionGroup.group: pageSelector

                onTriggered: root.pageStack.initialPage = Qt.resolvedUrl("RebasePage.qml")
            },
            Kirigami.Action {
                enabled: (AppConfig.ini.General?.rssFeed ?? "") !== ""
                visible: enabled

                text: i18n("Announcements")
                icon.name: "feed-subscribe-symbolic"

                checkable: true
                QQC2.ActionGroup.group: pageSelector

                onTriggered: root.pageStack.initialPage = Qt.resolvedUrl("RssPage.qml")
            },
            Kirigami.Action {
                separator: true
            },
            Kirigami.Action {
                text: i18n("Settings")
                icon.name: "settings-configure-symbolic"

                checkable: true
                QQC2.ActionGroup.group: pageSelector

                onTriggered: root.pageStack.initialPage = Qt.resolvedUrl("Settings.qml")
            },
            Kirigami.Action {
                text: i18nc("About (user's OS)", "About %1", AppData.aboutDataOs.displayName ?? "OS")
                icon.name: "help-about-symbolic"

                checkable: true
                QQC2.ActionGroup.group: pageSelector

                onTriggered: root.pageStack.initialPage = Qt.resolvedUrl("AboutDataOS.qml")
            },
            Kirigami.Action {
                text: i18n("About Bazzite Updater")
                icon.name: "help-about-symbolic"

                checkable: true
                QQC2.ActionGroup.group: pageSelector

                onTriggered: root.pageStack.initialPage = Qt.resolvedUrl("AboutDataApp.qml")
            },
            Kirigami.Action {
                separator: true
            },
            Kirigami.Action {
                id: actionReboot
                text: i18n("Reboot System") + GP.Labels.spacer + GP.Labels.north
                icon.name: root.rebootNeeded ? "system-shutdown-update-symbolic" : "system-shutdown-symbolic"

                enabled: !AppState.commandRunning

                onTriggered: {
                    AppDialogManager.show(rebootDialog);
                }
            },
            Kirigami.Action {
                id: actionQuit
                text: i18n("Quit") + GP.Labels.spacer + GP.Labels.west
                icon.name: "application-exit-symbolic"
                shortcut: StandardKey.Quit
                onTriggered: {
                    // A running command is always worth warning about, only the reminder is optional.
                    if (AppState.commandRunning || (root.rebootNeeded && UserSettings.showRebootReminder))
                        AppDialogManager.show(exitDialog);
                    else
                        Qt.quit();
                }
            }
        ]
    }

    AppDialog {
        id: rebootDialog
        titleStart: i18nc("@title:window", "Reboot System")
        standardButtons: Kirigami.Dialog.NoButton

        enabled: !AppState.commandRunning

        subtitle: i18n("This will reboot the system.")

        customFooterActions: [
            Kirigami.Action {
                id: confirmReboot
                text: i18n("Reboot") + GP.Labels.spacer + GP.Labels.south

                onTriggered: rebootDialog.accept()
            },
            Kirigami.Action {
                id: cancelReboot
                text: i18n("Cancel") + GP.Labels.spacer + GP.Labels.east
                onTriggered: rebootDialog.reject()
            }
        ]

        onAccepted: {
            AppState.rebootSystem(function (callback) {
                rebootTimer.start();
                console.log("Reboot callback: " + callback);
            });
        }

        // Wait a little while to ensure "your reboot has failed" isn't ever visible momentarily before rebooting succeeds
        Timer {
            id: rebootTimer
            interval: 5000
            repeat: false
            onTriggered: root.showPassiveNotification(i18n("The app was unable to reboot. Reboot through your system menu to apply changes."))
        }
    }

    AppDialog {
        id: exitDialog
        titleStart: i18n("Exit Application")
        standardButtons: Kirigami.Dialog.NoButton

        acceptEnabled: AppConfig.ini.Commands?.allowEarlyExit === "true" || !AppState.commandRunning

        subtitle: {
            if (!AppState.commandRunning)
                return root.rebootNeeded ? i18n("You must reboot to apply system updates.") : i18n("No command is running, you may exit safely.");

            if (AppConfig.ini.Commands?.allowEarlyExit !== "true")
                return i18n("You should not exit the application until the running command completes. If you exit early, it may break your system.");
            else
                return i18n("If you exit the application before the running command completes, it may not apply its changes.");
        }

        QQC2.CheckBox {
            id: skipRebootReminder

            // Only the reminder can be silenced, not the warning about a running command.
            visible: !AppState.commandRunning
            enabled: visible

            text: i18n("Do not show this again") + GP.Labels.spacer + GP.Labels.north

            checked: !UserSettings.showRebootReminder

            onToggled: {
                UserSettings.showRebootReminder = !checked;

                // Assigning to checked drops the binding, put it back
                checked = Qt.binding(() => !UserSettings.showRebootReminder);
            }

            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
        }
        // TODO: if the emulated buttons for controllers changes, these shortcuts will not work anymore
        Shortcut {
            sequences: ["C"]
            context: Qt.ApplicationShortcut
            enabled: exitDialog.opened
            onActivated: skipRebootReminder.animateClick()
        }

        customFooterActions: [
            Kirigami.Action {
                id: confirmExit
                text: i18nc("dialog to exit the application", "Exit") + GP.Labels.spacer + GP.Labels.south
                enabled: exitDialog.acceptEnabled

                onTriggered: exitDialog.accept()
            },
            Kirigami.Action {
                id: cancelExit
                text: i18n("Cancel") + GP.Labels.spacer + GP.Labels.east
                onTriggered: exitDialog.reject()
            }
        ]

        onAccepted: Qt.quit()
    }

    pageStack.initialPage: Qt.resolvedUrl("SystemUpdate.qml")
}
