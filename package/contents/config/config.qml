import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Appearance")
        icon: "preferences-desktop-color"
        source: "ConfigAppearance.qml"
    }
    ConfigCategory {
        name: i18n("Behavior")
        icon: "preferences-desktop"
        source: "ConfigBehavior.qml"
    }
    ConfigCategory {
        name: i18n("Updates")
        icon: "update-none"
        source: "ConfigUpdates.qml"
    }
}
