import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FC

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

    property var drawer: null
    property var actionToggleDrawer: null
}
