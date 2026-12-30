import QtQuick
import AuroraHub
import "MacroData.js" as Data

// Standard tab page: heading, ON count, stack of macro rows.
Item {
    id: root

    property string tabId: "editing"
    property var rowsModel: []
    property string pageTitle: ""
    property int rev: 0
    property var stateFor: function(rowId) { return false }
    property var onToggle: function(rowId, value) {}
    property var onOpenTune: function(rowId) {}

    readonly property int checkedCount: {
        root.rev
        var n = 0
        for (var i = 0; i < root.rowsModel.length; i++) {
            if (root.stateFor(root.rowsModel[i].id))
                n++
        }
        return n
    }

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
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 28
        anchors.baseline: title.baseline
        text: root.checkedCount === 0 ? "All off" : root.checkedCount + (root.checkedCount === 1 ? " on" : " on")
        color: Theme.inkMuted
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Theme.wMedium
    }

    Flickable {
        id: flick
        x: 28
        y: 48
        width: parent.width - 56
        height: parent.height - 48 - 44
        contentWidth: width
        contentHeight: list.height
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        clip: true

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
                        y: 10
                        width: wrap.width
                        height: 66
                        opacity: 0
                        icon: modelData.icon
                        title: modelData.title
                        desc: modelData.desc
                        keyLabel: modelData.key
                        checked: {
                            root.rev
                            return root.stateFor(modelData.id)
                        }
                        onToggled: (value) => root.onToggle(modelData.id, value)
                        onOpened: root.onOpenTune(modelData.id)
                    }

                    Timer {
                        interval: 24 + index * 28
                        running: true
                        onTriggered: enterAnim.start()
                    }
                    ParallelAnimation {
                        id: enterAnim
                        NumberAnimation { target: row; property: "opacity"; from: 0; to: 1; duration: 360; easing.type: Easing.OutCubic }
                        NumberAnimation { target: row; property: "y"; from: 12; to: 0; duration: 420; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
    }
}
