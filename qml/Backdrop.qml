import QtQuick
import AuroraHub

// Animated window ground. Modes: "topography" (default), "fade", "plain".
Item {
    id: root

    property string mode: "topography"
    property bool cursorLight: true
    property real lightX: 0.5
    property real lightY: 0.42
    property real lightStrength: 0.0
    property real cornerRadius: 24
    property real clock: 0
    property bool motion: true

    readonly property int modeIndex: mode === "fade" ? 1 : (mode === "plain" ? 2 : 0)
    readonly property real effectiveLight: cursorLight ? lightStrength : 0.0

    // The light pool chases the pointer and settles softly.
    Behavior on lightX { SmoothedAnimation { velocity: 7; duration: 420 } }
    Behavior on lightY { SmoothedAnimation { velocity: 7; duration: 420 } }
    Behavior on lightStrength { NumberAnimation { duration: 520; easing.type: Easing.OutCubic } }

    // Slow shared clock for the contour drift.
    NumberAnimation on clock {
        from: 0
        to: 7200
        duration: 7200000
        loops: Animation.Infinite
        running: root.motion && root.visible
    }

    ShaderEffect {
        id: effect
        anchors.fill: parent
        fragmentShader: "qrc:/shaders/aurora.frag.qsb"
        property vector4d uMeta: Qt.vector4d(root.clock, root.modeIndex, root.effectiveLight, root.motion ? 1.0 : 0.0)
        property vector4d uLight: Qt.vector4d(root.lightX, root.lightY, root.width, root.height)
        property vector4d uShape: Qt.vector4d(root.cornerRadius, 0, 0, 0)
    }
}
