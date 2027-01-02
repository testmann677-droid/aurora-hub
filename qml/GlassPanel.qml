import QtQuick
import AuroraHub
import QtQuick.Effects

// Glass surface: optional frosted backdrop blur, neutral body with light/dark patches,
// directional rim, top gloss and an optional ambient sweep. One GPU pass (glass.frag).
// Hover sweeps are disabled in v3 so panels stay still under the pointer.
Item {
    id: root

    property real radius: 18
    property color fillTop: "#14FFFFFF"
    property color fillBottom: "#07FFFFFF"
    property color borderColor: "#1FFFFFFF"
    property real blur: 0.0              // 0 = no backdrop capture, 0.5..1 = frosted
    property Item backdrop: null
    property bool highlight: true
    property bool shadow: false

    // Liquid glass switches.
    property bool liquid: true           // drifting lighter and darker patches inside the glass
    property bool sweep: true            // ambient "sword" light sweep (also gated by Theme.sheen)
    property bool hoverSweep: false      // kept for API compatibility; hover sweeps are off in v3

    default property alias content: contentArea.data
    property alias contentItem: contentArea

    // Internal animation state for glass.frag. The clock is shared through Theme,
    // so one timer drives every panel in the window.
    readonly property real clock: Theme.clock
    property real hoverProgress: 0.0    // unused in v3 (hover sweep removed)
    property real seed: 0.37
    readonly property bool sheenOn: Theme.sheen === true

    // At 0% frost every glass surface is fully transparent: no blur capture,
    // no fill, no rim, no shader and no shadow. Content stays visible.
    readonly property bool glassActive: Theme.frost > 0.001

    // Soft elevation under the surface.
    Rectangle {
        id: shadowSrc
        visible: false
        x: 0
        y: 6
        width: root.width
        height: root.height
        radius: root.radius
        color: "#000000"
        opacity: (root.glassActive && root.shadow) ? 0.62 : 0.0
        layer.enabled: root.glassActive && root.shadow
    }
    MultiEffect {
        anchors.fill: shadowSrc
        source: shadowSrc
        visible: root.glassActive && root.shadow && shadowSrc.opacity > 0
        blurEnabled: true
        blur: 1.0
        blurMax: 36
        autoPaddingEnabled: true
    }

    // Live frosted backdrop, clipped to the rounded shape by a mask.
    // No per-panel Timer: the shared Theme.clock and geometry changes keep the
    // capture rect in sync, so panels stay cheap and frosted evenly.
    Item {
        id: blurLayer
        anchors.fill: parent
        visible: root.glassActive && root.blur > 0.001 && root.backdrop !== null
        opacity: visible ? 1.0 : 0.0

        ShaderEffectSource {
            id: blurSource
            anchors.fill: parent
            live: root.glassActive && root.blur > 0.001 && root.backdrop !== null
            visible: false          // only the masked blur is drawn, never the raw capture
            sourceItem: root.backdrop
            sourceRect: Qt.rect(0, 0, 0, 0)
        }
        MultiEffect {
            anchors.fill: parent
            source: blurSource
            autoPaddingEnabled: false
            blurEnabled: true
            blur: Math.max(0.04, Math.min(1.0, root.blur))
            blurMax: Math.max(10, Math.round(46 * Math.max(0.25, Math.min(1.0, root.blur))))
            saturation: 0.28
            brightness: 0.02
            contrast: -0.04
            maskEnabled: true
            maskSource: roundMask
        }
        Item {
            id: roundMask
            anchors.fill: parent
            visible: false
            layer.enabled: root.glassActive && root.blur > 0.001
            Rectangle {
                anchors.fill: parent
                radius: root.radius
                color: "white"
                antialiasing: true
            }
        }
    }

    // Keep the backdrop capture aligned when the panel, its ancestors or a
    // Flickable moves or scrolls. One shared clock drives every panel.
    function syncBlurRect() {
        if (!root.glassActive || !root.backdrop || root.blur <= 0.001 || !root.visible)
            return
        var p = root.mapToItem(root.backdrop, 0, 0)
        var r = blurSource.sourceRect
        if (Math.abs(p.x - r.x) > 0.25 || Math.abs(p.y - r.y) > 0.25
                || r.width !== root.width || r.height !== root.height)
            blurSource.sourceRect = Qt.rect(p.x, p.y, root.width, root.height)
    }
    onXChanged: syncBlurRect()
    onYChanged: syncBlurRect()
    onWidthChanged: syncBlurRect()
    onHeightChanged: syncBlurRect()
    onVisibleChanged: if (root.visible) syncBlurRect()
    onBackdropChanged: syncBlurRect()
    onBlurChanged: if (root.blur > 0.001) syncBlurRect()
    onGlassActiveChanged: if (root.glassActive) syncBlurRect()

    Connections {
        target: Theme
        enabled: root.visible && root.glassActive && root.blur > 0.001 && root.backdrop !== null
        function onClockChanged() { root.syncBlurRect() }
    }

    // Liquid body: banded fill, drifting light/dark patches, rim, gloss and sheen sweeps.
    // Colours are passed as numeric sRGB components (vec4) so what QML picks is what shows.
    ShaderEffect {
        id: glass
        anchors.fill: parent
        visible: root.glassActive
        fragmentShader: "qrc:/shaders/glass.frag.qsb"
        property vector4d uSize: Qt.vector4d(root.width, root.height, root.radius, 0)
        property vector4d uFill: Qt.vector4d(root.fillTop.r, root.fillTop.g, root.fillTop.b, root.fillTop.a)
        property vector4d uFill2: Qt.vector4d(root.fillBottom.r, root.fillBottom.g, root.fillBottom.b, root.fillBottom.a)
        property vector4d uBorder: Qt.vector4d(root.borderColor.r, root.borderColor.g, root.borderColor.b, root.borderColor.a)
        property vector4d uAccent: Qt.vector4d(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55)
        property vector4d uTime: Qt.vector4d(root.clock, root.highlight ? 1.0 : 0.0, 0, 0)
        property vector4d uParams: Qt.vector4d(
            root.liquid ? 1.0 : 0.0,
            (root.sweep && root.sheenOn) ? 1.0 : 0.0,
            0.0,
            root.seed)
    }

    Item {
        id: contentArea
        anchors.fill: parent
        z: 1
    }

    // Hover sweeps are disabled in v3; kept as a no-op so existing callers still work.
    function triggerSweep() {
    }

    Component.onCompleted: {
        // Freeze the seed once so sliding panels do not jitter the sweep phase.
        var s = root.x * 13.7 + root.y * 7.3 + root.width * 0.031 + root.height * 0.017
        s = s - Math.floor(s)
        if (!(s > 0.01) || !(s < 0.99))
            s = 0.37
        root.seed = s
        Qt.callLater(root.syncBlurRect)
    }
}
