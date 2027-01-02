import QtQuick
import AuroraHub
import "MacroData.js" as Data

// Standard tab page: heading, ON count and a stack of macro rows.
Item {
    id: root

    property string tabId: "editing"
    property Item backdrop: null
    property var rowsModel: []
    property string pageTitle: ""
    property int rev: 0
    property var stateFor: function(rowId) { return false }
    property var onToggle: function(rowId, value) {}
    property var onOpenTune: function(rowId) {}
    property var macroRev: null
    property var keyLabelFor: null
    property var keyClickableFor: null
    property var onKeyClicked: function(rowId) {}

    // Optional sub-tab strip (Utility uses this for custom combo tabs).
    property int extraChecked: 0
    property bool subTabsEnabled: false
    property var subTabModel: []
    property string subTabCurrent: ""
    property bool addTab: false

    signal subTabChosen(string id)
    signal addTabClicked()

    readonly property int checkedCount: {
        root.rev
        var n = 0
        for (var i = 0; i < root.rowsModel.length; i++) {
            if (root.stateFor(root.rowsModel[i].id))
                n++
        }
        return n + root.extraChecked
    }

    onTabIdChanged: flick.contentY = 0
    onRowsModelChanged: flick.contentY = 0
    onSubTabCurrentChanged: flick.contentY = 0

    // ——— Heading ———
    Text {
        id: title
        x: 28
        y: 8
        text: root.pageTitle
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 20
        font.weight: Theme.wSemiBold
        font.letterSpacing: -0.2
    }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 28
        anchors.verticalCenter: title.verticalCenter
        spacing: 7

        Rectangle {
            width: 6
            height: 6
            radius: 3
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.accent
            opacity: root.checkedCount > 0 ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 110 } }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.checkedCount === 0 ? "All off" : root.checkedCount + " on"
            color: root.checkedCount === 0 ? Theme.inkDim : Theme.inkSoft
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Theme.wMedium
            Behavior on color { ColorAnimation { duration: 160 } }
        }
    }

    // ——— Sub-tabs (Utility combos) ———
    Flickable {
        id: subTabFlick
        visible: root.subTabsEnabled
        x: 28
        y: 44
        width: parent.width - 56
        height: 34
        contentWidth: subTabRow.width
        contentHeight: height
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick
        interactive: contentWidth > width
        clip: true
        pixelAligned: false

        Row {
            id: subTabRow
            height: subTabFlick.height
            spacing: 6

            Repeater {
                model: root.subTabModel
                delegate: Item {
                    id: subTabChip
                    readonly property bool active: modelData.id === root.subTabCurrent
                    width: subTabLabel.implicitWidth + 26
                    height: 32
                    anchors.verticalCenter: parent.verticalCenter

                    HoverHandler { id: subHover; cursorShape: Qt.PointingHandCursor }

                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        antialiasing: true
                        color: subTabChip.active
                               ? (subHover.hovered ? "#2CFFFFFF" : "#22FFFFFF")
                               : (subHover.hovered ? "#14FFFFFF" : "#09FFFFFF")
                        border.width: 1
                        border.color: subTabChip.active
                                      ? (subHover.hovered ? "#78FFFFFF" : "#5CFFFFFF")
                                      : (subHover.hovered ? "#3AFFFFFF" : "#1EFFFFFF")
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on border.color { ColorAnimation { duration: 120 } }
                    }
                    Text {
                        id: subTabLabel
                        anchors.centerIn: parent
                        text: modelData.label
                        color: subTabChip.active ? Theme.ink : (subHover.hovered ? Theme.inkSoft : Theme.inkMuted)
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: subTabChip.active ? Theme.wSemiBold : Theme.wMedium
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.subTabChosen(modelData.id)
                    }
                }
            }

            Item {
                visible: root.addTab
                width: root.addTab ? 34 : 0
                height: 32
                anchors.verticalCenter: parent.verticalCenter

                HoverHandler { id: addHover; cursorShape: Qt.PointingHandCursor }

                Rectangle {
                    anchors.fill: parent
                    radius: 10
                    antialiasing: true
                    color: addHover.hovered ? "#1AFFFFFF" : "#08FFFFFF"
                    border.width: 1
                    border.color: addHover.hovered ? "#58FFFFFF" : "#26FFFFFF"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on border.color { ColorAnimation { duration: 120 } }
                }
                Glyph {
                    anchors.centerIn: parent
                    name: "plus"
                    size: 14
                    stroke: 1.9
                    color: addHover.hovered ? Theme.ink : Theme.inkSoft
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.addTabClicked()
                }
            }
        }
    }

    // ——— Rows ———
    Flickable {
        id: flick
        x: 28
        y: root.subTabsEnabled ? 88 : 50
        width: parent.width - 56
        height: parent.height - flick.y - 52
        contentWidth: width
        contentHeight: list.height + 2
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        clip: true
        pixelAligned: false

        Column {
            id: list
            width: flick.width
            spacing: 9

            Repeater {
                model: root.rowsModel
                delegate: Item {
                    id: wrap
                    width: list.width
                    height: 66

                    MacroRow {
                        id: row
                        x: 0
                        y: 0
                        width: wrap.width
                        height: 66
                        backdrop: root.backdrop
                        icon: modelData.icon
                        title: modelData.title
                        desc: modelData.desc
                        keyLabel: {
                            root.macroRev
                            var k = root.keyLabelFor ? root.keyLabelFor(modelData.id) : null
                            return k === null || k === undefined ? modelData.key : k
                        }
                        keyClickable: root.keyClickableFor ? root.keyClickableFor(modelData.id) : false
                        checked: {
                            root.rev
                            return root.stateFor(modelData.id)
                        }
                        onToggled: (value) => root.onToggle(modelData.id, value)
                        onOpened: root.onOpenTune(modelData.id)
                        onKeyClicked: root.onKeyClicked(modelData.id)
                    }

                }
            }
        }
    }

}
