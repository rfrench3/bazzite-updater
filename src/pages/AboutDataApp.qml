import QtQuick
import org.kde.kirigamiaddons.formcard as FormCard
import io.github.rfrench3.controllable

FormCard.AboutPage {
    id: page
    title: Labels.back + Labels.spacer_large + i18nc("@title", "About Application")

    contentItem.KeyNav.navigator: true
}
