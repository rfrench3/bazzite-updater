import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigamiaddons.formcard as FC
import io.github.rfrench3.controllable as GP

FC.FormCardPage {
    id: root
    function grabScrollbar(item: Item): ScrollBar {
        if (item.contentItem?.ScrollBar?.vertical)
            return item.contentItem.ScrollBar.vertical;

        if (item.parent)
            return grabScrollbar(item.parent);

        console.warn("Parent scrollbar not found, controller scrolling will not function!");
    }
    readonly property ScrollBar scrollBar: grabScrollbar(root)

    default property alias content: internalLayout.data

    // Allow pages to override default behavior
    signal keyPressed(KeyEvent key)

    // Required to catch the Keys.onPressed event before the page's internals grab it
    ColumnLayout {
        id: internalLayout
        Layout.fillWidth: true
        spacing: 0

        Keys.onPressed: event => {
            root.keyPressed(event);
            if (event.accepted)
                return;
            GP.KeyNavigator.navigateEvent(event, Window.activeFocusItem, root);
        }
    }
}
