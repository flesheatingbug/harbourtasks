/*
    Harbour Tasks — icons-only task manager with transparent task backgrounds.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import QtQml.Models

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    // Panel thickness and size of one task cell along the panel.
    readonly property real thickness: vertical ? width : height
    readonly property real cellLength: Math.max(16, Math.round(thickness * cfg.itemLength / 100))
    readonly property real iconPx: Math.max(12, Math.round(thickness * cfg.iconSize / 100))
    readonly property int taskCount: tasksModel.count
    readonly property real contentLength: taskCount > 0
        ? taskCount * cellLength + (taskCount - 1) * cfg.spacing
        : cellLength

    readonly property color accent: cfg.indicatorUseAccent ? Kirigami.Theme.highlightColor : cfg.indicatorColor
    readonly property color attentionColor: Kirigami.Theme.neutralTextColor

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.status: tasksModel.anyTaskDemandsAttention && cfg.unhideOnAttention
        ? PlasmaCore.Types.NeedsAttentionStatus : PlasmaCore.Types.ActiveStatus

    // ------------------------------------------------------------------ model

    TaskManager.VirtualDesktopInfo { id: virtualDesktopInfo }
    TaskManager.ActivityInfo { id: activityInfo }

    TaskManager.TasksModel {
        id: tasksModel

        virtualDesktop: virtualDesktopInfo.currentDesktop
        screenGeometry: Plasmoid.containment.screenGeometry
        activity: activityInfo.currentActivity

        filterByVirtualDesktop: root.cfg.onlyCurrentDesktop
        filterByScreen: root.cfg.onlyCurrentScreen
        filterByActivity: root.cfg.onlyCurrentActivity
        filterNotMinimized: root.cfg.onlyMinimized

        sortMode: {
            switch (root.cfg.sortMode) {
            case 1: return TaskManager.TasksModel.SortAlpha;
            case 2: return TaskManager.TasksModel.SortVirtualDesktop;
            case 3: return TaskManager.TasksModel.SortActivity;
            default: return TaskManager.TasksModel.SortManual;
            }
        }
        groupMode: root.cfg.groupMode === 0 ? TaskManager.TasksModel.GroupDisabled
                                            : TaskManager.TasksModel.GroupApplications
        groupInline: false
        groupingWindowTasksThreshold: -1

        hideActivatedLaunchers: true
        separateLaunchers: root.cfg.separateLaunchers
        launchInPlace: !root.cfg.separateLaunchers && root.cfg.sortMode === 0

        onLauncherListChanged: {
            if (root.cfg.launchers.join("\n") !== launcherList.join("\n")) {
                root.cfg.launchers = launcherList;
            }
        }

        Component.onCompleted: {
            launcherList = root.cfg.launchers;
        }
    }

    Connections {
        target: Plasmoid.configuration
        function onLaunchersChanged() {
            if (tasksModel.launcherList.join("\n") !== root.cfg.launchers.join("\n")) {
                tasksModel.launcherList = root.cfg.launchers;
            }
        }
    }

    // ---------------------------------------------------------------- helpers

    function dataAt(row, childRow, role) {
        return tasksModel.data(tasksModel.makeModelIndex(row, childRow === undefined ? -1 : childRow), role);
    }

    // Activate the next/previous window across the whole bar (scroll wheel).
    function cycleTasks(step) {
        const n = tasksModel.count;
        if (n === 0) return;
        let current = -1;
        for (let i = 0; i < n; ++i) {
            if (dataAt(i, -1, TaskManager.AbstractTasksModel.IsActive)) { current = i; break; }
        }
        const start = current < 0 ? (step > 0 ? -1 : 0) : current;
        for (let k = 1; k <= n; ++k) {
            const i = (((start + step * k) % n) + n) % n;
            if (!dataAt(i, -1, TaskManager.AbstractTasksModel.IsLauncher)
                && !dataAt(i, -1, TaskManager.AbstractTasksModel.IsStartup)) {
                if (dataAt(i, -1, TaskManager.AbstractTasksModel.IsGroupParent)) {
                    tasksModel.requestActivate(tasksModel.makeModelIndex(i, 0));
                } else {
                    tasksModel.requestActivate(tasksModel.makeModelIndex(i));
                }
                return;
            }
        }
    }

    // Activate the next window inside a group.
    function cycleGroup(row) {
        const count = dataAt(row, -1, TaskManager.AbstractTasksModel.ChildCount) || 0;
        if (count === 0) return;
        let current = -1;
        for (let c = 0; c < count; ++c) {
            if (dataAt(row, c, TaskManager.AbstractTasksModel.IsActive)) { current = c; break; }
        }
        tasksModel.requestActivate(tasksModel.makeModelIndex(row, (current + 1) % count));
    }

    function publishGeometry(item, row) {
        if (row < 0 || !item || !item.visible) return;
        const idx = tasksModel.makeModelIndex(row);
        const p = item.mapToGlobal(0, 0);
        try {
            // Plasma 6.0 – 6.6
            tasksModel.requestPublishDelegateGeometry(idx, Qt.rect(p.x, p.y, item.width, item.height), item);
        } catch (e) {
            try {
                // Plasma 6.7+
                tasksModel.requestPublishDelegateGeometry(idx, item);
            } catch (e2) {}
        }
    }

    function isPinned(url) {
        return url && url.toString() !== "" && tasksModel.launcherPosition(url) !== -1;
    }

    // ---------------------------------------------------------------- updates
    // Checks releases/latest.json in the GitHub repo (see contents/code/update.sh).

    readonly property string updateScript: decodeURIComponent(
        Qt.resolvedUrl("../code/update.sh").toString().replace(/^file:\/\//, ""))
    property string updCurrent: ""
    property string updLatest: ""
    property string updState: "idle"   // idle, checking, installing, installed, error
    property string updError: ""
    readonly property bool updateAvailable: updLatest !== "" && updCurrent !== ""
                                            && versionGreater(updLatest, updCurrent)

    function shq(str) { return "'" + String(str).replace(/'/g, "'\\''") + "'"; }
    function versionGreater(a, b) {
        const x = String(a).split(".").map(n => parseInt(n) || 0);
        const y = String(b).split(".").map(n => parseInt(n) || 0);
        for (let i = 0; i < Math.max(x.length, y.length); i++) {
            if ((x[i] || 0) !== (y[i] || 0)) return (x[i] || 0) > (y[i] || 0);
        }
        return false;
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        property var cbs: ({})
        property int n: 0
        onNewData: (source, data) => {
            const cb = cbs[source];
            delete cbs[source];
            disconnectSource(source);
            if (cb) cb(data["stdout"] || "");
        }
        function run(cmd, cb) { n += 1; const src = cmd + " #h" + n; cbs[src] = cb; connectSource(src); }
    }

    function checkUpdates() {
        if (updState === "checking" || updState === "installing" || updState === "installed") return;
        updState = "checking";
        exec.run("sh " + shq(updateScript) + " check", out => {
            const o = {};
            out.split("\n").forEach(l => { const i = l.indexOf("="); if (i > 0) o[l.slice(0, i)] = l.slice(i + 1).trim(); });
            updCurrent = o.current || updCurrent;
            updLatest = o.latest || "";
            if (o.error) { updState = "error"; updError = o.error; return; }
            updState = "idle";
            if (updateAvailable && cfg.autoInstallUpdates) installUpdate();
        });
    }

    function installUpdate() {
        updState = "installing";
        // Run a copy of the script: installing replaces the package folder it lives in.
        exec.run("t=$(mktemp) && cp " + shq(updateScript) + " \"$t\" && sh \"$t\" install; rm -f \"$t\"", out => {
            const last = out.trim().split("\n").pop() || "";
            if (last === "ok") updState = "installed";
            else { updState = "error"; updError = last.replace(/^error=/, "") || i18n("Update failed"); }
        });
    }

    function restartPlasma() {
        exec.run("setsid -f sh -c 'sleep 1; systemctl --user restart plasma-plasmashell' >/dev/null 2>&1 </dev/null", () => {});
    }

    Timer { interval: 60 * 1000; running: root.cfg.autoCheckUpdates; onTriggered: root.checkUpdates() }
    Timer { interval: 6 * 3600 * 1000; repeat: true; running: root.cfg.autoCheckUpdates; onTriggered: root.checkUpdates() }

    // -------------------------------------------------------- context menu

    property Item menuTask: null
    property int menuRow: -1
    property var menuUrl: ""
    property bool menuIsLauncher: false
    property bool menuIsGroup: false
    property bool menuIsMinimized: false
    property bool menuIsMaximized: false
    property bool menuPinned: false
    property string menuName: ""

    function openContextMenu(task) {
        groupDialog.visible = false;
        menuTask = task;
        menuRow = task.index;
        menuUrl = task.model.LauncherUrlWithoutIcon || "";
        menuIsLauncher = task.model.IsLauncher === true;
        menuIsGroup = task.model.IsGroupParent === true;
        menuIsMinimized = task.model.IsMinimized === true;
        menuIsMaximized = task.model.IsMaximized === true;
        menuPinned = isPinned(menuUrl);
        menuName = task.model.AppName || task.model.display || "";
        contextMenu.visualParent = task;
        contextMenu.placement = (function () {
            switch (Plasmoid.location) {
            case PlasmaCore.Types.TopEdge: return PlasmaExtras.Menu.BottomPosedLeftAlignedPopup;
            case PlasmaCore.Types.LeftEdge: return PlasmaExtras.Menu.RightPosedTopAlignedPopup;
            case PlasmaCore.Types.RightEdge: return PlasmaExtras.Menu.LeftPosedTopAlignedPopup;
            default: return PlasmaExtras.Menu.TopPosedLeftAlignedPopup;
            }
        })();
        contextMenu.openRelative();
    }

    PlasmaExtras.Menu {
        id: contextMenu

        PlasmaExtras.MenuItem {
            text: root.menuName
            icon: "application-x-executable"
            enabled: false
            visible: root.menuName !== ""
        }
        PlasmaExtras.MenuItem { separator: true; visible: root.menuName !== "" }

        PlasmaExtras.MenuItem {
            text: root.menuIsLauncher ? i18n("Open") : i18n("Open New Window")
            icon: root.menuIsLauncher ? "media-playback-start" : "window-new"
            onClicked: {
                const idx = tasksModel.makeModelIndex(root.menuRow);
                if (root.menuIsLauncher) tasksModel.requestActivate(idx);
                else tasksModel.requestNewInstance(idx);
            }
        }
        PlasmaExtras.MenuItem {
            visible: root.menuUrl.toString() !== ""
            text: root.menuPinned ? i18n("Unpin from Task Manager") : i18n("Pin to Task Manager")
            icon: root.menuPinned ? "window-unpin" : "window-pin"
            onClicked: {
                if (root.menuPinned) tasksModel.requestRemoveLauncher(root.menuUrl);
                else tasksModel.requestAddLauncher(root.menuUrl);
            }
        }

        PlasmaExtras.MenuItem { separator: true; visible: !root.menuIsLauncher }

        PlasmaExtras.MenuItem {
            visible: !root.menuIsLauncher && !root.menuIsGroup
            text: root.menuIsMinimized ? i18n("Restore") : i18n("Minimize")
            icon: root.menuIsMinimized ? "window-restore" : "window-minimize"
            onClicked: tasksModel.requestToggleMinimized(tasksModel.makeModelIndex(root.menuRow))
        }
        PlasmaExtras.MenuItem {
            visible: !root.menuIsLauncher && !root.menuIsGroup
            text: root.menuIsMaximized ? i18n("Restore Size") : i18n("Maximize")
            icon: root.menuIsMaximized ? "window-restore" : "window-maximize"
            onClicked: tasksModel.requestToggleMaximized(tasksModel.makeModelIndex(root.menuRow))
        }
        PlasmaExtras.MenuItem {
            visible: !root.menuIsLauncher
            text: root.menuIsGroup ? i18n("Close All Windows") : i18n("Close Window")
            icon: "window-close"
            onClicked: tasksModel.requestClose(tasksModel.makeModelIndex(root.menuRow))
        }

        PlasmaExtras.MenuItem { separator: true }

        PlasmaExtras.MenuItem {
            visible: root.updateAvailable && root.updState !== "installed"
            enabled: root.updState !== "installing"
            text: root.updState === "installing" ? i18n("Installing update…")
                                                 : i18n("Update Harbour Tasks to %1", root.updLatest)
            icon: "update-none"
            onClicked: root.installUpdate()
        }
        PlasmaExtras.MenuItem {
            visible: root.updState === "installed"
            text: i18n("Restart Plasma to use version %1", root.updLatest)
            icon: "system-reboot"
            onClicked: root.restartPlasma()
        }
        PlasmaExtras.MenuItem {
            text: i18n("Configure Harbour Tasks…")
            icon: "configure"
            onClicked: Plasmoid.internalAction("configure").trigger()
        }
    }

    // ---------------------------------------------------------- group popup

    property Item groupTask: null
    property int groupRow: -1

    function toggleGroupDialog(task) {
        if (groupDialog.visible && groupTask === task) {
            groupDialog.visible = false;
            return;
        }
        groupTask = task;
        groupRow = task.index;
        groupDialog.visualParent = task;
        groupDialog.visible = true;
    }

    PlasmaCore.Dialog {
        id: groupDialog
        type: PlasmaCore.Dialog.PopupMenu
        location: Plasmoid.location
        hideOnWindowDeactivate: true
        flags: Qt.WindowStaysOnTopHint
        visible: false

        mainItem: Item {
            width: Kirigami.Units.gridUnit * 16
            height: groupColumn.implicitHeight
            Layout.minimumWidth: width
            Layout.minimumHeight: height
            Layout.maximumHeight: height

            DelegateModel {
                id: groupChildren
                model: tasksModel
                rootIndex: tasksModel.makeModelIndex(root.groupRow)
                delegate: Rectangle {
                    id: childRow
                    required property var model
                    required property int index
                    width: groupColumn.width
                    height: Kirigami.Units.gridUnit * 2
                    radius: root.cfg.highlightRadius
                    color: childMouse.containsMouse
                        ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.10)
                        : "transparent"

                    Rectangle {
                        visible: childRow.model.IsActive === true
                        width: 3
                        height: parent.height * 0.5
                        radius: 1.5
                        color: root.accent
                        anchors.left: parent.left
                        anchors.leftMargin: 2
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Kirigami.Units.largeSpacing
                        anchors.rightMargin: Kirigami.Units.smallSpacing
                        spacing: Kirigami.Units.smallSpacing
                        Kirigami.Icon {
                            source: childRow.model.decoration
                            Layout.preferredWidth: Kirigami.Units.iconSizes.small
                            Layout.preferredHeight: Kirigami.Units.iconSizes.small
                        }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: childRow.model.display || ""
                            elide: Text.ElideRight
                            opacity: childRow.model.IsMinimized ? 0.6 : 1
                        }
                        PlasmaComponents.ToolButton {
                            icon.name: "window-close"
                            flat: true
                            visible: childMouse.containsMouse || hovered
                            onClicked: tasksModel.requestClose(tasksModel.makeModelIndex(root.groupRow, childRow.index))
                            z: 2
                        }
                    }

                    MouseArea {
                        id: childMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onClicked: (mouse) => {
                            const idx = tasksModel.makeModelIndex(root.groupRow, childRow.index);
                            if (mouse.button === Qt.MiddleButton) {
                                tasksModel.requestClose(idx);
                                return;
                            }
                            tasksModel.requestActivate(idx);
                            groupDialog.visible = false;
                        }
                    }
                }
            }

            Column {
                id: groupColumn
                width: parent.width
                spacing: 2
                Repeater { model: groupChildren }
            }
        }
    }

    // ----------------------------------------------------------- task list

    fullRepresentation: Item {
        id: full

        Layout.fillWidth: false
        Layout.fillHeight: false
        Layout.minimumWidth: root.vertical ? 0 : root.contentLength
        Layout.preferredWidth: root.vertical ? -1 : root.contentLength
        Layout.maximumWidth: root.vertical ? Infinity : root.contentLength
        Layout.minimumHeight: root.vertical ? root.contentLength : 0
        Layout.preferredHeight: root.vertical ? root.contentLength : -1
        Layout.maximumHeight: root.vertical ? root.contentLength : Infinity

        // Drop .desktop files (e.g. from the start menu) to pin them.
        DropArea {
            anchors.fill: parent
            onDropped: (drop) => {
                if (!drop.hasUrls) return;
                for (const u of drop.urls) {
                    const s = u.toString();
                    if (s.endsWith(".desktop") || s.startsWith("applications:") || s.startsWith("preferred:")) {
                        tasksModel.requestAddLauncher(u);
                    }
                }
                drop.acceptProposedAction();
            }
        }

        ListView {
            id: taskList
            anchors.fill: parent
            orientation: root.vertical ? ListView.Vertical : ListView.Horizontal
            interactive: false
            spacing: root.cfg.spacing
            boundsBehavior: Flickable.StopAtBounds
            model: tasksModel

            displaced: Transition { NumberAnimation { properties: "x,y"; duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
            move: Transition { NumberAnimation { properties: "x,y"; duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }

            delegate: Item {
                id: task

                required property var model
                required property int index

                readonly property bool isLauncher: model.IsLauncher === true
                readonly property bool isStartup: model.IsStartup === true
                readonly property bool isActive: model.IsActive === true
                readonly property bool isGroup: model.IsGroupParent === true
                readonly property bool isRunning: !isLauncher && !isStartup
                readonly property bool attention: root.cfg.showAttention && model.IsDemandingAttention === true

                width: root.vertical ? taskList.width : root.cellLength
                height: root.vertical ? root.cellLength : taskList.height

                onXChanged: geometryTimer.restart()
                onYChanged: geometryTimer.restart()
                onIsRunningChanged: geometryTimer.restart()
                Component.onCompleted: geometryTimer.restart()

                Timer {
                    id: geometryTimer
                    interval: 300
                    onTriggered: root.publishGeometry(task, task.index)
                }

                // ---- background: transparent unless hovered / pressed / attention
                Rectangle {
                    id: bg
                    anchors.fill: parent
                    anchors.margins: Math.max(1, Math.round(root.thickness * 0.06))
                    radius: root.cfg.highlightRadius
                    color: task.attention ? root.attentionColor : Kirigami.Theme.textColor
                    opacity: {
                        if (task.attention) return attentionPulse.value;
                        const hover = root.cfg.hoverOpacity / 100;
                        if (mouse.pressed && root.cfg.hoverHighlight) return Math.min(1, hover * 1.6);
                        if (mouse.containsMouse && root.cfg.hoverHighlight) return hover;
                        if (task.isActive && root.cfg.activeBackground) return root.cfg.activeOpacity / 100;
                        if (task.isRunning && root.cfg.runningBackground) return root.cfg.activeOpacity / 100;
                        return 0;
                    }
                    Behavior on opacity { enabled: !task.attention; NumberAnimation { duration: Kirigami.Units.shortDuration } }

                    QtObject {
                        id: attentionPulse
                        property real value: 0.25
                    }
                    SequentialAnimation {
                        running: task.attention
                        loops: Animation.Infinite
                        NumberAnimation { target: attentionPulse; property: "value"; from: 0.12; to: 0.35; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { target: attentionPulse; property: "value"; from: 0.35; to: 0.12; duration: 700; easing.type: Easing.InOutSine }
                    }
                }

                // ---- icon
                Kirigami.Icon {
                    id: icon
                    anchors.centerIn: parent
                    width: root.iconPx
                    height: root.iconPx
                    source: task.model.decoration
                    active: false
                    opacity: task.isStartup ? 0.75 : 1
                    scale: (mouse.pressed && root.cfg.pressEffect) ? 0.86 : 1
                    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }

                    transform: Translate { id: bounce }

                    SequentialAnimation {
                        id: bounceAnim
                        running: task.isStartup && root.cfg.bounceOnLaunch
                        loops: Animation.Infinite
                        onRunningChanged: if (!running) { bounce.x = 0; bounce.y = 0; }
                        NumberAnimation {
                            target: bounce; property: root.vertical ? "x" : "y"
                            to: (root.cfg.indicatorPosition === 1 ? -1 : 1) * root.thickness * 0.12
                            duration: 260; easing.type: Easing.OutQuad
                        }
                        NumberAnimation {
                            target: bounce; property: root.vertical ? "x" : "y"
                            to: 0; duration: 260; easing.type: Easing.InQuad
                        }
                        PauseAnimation { duration: 200 }
                    }
                }

                // ---- indicator
                Rectangle {
                    id: indicator
                    readonly property int style: root.cfg.indicatorStyle      // 0 pill, 1 line, 2 dot, 3 none
                    readonly property bool atStart: root.cfg.indicatorPosition === 0  // top (or left)
                    readonly property real edgeMargin: style === 1 ? 0 : Math.max(1, Math.round(root.thickness * 0.05))
                    readonly property real thick: style === 2 ? 5 : 3
                    readonly property real len: {
                        const along = root.vertical ? task.height : task.width;
                        if (style === 1) return along - 8;
                        if (style === 2) return 5;
                        return task.isActive ? Math.round(along * 0.36) : Math.round(along * 0.14);
                    }

                    visible: style !== 3 && (task.isActive || task.attention
                             || (task.isRunning && root.cfg.showRunningIndicator))
                    radius: thick / 2
                    color: task.attention ? root.attentionColor
                         : task.isActive ? root.accent
                         : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.55)

                    width: root.vertical ? thick : len
                    height: root.vertical ? len : thick
                    x: root.vertical ? (atStart ? edgeMargin : task.width - width - edgeMargin)
                                     : (task.width - width) / 2
                    y: root.vertical ? (task.height - height) / 2
                                     : (atStart ? edgeMargin : task.height - height - edgeMargin)

                    Behavior on width { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                }

                // ---- tooltip
                PlasmaCore.ToolTipArea {
                    anchors.fill: parent
                    active: root.cfg.showTooltips && !mouse.pressed && !mouse.dragging
                            && !groupDialog.visible && contextMenu.status !== PlasmaExtras.Menu.Open
                    mainText: task.isGroup ? (task.model.AppName || task.model.display || "")
                                           : (task.model.display || task.model.AppName || "")
                    subText: task.isGroup ? i18np("%1 window", "%1 windows", task.model.ChildCount || 0)
                           : (task.isLauncher ? (task.model.GenericName || "") : "")
                    location: Plasmoid.location

                    // ---- input
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                        property point pressPos
                        property bool dragging: false
                        property real wheelDelta: 0

                        onPressed: (m) => {
                            pressPos = Qt.point(m.x, m.y);
                            dragging = false;
                        }

                        onPositionChanged: (m) => {
                            if (!pressed || !(pressedButtons & Qt.LeftButton)) return;
                            if (tasksModel.sortMode !== TaskManager.TasksModel.SortManual) return;
                            if (!dragging) {
                                const dx = m.x - pressPos.x, dy = m.y - pressPos.y;
                                if (Math.sqrt(dx * dx + dy * dy) < Qt.styleHints.startDragDistance) return;
                                dragging = true;
                            }
                            const p = mapToItem(taskList.contentItem, m.x, m.y);
                            const target = taskList.indexAt(p.x, p.y);
                            if (target >= 0 && target !== task.index) {
                                tasksModel.move(task.index, target);
                            }
                        }

                        onReleased: {
                            if (dragging) {
                                tasksModel.syncLaunchers();
                            }
                        }

                        onClicked: (m) => {
                            if (dragging) {
                                dragging = false;
                                return;
                            }
                            const idx = tasksModel.makeModelIndex(task.index);

                            if (m.button === Qt.RightButton) {
                                root.openContextMenu(task);
                                return;
                            }

                            if (m.button === Qt.MiddleButton) {
                                switch (root.cfg.middleClick) {
                                case 1: tasksModel.requestNewInstance(idx); break;
                                case 2: if (!task.isLauncher) tasksModel.requestClose(idx); break;
                                case 3: if (!task.isLauncher && !task.isGroup) tasksModel.requestToggleMinimized(idx); break;
                                }
                                return;
                            }

                            // Left button
                            if (m.modifiers & Qt.ShiftModifier) {
                                tasksModel.requestNewInstance(idx);
                                return;
                            }
                            if (task.isLauncher || task.isStartup) {
                                tasksModel.requestActivate(idx);
                                return;
                            }
                            if (task.isGroup) {
                                if (root.cfg.groupClick === 1) root.cycleGroup(task.index);
                                else root.toggleGroupDialog(task);
                                return;
                            }
                            if (task.isActive && root.cfg.minimizeActiveOnClick) {
                                tasksModel.requestToggleMinimized(idx);
                            } else {
                                tasksModel.requestActivate(idx);
                            }
                        }

                        onWheel: (w) => {
                            if (!root.cfg.wheelCycles) { w.accepted = false; return; }
                            wheelDelta += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
                            while (Math.abs(wheelDelta) >= 120) {
                                root.cycleTasks(wheelDelta > 0 ? -1 : 1);
                                wheelDelta += wheelDelta > 0 ? -120 : 120;
                            }
                        }
                    }
                }
            }
        }
    }
}
