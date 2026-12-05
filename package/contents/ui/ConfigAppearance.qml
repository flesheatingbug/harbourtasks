import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    property alias cfg_iconSize: iconSize.value
    property alias cfg_itemLength: itemLength.value
    property alias cfg_spacing: spacing.value
    property alias cfg_indicatorStyle: indicatorStyle.currentIndex
    property alias cfg_indicatorPosition: indicatorPosition.currentIndex
    property alias cfg_indicatorUseAccent: useAccent.checked
    property alias cfg_indicatorColor: indicatorColor.color
    property alias cfg_showRunningIndicator: showRunning.checked
    property alias cfg_hoverHighlight: hoverHighlight.checked
    property alias cfg_hoverOpacity: hoverOpacity.value
    property alias cfg_activeBackground: activeBackground.checked
    property alias cfg_activeOpacity: activeOpacity.value
    property alias cfg_runningBackground: runningBackground.checked
    property alias cfg_highlightRadius: highlightRadius.value
    property alias cfg_showTooltips: showTooltips.checked
    property alias cfg_showAttention: showAttention.checked
    property alias cfg_bounceOnLaunch: bounceOnLaunch.checked
    property alias cfg_pressEffect: pressEffect.checked

    Kirigami.FormLayout {
        // ---------------------------------------------------------- size
        RowLayout {
            Kirigami.FormData.label: i18n("Icon size:")
            QQC2.Slider { id: iconSize; from: 30; to: 100; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: iconSize.value + "%" }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Item width:")
            QQC2.Slider { id: itemLength; from: 70; to: 200; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: itemLength.value + "%" }
        }
        QQC2.SpinBox {
            id: spacing
            Kirigami.FormData.label: i18n("Spacing between items:")
            from: 0; to: 32
        }

        Item { Kirigami.FormData.isSection: true }

        // ---------------------------------------------------------- indicator
        QQC2.ComboBox {
            id: indicatorStyle
            Kirigami.FormData.label: i18n("Indicator:")
            model: [i18n("Pill (grows when active)"), i18n("Full-width line"), i18n("Dot"), i18n("None")]
        }
        QQC2.ComboBox {
            id: indicatorPosition
            Kirigami.FormData.label: i18n("Indicator position:")
            enabled: indicatorStyle.currentIndex !== 3
            model: [i18n("Top (left on vertical panels)"), i18n("Bottom (right on vertical panels)")]
        }
        QQC2.CheckBox {
            id: showRunning
            text: i18n("Show indicator for open apps that aren't active")
            enabled: indicatorStyle.currentIndex !== 3
        }
        QQC2.CheckBox {
            id: useAccent
            Kirigami.FormData.label: i18n("Indicator colour:")
            text: i18n("Use accent colour")
            enabled: indicatorStyle.currentIndex !== 3
        }
        KQuickControls.ColorButton {
            id: indicatorColor
            enabled: !useAccent.checked && indicatorStyle.currentIndex !== 3
            showAlphaChannel: true
        }

        Item { Kirigami.FormData.isSection: true }

        // ---------------------------------------------------------- backgrounds
        QQC2.Label {
            Kirigami.FormData.label: i18n("Task background:")
            text: i18n("Transparent")
            font.bold: true
        }
        QQC2.CheckBox { id: hoverHighlight; text: i18n("Highlight on hover") }
        RowLayout {
            Kirigami.FormData.label: i18n("Hover strength:")
            enabled: hoverHighlight.checked
            QQC2.Slider { id: hoverOpacity; from: 2; to: 40; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: hoverOpacity.value + "%" }
        }
        QQC2.CheckBox { id: activeBackground; text: i18n("Tint the active app's background") }
        QQC2.CheckBox { id: runningBackground; text: i18n("Give open apps the same tint") }
        RowLayout {
            Kirigami.FormData.label: i18n("Tint strength:")
            enabled: activeBackground.checked || runningBackground.checked
            QQC2.Slider { id: activeOpacity; from: 2; to: 40; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: activeOpacity.value + "%" }
        }
        QQC2.SpinBox {
            id: highlightRadius
            Kirigami.FormData.label: i18n("Corner radius:")
            from: 0; to: 24
        }

        Item { Kirigami.FormData.isSection: true }

        // ---------------------------------------------------------- effects
        QQC2.CheckBox { id: showTooltips; Kirigami.FormData.label: i18n("Extras:"); text: i18n("Show tooltips") }
        QQC2.CheckBox { id: showAttention; text: i18n("Pulse orange when an app needs attention") }
        QQC2.CheckBox { id: bounceOnLaunch; text: i18n("Bounce icon while an app is starting") }
        QQC2.CheckBox { id: pressEffect; text: i18n("Shrink icon slightly when clicked") }
    }
}
