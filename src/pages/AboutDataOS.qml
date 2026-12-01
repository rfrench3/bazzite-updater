import QtQuick
import QtQuick.Controls // Required for grabScrollbar to find a scrollbar
import org.kde.kirigamiaddons.formcard as FormCard
import io.github.rfrench3.controllable as GP
import io.github.rfrench3.bazzite_updater

FormCard.AboutPage {
    id: page
    title: GP.Labels.east + GP.Labels.spacer_large + i18nc("About (user's OS)", "About %1", AppData.aboutDataOs.displayName ?? "OS")

    function grabScrollbar(item: Item): ScrollBar {
        if (item.contentItem?.ScrollBar?.vertical)
            return item.contentItem.ScrollBar.vertical;

        if (item.parent)
            return grabScrollbar(item.parent);

        console.warn("Parent scrollbar not found, controller scrolling will not function!");
    }

    showLibraries: false
    aboutData: AppData.aboutDataOs

    contentItem.Keys.onPressed: event => GP.KeyNavigator.navigateEvent(event, Window.activeFocusItem, page)
}
