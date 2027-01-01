pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// A transient layer on the focused output. The preview never takes input.
ShellRoot {
    id: root
    property string mode: ""
    property string selected: ""
    readonly property bool overview: mode === "overview"
    readonly property int columns: Math.max(1, Math.floor((list.width + 16) / 296))
    readonly property int tileWidth: Math.floor((list.width + 16) / columns) - 16
    readonly property int tileHeight: Math.min(Math.round(tileWidth * 0.58) + 54,
        Math.max(160, Math.floor((list.height - 84) / 2)))

    function address(top) {
        return top ? "0x" + String(top.address).replace(/^0x/, "") : ""
    }

    // Hyprland's normal workspaces use ten numbered slots per monitor.
    // Keep the real id for grouping, and the slot number for the label.
    readonly property var rows: {
        const windows = Hyprland.toplevels.values.filter(t => t.workspace && t.workspace.id > 0
            && t.workspace.monitor && !t.lastIpcObject.hidden)
        windows.sort((a, b) => a.workspace.monitor.id - b.workspace.monitor.id
            || a.workspace.id - b.workspace.id || String(a.address).localeCompare(String(b.address)))
        const groups = []
        for (const top of windows) {
            const ws = top.workspace
            let row = groups[groups.length - 1]
            if (!row || row.id !== ws.id || row.items.length === columns) {
                const title = ws.monitor.name + "   ·   工作区 " + ((ws.id - 1) % 10 + 1)
                row = { id: ws.id, label: title, items: [] }
                groups.push(row)
            }
            row.items.push(top)
        }
        return groups
    }

    // Fit several small workspaces beside one another, keeping vertical
    // keyboard navigation by workspace regardless of the screen width.
    readonly property var bands: {
        const result = []
        let used = columns
        for (const group of rows) {
            if (used + group.items.length > columns) {
                result.push([])
                used = 0
            }
            result[result.length - 1].push(group)
            used += group.items.length
        }
        return result
    }

    readonly property var cursor: {
        for (let r = 0; r < rows.length; ++r) {
            const c = rows[r].items.findIndex(t => address(t) === selected)
            if (c >= 0) return { r: r, c: c }
        }
        return { r: 0, c: 0 }
    }
    readonly property var current: rows[cursor.r] ? rows[cursor.r].items[cursor.c] : null

    function reveal() {
        if (!overview || !rows.length) return
        const index = bands.findIndex(band => band.some(group => group.items.some(t => address(t) === selected)))
        if (index >= 0) {
            list.forceLayout()
            list.positionViewAtIndex(index, ListView.Contain)
        }
    }
    onCursorChanged: Qt.callLater(reveal)
    onOverviewChanged: Qt.callLater(reveal)
    Timer { id: settled; interval: 80; onTriggered: root.reveal() }

    function move(dx, dy) {
        if (!rows.length) return
        let r = cursor.r, c = cursor.c + dx
        if (dy) {
            r = (r + dy + rows.length) % rows.length
            c = Math.min(c, rows[r].items.length - 1)
        } else if (c < 0) {
            r = (r + rows.length - 1) % rows.length
            c = rows[r].items.length - 1
        } else if (c >= rows[r].items.length) {
            r = (r + 1) % rows.length
            c = 0
        }
        selected = address(rows[r].items[c])
    }

    function choose(top) {
        const target = address(top)
        if (!/^0x[0-9a-f]+$/i.test(target)) return Qt.quit()
        Hyprland.dispatch('function() o.niri_view_select("' + target + '") end')
        // Exit even if a reload removed the Lua handler while we were open.
        fallback.restart()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return
            const parts = String(event.data).split(" ")
            if (parts[0] !== "mcb-window-view") return
            if (parts[1] === "close") return Qt.quit()
            if (parts[1] !== "preview" && parts[1] !== "overview") return
            fallback.stop()
            root.selected = parts[2] || ""
            root.mode = parts[1]
            if (!root.overview) stalePreview.restart()
        }
    }
    // The event socket may still be connecting at Component.onCompleted.
    Timer {
        interval: 32
        running: !root.mode
        repeat: true
        onTriggered: Hyprland.dispatch("function() o.niri_view_sync() end")
    }
    Timer { id: fallback; interval: 1000; running: true; onTriggered: Qt.quit() }
    Timer { id: stalePreview; interval: 15000; onTriggered: if (!root.overview) Qt.quit() }

    component Tile: Rectangle {
        id: tile
        required property var client
        readonly property var surface: client ? client.wayland : null
        readonly property string app: surface && surface.appId ? surface.appId
            : (client && client.lastIpcObject.class ? client.lastIpcObject.class : "窗口")
        readonly property bool selected: root.overview && root.current === client
        radius: 22
        // Only the fill is translucent. Keep the thumbnail and title crisp.
        gradient: Gradient {
            GradientStop { position: 0; color: "#8c53647e" }
            GradientStop { position: 0.18; color: "#73212c42" }
            GradientStop { position: 0.75; color: "#76151d31" }
            GradientStop { position: 0.92; color: "#bd111b2f" }
            GradientStop { position: 1; color: "#e010182b" }
        }
        border.width: tile.selected ? 2 : 1
        border.color: tile.selected ? "#c9dbff" : click.containsMouse ? "#cceaf6ff" : "#77edfbff"
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: tile.radius - 2
            color: tile.selected ? "#224489f0" : click.containsMouse ? "#14ffffff" : "transparent"
            Behavior on color { ColorAnimation { duration: 110 } }
        }
        Item {
            id: image
            anchors { top: parent.top; bottom: label.top; left: parent.left; right: parent.right; margins: 12 }
            ScreencopyView {
                id: preview
                anchors.centerIn: parent
                readonly property real ratio: sourceSize.height > 0 ? sourceSize.width / sourceSize.height : 1
                width: Math.min(image.width, image.height * ratio)
                height: Math.min(image.height, image.width / Math.max(ratio, 0.01))
                captureSource: tile.surface
                paintCursor: false
                live: false
            }
            Text {
                anchors.centerIn: parent
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                visible: !preview.hasContent
                text: tile.app
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.pixelSize: 21
                color: "#e1ebff"
            }
        }
        Text {
            id: label
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 14 }
            text: tile.client && tile.client.title ? tile.client.title : tile.app
            textFormat: Text.PlainText
            color: "#f6f9ff"
            font.pixelSize: 14
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
        MouseArea {
            id: click
            anchors.fill: parent
            enabled: root.overview
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true
            onClicked: root.choose(tile.client)
        }
    }

    PanelWindow {
        id: panel
        readonly property string focusedName: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
        screen: Quickshell.screens.find(s => s.name === panel.focusedName) || Quickshell.screens[0] || null
        visible: root.mode !== ""
        // Acrylic follows the layer surface. Keep the preview the size
        // of its card and let layer-shell center it on the focused output.
        anchors { top: root.overview; bottom: root.overview; left: root.overview; right: root.overview }
        implicitWidth: Math.min(520, Math.round((screen ? screen.width : 1040) * 0.5))
        implicitHeight: Math.min(350, Math.round((screen ? screen.height : 600) * 0.6))
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "mcb-window-view"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.overview ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: Region { item: root.overview ? overviewArea : null }
        color: root.overview ? "#b50b1220" : "transparent"
        // A preview can be unmapped and recreated on a different output.
        onClosed: if (root.overview) Qt.quit()

        Tile {
            visible: !root.overview && !!client
            client: root.overview ? null : root.current
            anchors.fill: parent
        }

        Item {
            id: overviewArea
            anchors.fill: parent
            visible: root.overview
            focus: root.overview
            Keys.priority: Keys.BeforeItem
            Keys.onPressed: event => {
                const k = event.key
                if (k === Qt.Key_Escape || (k === Qt.Key_Tab && (event.modifiers & Qt.MetaModifier))) Qt.quit()
                else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) root.choose(root.current)
                else if (k === Qt.Key_Left || k === Qt.Key_H || k === Qt.Key_Backtab) root.move(-1, 0)
                else if (k === Qt.Key_Tab) root.move((event.modifiers & Qt.ShiftModifier) ? -1 : 1, 0)
                else if (k === Qt.Key_Right || k === Qt.Key_L) root.move(1, 0)
                else if (k === Qt.Key_Down || k === Qt.Key_J) root.move(0, 1)
                else if (k === Qt.Key_Up || k === Qt.Key_K) root.move(0, -1)
                else return
                event.accepted = true
            }
            MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
            Text {
                anchors { top: parent.top; left: list.left; topMargin: 30 }
                text: root.rows.length ? "窗口总览" : "没有可切换的窗口"
                font.pixelSize: 24
                font.weight: Font.DemiBold
                color: "#f6f9ff"
            }
            Text {
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 22 }
                text: "方向键 / H J K L 选择      Tab 下一个      Enter 切换      Esc 返回"
                font.pixelSize: 14
                color: "#e1ebff"
            }
            ListView {
                id: list
                anchors { fill: parent; leftMargin: panel.width * 0.07; rightMargin: panel.width * 0.07; topMargin: 78; bottomMargin: 62 }
                clip: true
                spacing: 16
                boundsBehavior: Flickable.StopAtBounds
                onCountChanged: settled.restart()
                onHeightChanged: settled.restart()
                model: root.overview ? root.bands : []
                delegate: Row {
                    id: band
                    required property var modelData
                    spacing: 16
                    Repeater {
                        model: band.modelData
                        delegate: Column {
                            id: group
                            required property var modelData
                            spacing: 10
                            Text {
                                text: group.modelData.label
                                textFormat: Text.PlainText
                                font.pixelSize: 15
                                color: "#e1ebff"
                                width: root.tileWidth
                                elide: Text.ElideRight
                            }
                            Row {
                                spacing: 16
                                Repeater {
                                    model: group.modelData.items
                                    delegate: Tile {
                                        required property var modelData
                                        client: modelData
                                        width: root.tileWidth
                                        height: root.tileHeight
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
