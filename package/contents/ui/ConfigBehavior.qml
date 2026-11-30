import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_groupMode: groupMode.currentIndex
    property alias cfg_groupClick: groupClick.currentIndex
    property alias cfg_sortMode: sortMode.currentIndex
    property alias cfg_middleClick: middleClick.currentIndex
    property alias cfg_wheelCycles: wheelCycles.checked
    property alias cfg_minimizeActiveOnClick: minimizeActive.checked
    property alias cfg_separateLaunchers: separateLaunchers.checked
    property alias cfg_onlyCurrentScreen: onlyScreen.checked
    property alias cfg_onlyCurrentDesktop: onlyDesktop.checked
    property alias cfg_onlyCurrentActivity: onlyActivity.checked
    property alias cfg_onlyMinimized: onlyMinimized.checked
    property alias cfg_unhideOnAttention: unhideOnAttention.checked

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: groupMode
            Kirigami.FormData.label: i18n("Group:")
            model: [i18n("Do not group"), i18n("By program name")]
        }
        QQC2.ComboBox {
            id: groupClick
            Kirigami.FormData.label: i18n("Clicking grouped task:")
            enabled: groupMode.currentIndex === 1
            model: [i18n("Shows a list of its windows"), i18n("Cycles through its windows")]
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.ComboBox {
            id: sortMode
            Kirigami.FormData.label: i18n("Sort:")
            model: [i18n("Manually (drag to reorder)"), i18n("Alphabetically"), i18n("By desktop"), i18n("By activity")]
        }
        QQC2.CheckBox {
            id: separateLaunchers
            text: i18n("Keep pinned apps separate from open windows")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: minimizeActive
            Kirigami.FormData.label: i18n("Clicking active task:")
            text: i18n("Minimizes it")
        }
        QQC2.ComboBox {
            id: middleClick
            Kirigami.FormData.label: i18n("Middle-click:")
            model: [i18n("Does nothing"), i18n("Opens a new window"), i18n("Closes window or group"), i18n("Minimizes / restores")]
        }
        QQC2.CheckBox {
            id: wheelCycles
            Kirigami.FormData.label: i18n("Mouse wheel:")
            text: i18n("Scrolls through open windows")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: onlyScreen; Kirigami.FormData.label: i18n("Show only tasks:"); text: i18n("From current screen") }
        QQC2.CheckBox { id: onlyDesktop; text: i18n("From current desktop") }
        QQC2.CheckBox { id: onlyActivity; text: i18n("From current activity") }
        QQC2.CheckBox { id: onlyMinimized; text: i18n("That are minimized") }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: unhideOnAttention
            Kirigami.FormData.label: i18n("When panel is hidden:")
            text: i18n("Unhide when a window wants attention")
        }
    }
}
