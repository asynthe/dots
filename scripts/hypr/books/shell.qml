// Books picker (ALT+R, "read"): a fullscreen grid of covers from list.sh.
// Navigation: hjkl or arrows move (d/u two rows, g/G first/last), Enter, o or
// a click opens in zathura, q/Esc or a click on the background closes. / or i
// filters by title, author or shelf; Esc goes back to navigation, keeping the filter.
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: main

    property int coverWidth: 220
    property int coverHeight: 320
    property int cellPad: 18
    property color accent: "#58a6ff"
    property color dim: "#8b949e"
    property string font: "JetBrainsMono Nerd Font"

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    color: "#000000" // opaque: no blending with what is under it
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "quickshell:books"

    property var books: [] // { path, title, author, cover, shelf }
    property bool loaded: false
    property var shown: {
        const words = search.text.toLowerCase().split(/\s+/).filter(w => w.length > 0)
        return books.filter(b => {
            const hay = (b.title + " " + b.author + " " + b.shelf).toLowerCase()
            return words.every(w => hay.includes(w))
        })
    }
    onShownChanged: grid.currentIndex = shown.length > 0 ? 0 : -1

    Process {
        running: true
        command: ["bash", Quickshell.shellPath("list.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                main.books = text.split("\n").filter(l => l.length > 0).map(l => {
                    const f = l.split("\t")
                    return { path: f[0], title: f[1] || "", author: f[2] || "", cover: f[3] || "", shelf: f[4] || "" }
                })
                main.loaded = true
            }
        }
    }

    function open(i) {
        if (i < 0 || i >= shown.length) return
        Quickshell.execDetached(["zathura", shown[i].path])
        close()
    }
    function close() { Qt.quit() } // no fade: closes on the keypress

    // Two modes, like vim: navigation (default; hjkl move, / searches) and
    // search (keys type into the filter; Esc goes back to navigation).
    property bool searching: false
    function startSearch() { searching = true; search.forceActiveFocus() }
    function stopSearch() { searching = false; nav.forceActiveFocus() }

    // Movement and open, shared by both modes. vimKeys: also hjkl/g/G/space.
    function moveKey(key, vimKeys) {
        const cols = Math.max(1, Math.floor(grid.width / grid.cellWidth))
        switch (key) {
        case Qt.Key_Right: case Qt.Key_Tab: grid.step(1); return true
        case Qt.Key_Left: case Qt.Key_Backtab: grid.step(-1); return true
        case Qt.Key_Down: grid.step(cols); return true
        case Qt.Key_Up: grid.step(-cols); return true
        case Qt.Key_PageDown: grid.step(cols * 2); return true
        case Qt.Key_PageUp: grid.step(-cols * 2); return true
        case Qt.Key_Return: case Qt.Key_Enter: open(grid.currentIndex); return true
        }
        if (!vimKeys) return false
        switch (key) {
        case Qt.Key_L: grid.step(1); return true
        case Qt.Key_H: grid.step(-1); return true
        case Qt.Key_J: grid.step(cols); return true
        case Qt.Key_K: grid.step(-cols); return true
        case Qt.Key_D: grid.step(cols * 2); return true
        case Qt.Key_U: grid.step(-cols * 2); return true
        case Qt.Key_Space: case Qt.Key_O: open(grid.currentIndex); return true
        }
        return false
    }

    Item {
        id: nav
        focus: true
        Keys.onPressed: function(event) {
            const k = event.key
            if (k === Qt.Key_Escape || k === Qt.Key_Q) main.close()
            else if (k === Qt.Key_Slash || event.text === "/" || k === Qt.Key_I) main.startSearch()
            else if (event.text === "G") grid.step(grid.count)
            else if (event.text === "g") grid.step(-grid.count)
            else if (!main.moveKey(k, true)) return
            event.accepted = true
        }
    }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: "#000000"


        MouseArea { anchors.fill: parent; onClicked: main.close() }

        Column {
            id: column
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 60
            anchors.bottom: parent.bottom
            spacing: 28
            width: Math.min(parent.width - 120, Math.max(1, Math.floor((parent.width - 120) / grid.cellWidth)) * grid.cellWidth)

            Item {
                width: parent.width
                height: 44

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "  "
                    color: main.accent
                    font.family: main.font
                    font.pixelSize: 26
                }
                TextInput {
                    id: search
                    anchors.left: parent.left
                    anchors.leftMargin: 44
                    anchors.right: countLabel.left
                    anchors.verticalCenter: parent.verticalCenter
                    color: main.searching ? "#e6edf3" : main.dim
                    font.family: main.font
                    font.pixelSize: 24
                    clip: true

                    Text {
                        visible: search.text.length === 0
                        text: !main.loaded ? "loading covers…"
                            : main.searching ? "type to filter   enter open   esc back"
                            : "/ search   hjkl or arrows move   enter open   q close"
                        color: main.dim
                        font: search.font
                    }

                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Escape) {
                            main.stopSearch()
                            event.accepted = true
                        } else if (main.moveKey(event.key, false)) {
                            event.accepted = true
                        }
                    }
                }
                Text {
                    id: countLabel
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: main.loaded ? main.shown.length + " / " + main.books.length : ""
                    color: main.dim
                    font.family: main.font
                    font.pixelSize: 16
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: "#30363d"
                }
            }

            GridView {
                id: grid
                width: parent.width
                height: parent.height - 44 - column.spacing
                clip: true
                cellWidth: main.coverWidth + main.cellPad * 2
                cellHeight: main.coverHeight + 96
                model: main.shown.length
                currentIndex: 0
                highlightMoveDuration: 0
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: false

                function step(d) {
                    if (grid.count === 0) return
                    currentIndex = Math.max(0, Math.min(grid.count - 1, currentIndex + d))
                    positionViewAtIndex(currentIndex, GridView.Contain)
                }

                delegate: Item {
                    id: cell
                    required property int index
                    readonly property var book: main.shown[index] ?? { title: "", author: "", cover: "", shelf: "" }
                    readonly property bool active: index === grid.currentIndex || hover.containsMouse
                    width: grid.cellWidth
                    height: grid.cellHeight

                    Item {
                        id: coverBox
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 8
                        width: main.coverWidth
                        height: main.coverHeight
                        scale: cell.active ? 1.04 : 1

                        // No cover (EPUB, or a render that failed): a titled card.
                        Rectangle {
                            anchors.fill: parent
                            visible: img.status !== Image.Ready
                            color: "#161b22"
                            border.color: "#30363d"
                            Text {
                                anchors.fill: parent
                                anchors.margins: 16
                                text: cell.book.title
                                color: "#e6edf3"
                                wrapMode: Text.WordWrap
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                font.family: main.font
                                font.pixelSize: 18
                            }
                        }
                        Image {
                            id: img
                            anchors.fill: parent
                            source: cell.book.cover !== "" ? "file://" + cell.book.cover : ""
                            sourceSize.width: main.coverWidth * 2
                            fillMode: Image.PreserveAspectFit
                            verticalAlignment: Image.AlignBottom
                            asynchronous: true
                            smooth: true
                            mipmap: true
                        }
                        Rectangle {
                            // frame the painted image, not the whole box (covers aren't all 2:3)
                            x: (parent.width - img.paintedWidth) / 2
                            y: parent.height - (img.status === Image.Ready ? img.paintedHeight : parent.height)
                            width: img.status === Image.Ready ? img.paintedWidth : parent.width
                            height: img.status === Image.Ready ? img.paintedHeight : parent.height
                            color: "transparent"
                            border.width: cell.active ? 3 : 0
                            border.color: main.accent
                        }
                    }

                    Column {
                        anchors.top: coverBox.bottom
                        anchors.topMargin: 12
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: main.coverWidth
                        spacing: 3
                        Text {
                            width: parent.width
                            text: cell.book.title
                            color: cell.active ? "#ffffff" : "#c9d1d9"
                            font.family: main.font
                            font.pixelSize: 14
                            font.bold: cell.active
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                        }
                        Text {
                            width: parent.width
                            text: cell.book.author + (cell.book.shelf !== "" ? "  ·  " + cell.book.shelf : "")
                            color: main.dim
                            font.family: main.font
                            font.pixelSize: 12
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: main.open(cell.index)
                    }
                }
            }
        }
    }
}
