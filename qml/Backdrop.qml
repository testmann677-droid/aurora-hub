import QtQuick
import AuroraHub

// Animated window ground. Modes: "tame" (default), "vivid", "fade", "waves", "plain".
// Legacy names "topography" (tame) and "wild" (vivid) are accepted.
Item {
    id: root

    property string mode: "tame"
    property bool cursorLight: true
    property color lineColor: "#E4E4E4"
    property real lightX: 0.5
    property real lightY: 0.42
    property real lightStrength: 0.0
    property real lightGain: 1.0
    property real lightEnergy: 0.0
    property real speed: 1.0
    property real cornerRadius: 24
    property bool motion: true

    // Shared clock from Theme (one timer for the whole app).
    readonly property real clock: Theme.clock

    // 0 tame, 1 vivid (legacy "wild"), 2 fade, 3 plain, 4 waves (unknown -> tame).
    readonly property int modeIndex: (mode === "vivid" || mode === "wild") ? 1
                                   : mode === "fade" ? 2
                                   : mode === "plain" ? 3
                                   : mode === "waves" ? 4 : 0

    readonly property real effectiveLight: cursorLight
                                           ? Math.max(0.0, Math.min(1.0, lightStrength * lightGain))
                                           : 0.0

    // The light pool follows the pointer directly (no lag, no sliding).
    Behavior on lightStrength { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

    ShaderEffect {
        id: effect
        anchors.fill: parent
        fragmentShader: "qrc:/shaders/aurora.frag.qsb"
        property vector4d uMeta: Qt.vector4d(root.clock, root.modeIndex, root.effectiveLight, root.motion ? 1.0 : 0.0)
        property vector4d uLight: Qt.vector4d(root.lightX, root.lightY, root.width, root.height)
        property vector4d uShape: Qt.vector4d(root.cornerRadius, 0.0, root.speed, 0)
        property vector4d uTint: Qt.vector4d(root.lineColor.r, root.lineColor.g, root.lineColor.b, 1.0)
    }
}
