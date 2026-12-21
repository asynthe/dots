import QtQuick
import Quickshell
import Quickshell.Wayland

// Window-size dropdown for scroll (ALT+Shift+W; open.sh). open.sh passes the focused window,
// its output and that output's usable area in the environment; apply.sh does the resize.
// Keys: j/k or the arrows, Enter or Space, 1-9 to pick directly, Esc or the same key to close.
// Click a row to pick it, click outside to close.
PanelWindow {
    id: root

    // The bar's colours (config/quickshell/bar/shell.qml).
    property color menuBg: "#0a0a0e"
    property color fg    : "#c8c8c8"
    property color fgDim : "#5a5a5a"
    property color line  : "#2c2c2c"
    property color accent: "#00ff9c"
    property color selBg : "#16161c"

    readonly property string con  : Quickshell.env("RESIZE_CON") ?? ""
    readonly property int    fillW: parseInt(Quickshell.env("RESIZE_FILL_W") ?? "0")
    readonly property int    fillH: parseInt(Quickshell.env("RESIZE_FILL_H") ?? "0")
    readonly property int    outW : parseInt(Quickshell.env("RESIZE_OUT_W") ?? "0")
    readonly property int    outH : parseInt(Quickshell.env("RESIZE_OUT_H") ?? "0")

    // The app's own area, W x H; only the sizes that fit on this monitor.
    readonly property var presets: [
        [1280, 720, "16:9"],
        [1600, 900, "16:9"],
        [1920, 1080, "16:9"],
        [2560, 1080, "21:9"],
        [2560, 1440, "16:9"],
        [3440, 1440, "21:9  the monitor"],
    ]

    readonly property var sizes: {
        const l = [{ label: "Fill screen", hint: fillW + " × " + fillH, w: fillW, h: fillH, kind: "outer" }];
        for (const p of presets)
            if (p[0] <= outW && p[1] <= outH)
                l.push({ label: p[0] + " × " + p[1], hint: p[2], w: p[0], h: p[1], kind: "content" });
        return l;
    }

    property int sel: 0

    function pick(i) {
        const s = sizes[i];
        if (s && con !== "")
            Quickshell.execDetached(["bash", Quickshell.shellPath("apply.sh"), con, String(s.w), String(s.h), s.kind]);
        Qt.quit();
    }

    screen: Quickshell.screens.find(s => s.name === Quickshell.env("RESIZE_OUTPUT")) ?? Quickshell.screens[0]
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "quickshell:resize"

    // Outside the menu: close.
    MouseArea {
        anchors.fill: parent
        onClicked: Qt.quit()
    }

    Rectangle {
        anchors.centerIn: parent
        width: 320
        height: col.implicitHeight + 20
        radius: 8
        color: root.menuBg
        border.color: root.line
        border.width: 1

        // Clicks on the menu's own padding do not close it.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: col

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 10
            }
            spacing: 2

            Text {
                width: parent.width
                height: 28
                leftPadding: 8
                verticalAlignment: Text.AlignVCenter
                text: "window size"
                color: root.fgDim
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
            }

            Repeater {
                model: root.sizes

                delegate: Rectangle {
                    id: row

                    required property var modelData
                    required property int index
                    readonly property bool current: index === root.sel

                    width: col.width
                    height: 34
                    radius: 4
                    color: current ? root.selBg : "transparent"

                    Text {
                        anchors {
                            left: parent.left
                            leftMargin: 8
                            verticalCenter: parent.verticalCenter
                        }
                        text: (row.index < 9 ? (row.index + 1) + "  " : "   ") + row.modelData.label
                        color: row.current ? root.accent : root.fg
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                    }

                    Text {
                        anchors {
                            right: parent.right
                            rightMargin: 8
                            verticalCenter: parent.verticalCenter
                        }
                        text: row.modelData.hint
                        color: root.fgDim
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.sel = row.index
                        onClicked: root.pick(row.index)
                    }
                }
            }
        }
    }

    Item {
        focus: true

        Keys.onPressed: function (event) {
            const n = root.sizes.length;
            switch (event.key) {
            case Qt.Key_J:
            case Qt.Key_Down:
            case Qt.Key_Tab:
                root.sel = (root.sel + 1) % n;
                break;
            case Qt.Key_K:
            case Qt.Key_Up:
            case Qt.Key_Backtab:
                root.sel = (root.sel - 1 + n) % n;
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                root.pick(root.sel);
                break;
            case Qt.Key_Escape:
            case Qt.Key_Q:
                Qt.quit();
                break;
            default:
                if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9 && event.key - Qt.Key_1 < n)
                    root.pick(event.key - Qt.Key_1);
                else
                    return;
            }
            event.accepted = true;
        }
    }
}
