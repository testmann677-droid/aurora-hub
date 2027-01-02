import QtQuick
import AuroraHub

// Monochrome update notification, anchored to the bottom-right corner of the app frame.
// Controlled by Main.qml; all update work happens in the C++ Updater object.
Item {
    id: root

    property bool available: false
    property string latestVersion: ""
    property string status: "idle"
    property real progress: 0.0
    property string message: ""

    signal downloadRequested()
    signal dismissRequested()

    readonly property bool downloading: status === "downloading"
    readonly property bool installing: status === "installing"
    readonly property bool failed: status === "error"
    readonly property bool visibleState: available && status !== "idle" && status !== "upToDate"
    readonly property int pct: Math.max(0, Math.min(100, Math.round(progress * 100)))

    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.rightMargin: 22
    anchors.bottomMargin: 22
    width: 336
    height: cardColumn.implicitHeight + 36
    z: 120
    visible: opacity > 0.001
    enabled: visibleState
    opacity: visibleState ? 1.0 : 0.0

    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    transform: Translate {
        y: root.visibleState ? 0 : 16
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    }

    // Soft dark shadow under the card.
    Rectangle {
        x: 4
        y: 8
        width: parent.width - 8
        height: parent.height - 6
        radius: 18
        color: "#000000"
        opacity: 0.45
        visible: Theme.frost > 0.001
    }

    // Neutral dark glass body.
    Rectangle {
        id: card
        visible: Theme.frost > 0.001
        anchors.fill: parent
        radius: 18
        antialiasing: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#3C3C3C" }
            GradientStop { position: 0.48; color: "#262626" }
            GradientStop { position: 1.0; color: "#121212" }
        }
        border.width: 1
        border.color: "#66FFFFFF"

        // Top gloss.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 1
            height: parent.height * 0.48
            radius: 17
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#2EFFFFFF" }
                GradientStop { position: 1.0; color: "#00FFFFFF" }
            }
        }
    }

    // Swallow clicks on empty parts of the card so they do not reach the window.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPressed: (mouse) => { mouse.accepted = true }
    }

    Column {
        id: cardColumn
        x: 18
        y: 16
        width: parent.width - 36
        spacing: 12

        Row {
            width: parent.width
            spacing: 11

            Item {
                width: 34
                height: 34
                anchors.verticalCenter: parent.verticalCenter
                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: "#33FFFFFF"
                    border.width: 1
                    border.color: "#55FFFFFF"
                }
                Glyph {
                    anchors.centerIn: parent
                    name: root.installing ? "refresh-cw" : "arrow-down-to-line"
                    size: 17
                    stroke: 2.0
                    color: "#FFFFFF"
                    RotationAnimation on rotation {
                        running: root.installing
                        from: 0
                        to: 360
                        duration: 1100
                        loops: Animation.Infinite
                    }
                }
            }

            Column {
                width: parent.width - 45
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Text {
                    width: parent.width
                    text: root.failed ? "Update failed" : "Update detected"
                    color: "#FFFFFF"
                    font.family: Theme.font
                    font.pixelSize: 14
                    font.weight: Theme.wSemiBold
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: {
                        if (root.installing)
                            return "Installing update…"
                        if (root.downloading)
                            return "Downloading update… " + root.pct + "%"
                        if (root.failed)
                            return root.message !== "" ? root.message : "The update could not be downloaded."
                        return "Aurora Hub v" + root.latestVersion + " is ready."
                    }
                    color: "#F2FFFFFF"
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Theme.wRegular
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }
            }
        }

        // Download progress bar.
        Item {
            visible: root.downloading || root.installing
            width: parent.width
            height: 6
            Rectangle {
                anchors.fill: parent
                radius: 3
                color: "#33FFFFFF"
            }
            Rectangle {
                width: root.installing ? parent.width : Math.max(6, parent.width * Math.max(0, Math.min(1, root.progress)))
                height: parent.height
                radius: 3
                color: "#FFFFFF"
                Behavior on width { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
            }
        }

        // Actions.
        Row {
            visible: !root.downloading && !root.installing
            width: parent.width
            spacing: 8
            layoutDirection: Qt.RightToLeft

            Item {
                id: primaryBtn
                width: primaryRow.implicitWidth + 28
                height: 34
                HoverHandler { id: primaryHover; cursorShape: Qt.PointingHandCursor }
                Rectangle {
                    anchors.fill: parent
                    radius: 11
                    antialiasing: true
                    color: primaryHover.hovered ? "#FFFFFF" : "#F4F4F4"
                    border.width: 1
                    border.color: "#66FFFFFF"
                    Behavior on color { ColorAnimation { duration: 110 } }
                }
                Row {
                    id: primaryRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.failed ? "Try again" : "Download now"
                        color: "#141414"
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Theme.wSemiBold
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.downloadRequested()
                }
            }

            Item {
                id: laterBtn
                width: laterRow.implicitWidth + 26
                height: 34
                HoverHandler { id: laterHover; cursorShape: Qt.PointingHandCursor }
                Rectangle {
                    anchors.fill: parent
                    radius: 11
                    antialiasing: true
                    color: laterHover.hovered ? "#26FFFFFF" : "#12FFFFFF"
                    border.width: 1
                    border.color: laterHover.hovered ? "#60FFFFFF" : "#38FFFFFF"
                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on border.color { ColorAnimation { duration: 110 } }
                }
                Text {
                    id: laterRow
                    anchors.centerIn: parent
                    text: "Later"
                    color: "#FFFFFF"
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Theme.wMedium
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.dismissRequested()
                }
            }
        }
    }
}
