import QtQuick
import org.kde.kirigamiaddons.formcard as FormCard
import io.github.rfrench3.controllable
import io.github.rfrench3.bazzite_updater

FormCard.AboutPage {
    id: page
    title: Labels.back + Labels.spacer_large + i18nc("About (user's OS)", "About %1", AppData.aboutDataOs.displayName ?? "OS")

    showLibraries: false
    aboutData: AppData.aboutDataOs

    contentItem.KeyNav.navigator: true
}
