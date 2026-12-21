//@ pragma IconTheme Fluent-dark

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Widgets

ShellRoot {
    id: root

    property int    barHeight  : 26
    property bool   atBottom   : false    // false: top edge, menus drop down
    property string fontFamily : "IosevkaTerm Nerd Font"
    property int    fontWeight : Font.Bold
    property int    fontSize   : 15
    property int    sideMargin : 14

    property color bg     : "#ff000000"   // true OLED black, fully opaque
    property color fg     : "#c8c8c8"
    property color fgDim  : "#5a5a5a"
    property color fgFaint: "#2c2c2c"

    property color accent : "#00ff9c"
    property color warn   : "#e7c84e"
    property color crit   : "#e04f4f"
    property color white  : "#f2f2f2"

    property int   latOk  : 60
    property int   latBad : 200

    property color menuBg : "#0a0a0e"

    property int   pollMs : 5000

    property int   dotsMs   : 2000
    property int   dotsFade : 450
    property int   wsCount  : 10

    // Also bumped by the IPC flashDots() call so dots flash even when you're
    // already on that workspace (activeWorkspace.id wouldn't change).
    property int   dotsFlashGen: 0

    property bool  hideOnFullscreen: true
    property bool  hideOnGame: true
    property bool  gameRunning: false
    // Monitors showing a fullscreen window (mode 2: any app's fullscreen, and ALT+F); the bar hides there.
    property var   fsMonitors: []

    Process {
        id: fsProbe
        command: [Qt.resolvedUrl("fullscreen-monitors.sh").toString().replace("file://", "")]
        stdout: StdioCollector {
            onStreamFinished: root.fsMonitors = text.split("\n").filter(s => s.length > 0)
        }
    }

    Timer {
        id: fsDebounce
        interval: 120
        onTriggered: if (!fsProbe.running) fsProbe.running = true; else restart()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event.name;
            if (n.indexOf("fullscreen") !== -1 || n.indexOf("workspace") !== -1 || n.indexOf("special") !== -1
                    || n.indexOf("window") !== -1 || n === "focusedmon")
                fsDebounce.restart();
        }
    }

    Process {
        id: gameProbe
        command: [Qt.resolvedUrl("game-running.sh").toString().replace("file://", "")]
        stdout: StdioCollector {
            onStreamFinished: root.gameRunning = text.trim() === "1"
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!gameProbe.running) gameProbe.running = true;
            if (!fsProbe.running) fsProbe.running = true;
        }
    }

    property bool hidden    : false
    property bool ipMenuOpen: false   // the address menu, opened from the IP
    property real ipMenuX   : -1      // x of the clicked IP's centre on its screen; -1: not from a click

    property int    bars : -1
    property int    rssi : 0
    property string ip   : "..."
    property string flag : ""
    property string label: ""
    // First line of `mullvad status`: Connected, Connecting, Disconnected, Blocked...; "" if no Mullvad.
    property string vpnState: ""

    readonly property bool online: ip !== "offline" && ip !== "..."

    readonly property var wsOccupied: {
        const m = {};
        const v = Hyprland.workspaces?.values ?? [];
        for (let i = 0; i < v.length; i++)
            m[v[i].id] = true;
        return m;
    }

    function isInternal(screen) {
        return /^(eDP|LVDS|DSI)/i.test(screen.name);
    }

    property int    latency: -1

    readonly property color linkColor: {
        if (bars < 0)                       return fgDim;
        if (bars <= 1 || latency < 0
            || latency > latBad)            return crit;
        if (bars === 2 || latency > latOk)  return warn;
        return accent;
    }

    readonly property var  batDev    : UPower.displayDevice
    readonly property bool batPresent: batDev !== null
        && batDev.isLaptopBattery && batDev.isPresent
    readonly property int  batPct    : batPresent
        ? Math.round(batDev.percentage * 100) : 0
    readonly property bool batOnAc   : !UPower.onBattery

    readonly property color batColor: {
        if (batOnAc)     return accent;
        if (batPct <= 15) return crit;
        if (batPct <= 30) return warn;
        return fg;
    }

    Process {
        id: netProbe
        command: [Qt.resolvedUrl("netstat.sh").toString().replace("file://", "")]

        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\t");
                if (f.length < 5)
                    return;
                root.bars  = parseInt(f[0]);
                root.rssi  = parseInt(f[1]);
                root.ip    = f[2];
                root.flag  = f[3];
                root.label = f[4];
            }
        }
    }

    Timer {
        interval: root.pollMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!netProbe.running) netProbe.running = true;
            if (!vpnProbe.running) vpnProbe.running = true;
            if (!lockProbe.running) lockProbe.running = true;
            // Dragging a floating window sends no event: catch up on where it went.
            if (root.mullvadRect !== null) root.probeMullvad();
        }
    }

    Process {
        id: vpnProbe
        command: ["mullvad", "status"]

        stdout: StdioCollector {
            onStreamFinished: root.vpnState = text.split("\n")[0].trim()
        }
        onExited: (code) => { if (code !== 0) root.vpnState = ""; }
    }

    // Lock icon (right end): click locks now, right-click opens a menu that pauses or resumes
    // the automatic idle lock. The state is a flag kept by the script, so it survives a bar
    // reload and a toggle from the terminal shows up at the next poll.
    readonly property string autolockScript:
        (Quickshell.env("DOTS") || (Quickshell.env("HOME") + "/git/dots")) + "/scripts/hypr/autolock.sh"
    property bool autoLock   : true
    property bool lockMenuOpen: false
    property real lockMenuX  : -1      // x of the lock icon's centre on its screen

    Process {
        id: lockProbe
        running: true
        command: [root.autolockScript, "status"]
        stdout: StdioCollector {
            onStreamFinished: root.autoLock = text.trim() !== "off"
        }
    }

    Process {
        id: lockToggle
        onExited: if (!lockProbe.running) lockProbe.running = true
    }

    function setAutoLock(on) {
        root.autoLock = on; // at once; lockProbe confirms after the script ran
        lockToggle.command = [root.autolockScript, on ? "on" : "off"];
        lockToggle.running = true;
    }

    onLockMenuOpenChanged: if (lockMenuOpen) ipMenuOpen = false

    // The Mullvad window while it's in view: { mon, x, y, w, h } (see mullvad-window.sh), else null.
    // Non-null raises the click-outside catcher below.
    property var mullvadRect: null

    function probeMullvad() { mullvadSettle.restart(); }

    // Hide it: back to its scratchpad special:mullvad. A plain move, not mullvad-gui.sh's toggle,
    // so a second call (two probes saying "away") can't show it again.
    function hideMullvad() {
        root.mullvadRect = null;
        Hyprland.dispatch('hl.dsp.window.move({ workspace = "special:mullvad", follow = false, window = "class:mullvad-vpn" })');
    }

    Process {
        id: mullvadProbe
        command: [Qt.resolvedUrl("mullvad-window.sh").toString().replace("file://", "")]

        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim();
                // Left behind on a workspace you switched away from: hide it, like a click outside.
                if (out === "away") {
                    root.hideMullvad();
                    return;
                }
                const f = out.split(" ");
                root.mullvadRect = f.length === 5
                    ? { mon: f[0], x: +f[1], y: +f[2], w: +f[3], h: +f[4] }
                    : null;
            }
        }
    }

    // mullvad-gui.sh moves the window to a workspace, then to x/y, then focuses it: let the
    // burst of events settle before reading where it ended up. A probe still running
    // would report the old spot, so wait for it.
    Timer {
        id: mullvadSettle
        interval: 150
        onTriggered: {
            if (mullvadProbe.running) restart();
            else mullvadProbe.running = true;
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            switch (event.name) {
            case "openwindow":
            case "closewindow":
            case "movewindowv2":
            case "activewindowv2":
            case "workspacev2":
            case "focusedmonv2":
            case "activespecialv2":
            case "changefloatingmode":
                root.probeMullvad();
            }
        }
    }

    Process {
        id: latProbe
        command: [Qt.resolvedUrl("latency.sh").toString().replace("file://", "")]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(text.trim());
                root.latency = isNaN(v) ? -1 : v;
            }
        }
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!latProbe.running) latProbe.running = true
    }

    property var addrList: []

    Process {
        id: addrProbe
        command: [Qt.resolvedUrl("addrs.sh").toString().replace("file://", "")]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = [];
                const lines = text.trim().split("\n");
                for (let i = 0; i < lines.length; i++) {
                    if (!lines[i])
                        continue;
                    const f = lines[i].split("\t");
                    if (f.length >= 2)
                        rows.push({ dev: f[0], addr: f[1], tag: f[2] ?? "" });
                }
                root.addrList = rows;
            }
        }
    }

    onIpMenuOpenChanged: {
        if (!ipMenuOpen)
            return;
        lockMenuOpen = false;
        if (!addrProbe.running) addrProbe.running = true;
        if (!latProbe.running)  latProbe.running  = true;
    }

    IpcHandler {
        target: "bar"

        function toggle(): void { root.hidden = !root.hidden; root.ipMenuOpen = false; }
        function unhide(): void { root.hidden = false; }
        function hide(): void   { root.hidden = true; root.ipMenuOpen = false; }
        function isHidden(): bool { return root.hidden; }
        function poll(): void   { if (!netProbe.running) netProbe.running = true; }
        function flashDots(): void { root.dotsFlashGen++; }
        function addresses(): void {
            if (!root.ipMenuOpen) {
                root.menuScreen = Hyprland.focusedMonitor?.name ?? "";
                root.ipMenuX = -1;
            }
            root.ipMenuOpen = !root.ipMenuOpen;
        }
        function state(): string {
            return root.bars + " bars  " + root.rssi + " dBm  "
                 + root.ip + "  " + root.flag + "  " + root.label
                 + "  | lat=" + root.latency + "ms"
                 + "  ipmenu=" + root.ipMenuOpen
                 + " on '" + root.menuScreen + "'"
                 + "  bat=" + (root.batPresent
                        ? root.batPct + "%" + (root.batOnAc ? " ac" : "")
                        : "none")
                 + "  ws=" + (Hyprland.focusedMonitor?.activeWorkspace?.id ?? "?")
                 + " occupied=" + Object.keys(root.wsOccupied).join(",")
                 + "  addrs=" + root.addrList.length;
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: strip

            required property var modelData

            readonly property var  hlMonitor: Hyprland.monitorFor(modelData)
            readonly property bool covered  : (root.hideOnFullscreen && root.fsMonitors.indexOf(modelData.name) !== -1)
                || (root.hideOnGame && root.gameRunning)
            readonly property bool shown    : !root.hidden && !covered

            readonly property int activeWs: hlMonitor?.activeWorkspace?.id ?? -1

            property bool dotsShown: false

            onActiveWsChanged: {
                if (activeWs < 0)
                    return;
                dotsShown = true;
                dotsHold.restart();
            }

            Connections {
                target: root
                function onDotsFlashGenChanged() {
                    if (Hyprland.focusedMonitor?.name !== strip.modelData.name)
                        return;
                    strip.dotsShown = true;
                    dotsHold.restart();
                }
            }

            Timer {
                id: dotsHold
                interval: root.dotsMs
                onTriggered: strip.dotsShown = false
            }

            screen: modelData
            visible: shown
            color: "transparent"

            // Fixed height: dropdowns are separate popups, so the bar never resizes.
            implicitHeight: root.barHeight

            anchors { left: true; right: true; top: !root.atBottom; bottom: root.atBottom }

            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell:bar"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            exclusiveZone: shown ? root.barHeight : 0

            Rectangle {
                id: barRect
                anchors {
                    left: parent.left; right: parent.right
                    top: root.atBottom ? undefined : parent.top
                    bottom: root.atBottom ? parent.bottom : undefined
                }
                height: root.barHeight
                color: root.bg

                // The address menu opens from the IP on the right (and `qs ipc call bar addresses`).
                Item {
                    id: wsDotsHitbox

                    anchors {
                        left: parent.left
                        leftMargin: root.sideMargin
                        verticalCenter: parent.verticalCenter
                    }
                    width: wsDots.implicitWidth
                    height: root.barHeight

                    MouseArea {
                        id: wsDotsHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }

                    Row {
                        id: wsDots
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5

                        opacity: (strip.dotsShown || wsDotsHover.containsMouse) ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: root.dotsFade
                                easing.type: Easing.OutCubic
                            }
                        }

                        Repeater {
                        model: root.wsCount

                        Rectangle {
                            required property int index
                            readonly property int wsId: index + 1

                            readonly property bool isActive  : wsId === strip.activeWs
                            readonly property bool isOccupied: root.wsOccupied[wsId] === true

                            width: isActive ? 16 : 6
                            height: 6
                            radius: 0
                            anchors.verticalCenter: parent.verticalCenter

                            color: isActive   ? root.accent
                                 : isOccupied ? root.fgDim
                                              : root.fgFaint

                            Behavior on width {
                                NumberAnimation {
                                    duration: 160
                                    easing.type: Easing.OutCubic
                                }
                            }
                            Behavior on color {
                                ColorAnimation { duration: 160 }
                            }

                            MouseArea {
                                anchors {
                                    fill: parent
                                    margins: -4 // small dots get a slightly
                                }
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Hyprland.dispatch(
                                    "hl.dsp.focus({ workspace = " + wsId + " })"
                                )
                            }
                        }
                        }
                    }
                }

                Row {
                    anchors {
                        right: parent.right
                        rightMargin: root.sideMargin
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: 10

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.label
                        color: root.fgDim
                        font.family: root.fontFamily
                        font.weight: root.fontWeight
                        font.pixelSize: root.fontSize
                    }

                    Rectangle {
                        id: ipButton

                        anchors.verticalCenter: parent.verticalCenter
                        width: ipRow.implicitWidth + 12
                        height: root.barHeight - 6
                        color: "transparent"

                        Row {
                            id: ipRow
                            anchors.centerIn: parent
                            spacing: 8

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Repeater {
                                    model: 4

                                    Rectangle {
                                        required property int index

                                        width: 3
                                        height: 3 + index * 3
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.verticalCenterOffset: (12 - height) / 2
                                        radius: 0
                                        color: index < root.bars
                                            ? root.linkColor : root.fgFaint

                                        Behavior on color {
                                            ColorAnimation { duration: 200 }
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.ip
                                color: root.online ? root.white : root.crit
                                font.family: root.fontFamily
                                font.weight: root.fontWeight
                                font.pixelSize: root.fontSize
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.menuScreen = strip.modelData.name;
                                // Centre of this button on its screen: the popup drops right under it.
                                root.ipMenuX = ipButton.mapToItem(null, ipButton.width / 2, 0).x;
                                root.ipMenuOpen = !root.ipMenuOpen;
                            }
                        }
                    }

                    // Right of the IP: Mullvad's state. Green closed lock connected, dim while
                    // switching, red open lock when down. Click: the Mullvad window, shown
                    // just under (or above, with the bar at the bottom) this label.
                    Text {
                        id: vpnLabel

                        readonly property bool up: root.vpnState === "Connected"
                        readonly property bool busy: root.vpnState.endsWith("onnecting")
                        // Nerd Font md-lock / md-lock_clock / md-lock_open_variant
                        readonly property string icon: String.fromCodePoint(up ? 0xF033E : (busy ? 0xF097F : 0xF0FC6))

                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.vpnState !== ""
                        text: icon + " vpn"
                        color: up ? root.accent : (busy ? root.fgDim : root.crit)
                        opacity: up ? 0.7 : 1.0
                        font.family: root.fontFamily
                        font.weight: root.fontWeight
                        font.pixelSize: root.fontSize

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const scr = strip.modelData;
                                const p = vpnLabel.mapToItem(null, vpnLabel.width / 2, 0);
                                const edge = scr.y + (root.atBottom ? scr.height - root.barHeight : root.barHeight);
                                Quickshell.execDetached([
                                    Qt.resolvedUrl("mullvad-gui.sh").toString().replace("file://", ""),
                                    scr.name,
                                    String(Math.round(scr.x + p.x)),
                                    String(Math.round(edge)),
                                    root.atBottom ? "bottom" : "top"
                                ]);
                            }
                        }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: root.fontSize
                        color: root.fgFaint
                    }

                    Row {
                        id: trayRow

                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        visible: trayRepeater.count > 0

                        Repeater {
                            id: trayRepeater
                            model: SystemTray.items

                            Item {
                                id: trayItem
                                required property var modelData

                                width: 15
                                height: 15
                                anchors.verticalCenter: parent.verticalCenter

                                IconImage {
                                    anchors.fill: parent
                                    source: trayItem.modelData.icon
                                    smooth: true
                                    asynchronous: true
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                    onClicked: mouse => {
                                        if (mouse.button === Qt.LeftButton) {
                                            trayItem.modelData.activate();
                                        } else if (mouse.button === Qt.RightButton) {
                                            if (trayItem.modelData.hasMenu)
                                                trayItem.modelData.display(trayItem, 0, trayItem.height);
                                            else
                                                trayItem.modelData.secondaryActivate();
                                        } else {
                                            trayItem.modelData.secondaryActivate();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: trayRow.visible
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: root.fontSize
                        color: root.fgFaint
                    }

                    Row {
                        id: batteryGroup

                        visible: root.batPresent
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        SequentialAnimation on opacity {
                            running: batteryGroup.visible && root.batOnAc
                                && root.batPct < 100
                            loops: Animation.Infinite
                            alwaysRunToEnd: true

                            NumberAnimation {
                                from: 1; to: 0.45
                                duration: 900
                                easing.type: Easing.InOutSine
                            }
                            NumberAnimation {
                                from: 0.45; to: 1
                                duration: 900
                                easing.type: Easing.InOutSine
                            }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Repeater {
                                model: 4

                                Rectangle {
                                    required property int index

                                    readonly property int lit:
                                        Math.ceil(root.batPct / 25)

                                    width: 3
                                    height: 9
                                    anchors.verticalCenter: parent.verticalCenter
                                    radius: 0
                                    color: index < lit ? root.batColor : root.fgFaint

                                    Behavior on color {
                                        ColorAnimation { duration: 200 }
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.batPct + "%"
                            color: root.batColor
                            font.family: root.fontFamily
                            font.weight: root.fontWeight
                            font.pixelSize: root.fontSize

                            Behavior on color {
                                ColorAnimation { duration: 200 }
                            }
                        }
                    }

                    Rectangle {
                        visible: root.batPresent
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: root.fontSize
                        color: root.fgFaint
                    }

                    SystemClock {
                        id: sysClock
                        precision: SystemClock.Minutes
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatDateTime(sysClock.date, "HH:mm")
                        color: root.fg
                        font.family: root.fontFamily
                        font.weight: root.fontWeight
                        font.pixelSize: root.fontSize
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: root.fontSize
                        color: root.fgFaint
                    }

                    // Click: lock now. Right-click: pause/resume the automatic lock.
                    // Closed lock = automatic lock on; open lock (yellow) = paused.
                    Text {
                        id: lockIcon

                        anchors.verticalCenter: parent.verticalCenter
                        // Nerd Font md-lock / md-lock_open_variant
                        text: String.fromCodePoint(root.autoLock ? 0xF033E : 0xF0FC6)
                        color: lockArea.containsMouse ? root.white : (root.autoLock ? root.fg : root.warn)
                        font.family: root.fontFamily
                        font.weight: root.fontWeight
                        font.pixelSize: root.fontSize

                        MouseArea {
                            id: lockArea
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    root.menuScreen = strip.modelData.name;
                                    root.lockMenuX = lockIcon.mapToItem(null, lockIcon.width / 2, 0).x;
                                    root.lockMenuOpen = !root.lockMenuOpen;
                                } else {
                                    root.lockMenuOpen = false;
                                    Quickshell.execDetached([root.autolockScript, "lock"]);
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // The address dropdown lives in its own top-level window, not inside the
    // always-visible bar strip above. This means opening it never resizes
    // the bar's own surface — no resize/repaint flash on the bar itself.
    // Outside-click-to-close relies on HyprlandFocusGrab noticing focus
    // move to a different window (clicking the toggle button again, which
    // lives on the bar's own window, closes it via its own onClicked).

    PanelWindow {
        id: ipMenuPopup

        readonly property var targetScreen:
            Quickshell.screens.find(s => s.name === root.menuScreen) ?? null

        screen: targetScreen
        visible: root.ipMenuOpen && targetScreen !== null
        color: "transparent"

        implicitWidth: ipMenuBox.width + 4
        implicitHeight: ipMenuBox.height + 4

        // Centred under the IP that was clicked, kept inside the screen. Opened over IPC
        // (no click, ipMenuX < 0): at the right edge, where the IP sits.
        readonly property real edgeGap: root.sideMargin - 6
        readonly property real screenW: targetScreen ? targetScreen.width : 0
        anchors { left: true; top: !root.atBottom; bottom: root.atBottom }
        margins {
            left: root.ipMenuX < 0
                ? Math.max(edgeGap, screenW - implicitWidth - edgeGap)
                : Math.max(edgeGap, Math.min(root.ipMenuX - ipMenuBox.width / 2,
                                             screenW - implicitWidth - edgeGap))
        }

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "quickshell:bar"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusiveZone: 0

        HyprlandFocusGrab {
            active: ipMenuPopup.visible
            windows: [ipMenuPopup]
            onCleared: root.ipMenuOpen = false
        }

        Rectangle {
            x: 4; y: 4
            width: ipMenuBox.width
            height: ipMenuBox.height
            color: "#000000"
            opacity: 0.55
        }

        Rectangle {
            id: ipMenuBox

            width: 300
            height: ipColumn.implicitHeight + 12
            color: root.menuBg
            border.width: 0
            radius: 0

            Column {
                id: ipColumn
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    topMargin: 6
                }

                Text {
                    x: 12
                    text: "Addresses"
                    color: root.linkColor
                    font.family: root.fontFamily
                    font.weight: root.fontWeight
                    font.pixelSize: root.fontSize
                    font.bold: true
                    bottomPadding: 5
                }

                Repeater {
                    model: root.addrList

                    Item {
                        required property var modelData
                        width: ipColumn.width
                        height: 22

                        Rectangle {
                            anchors.fill: parent
                            color: "transparent"

                            Text {
                                anchors {
                                    left: parent.left
                                    leftMargin: 12
                                    verticalCenter: parent.verticalCenter
                                }
                                text: modelData.dev
                                color: addrHover.containsMouse ? root.linkColor : root.fgDim
                                font.family: root.fontFamily
                                font.weight: root.fontWeight
                                font.pixelSize: root.fontSize - 1
                            }

                            Text {
                                anchors {
                                    left: parent.left
                                    leftMargin: 118
                                    verticalCenter: parent.verticalCenter
                                }
                                text: modelData.addr
                                color: addrHover.containsMouse ? root.linkColor : root.white
                                font.family: root.fontFamily
                                font.weight: root.fontWeight
                                font.pixelSize: root.fontSize
                            }

                            Text {
                                anchors {
                                    right: parent.right
                                    rightMargin: 12
                                    verticalCenter: parent.verticalCenter
                                }
                                text: modelData.tag
                                color: modelData.tag === "default" ? root.accent : root.fgFaint
                                font.family: root.fontFamily
                                font.weight: root.fontWeight
                                font.pixelSize: root.fontSize - 3
                            }

                            MouseArea {
                                id: addrHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.clipboardText = modelData.addr;
                                    root.ipMenuOpen = false;
                                }
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: 22

                    Text {
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        text: "signal"
                        color: root.fgDim
                        font.family: root.fontFamily
                        font.weight: root.fontWeight
                        font.pixelSize: root.fontSize - 1
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: 118; verticalCenter: parent.verticalCenter }
                        text: root.bars < 0 ? "wired" : root.rssi + " dBm"
                        color: root.linkColor
                        font.family: root.fontFamily
                        font.weight: root.fontWeight
                        font.pixelSize: root.fontSize
                    }
                }

                Item {
                    width: parent.width
                    height: 22

                    Text {
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        text: "latency"
                        color: root.fgDim
                        font.family: root.fontFamily
                        font.weight: root.fontWeight
                        font.pixelSize: root.fontSize - 1
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: 118; verticalCenter: parent.verticalCenter }
                        text: root.latency < 0 ? "no reply" : root.latency + " ms"
                        color: root.latency < 0 ? root.crit
                             : (root.latency > root.latBad ? root.crit
                             : (root.latency > root.latOk ? root.warn : root.accent))
                        font.family: root.fontFamily
                        font.weight: root.fontWeight
                        font.pixelSize: root.fontSize
                    }
                }
            }
        }
    }

    property string menuScreen: ""

    // Right-click menu of the lock icon: one item that pauses or resumes the automatic lock.
    PanelWindow {
        id: lockMenuPopup

        readonly property var targetScreen:
            Quickshell.screens.find(s => s.name === root.menuScreen) ?? null

        screen: targetScreen
        visible: root.lockMenuOpen && targetScreen !== null
        color: "transparent"

        implicitWidth: lockMenuBox.width + 4
        implicitHeight: lockMenuBox.height + 4

        // Under the icon, kept inside the screen (the icon sits at the right edge).
        readonly property real edgeGap: root.sideMargin - 6
        readonly property real screenW: targetScreen ? targetScreen.width : 0
        anchors { left: true; top: !root.atBottom; bottom: root.atBottom }
        margins {
            left: Math.max(edgeGap, Math.min(root.lockMenuX - lockMenuBox.width / 2,
                                             screenW - implicitWidth - edgeGap))
        }

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "quickshell:bar"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusiveZone: 0

        HyprlandFocusGrab {
            active: lockMenuPopup.visible
            windows: [lockMenuPopup]
            onCleared: root.lockMenuOpen = false
        }

        Rectangle {
            x: 4; y: 4
            width: lockMenuBox.width
            height: lockMenuBox.height
            color: "#000000"
            opacity: 0.55
        }

        Rectangle {
            id: lockMenuBox

            width: lockItem.implicitWidth + 24
            height: 34
            color: root.menuBg

            Text {
                id: lockItem
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                text: root.autoLock ? "Disable automatic screen locking"
                                    : "Enable automatic screen locking"
                color: lockItemArea.containsMouse ? root.accent : root.fg
                font.family: root.fontFamily
                font.weight: root.fontWeight
                font.pixelSize: root.fontSize - 1
            }

            MouseArea {
                id: lockItemArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.setAutoLock(!root.autoLock);
                    root.lockMenuOpen = false;
                }
            }
        }
    }

    // Click outside Mullvad to hide it, like a dropdown. Hyprland reports no clicks on
    // other clients, and HyprlandFocusGrab only takes Quickshell's own windows, so while
    // the window is in view every screen gets an invisible layer with a hole cut over
    // it. Exclusive zone 0 keeps the layer out of the bar's reserved strip, so the bar
    // (and the `vpn` toggle) still takes its own clicks.
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: catcher

            required property var modelData

            readonly property var  r   : root.mullvadRect
            readonly property bool here: r !== null && r.mon === modelData.name

            screen: modelData
            visible: r !== null
            color: "transparent"

            anchors { left: true; right: true; top: true; bottom: true }
            exclusiveZone: 0

            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell:mullvad-catcher"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            mask: Region {
                item: catchArea

                Region {
                    intersection: Intersection.Subtract
                    x: catcher.here ? catcher.r.x : 0
                    y: catcher.here ? catcher.r.y : 0
                    width: catcher.here ? catcher.r.w : 0
                    height: catcher.here ? catcher.r.h : 0
                }
            }

            MouseArea {
                id: catchArea
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: root.hideMullvad()
            }
        }
    }
}
