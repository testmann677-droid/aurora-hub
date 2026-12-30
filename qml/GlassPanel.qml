import QtQuick
import AuroraHub
import QtQuick.Effects

// Rounded glass surface: optional backdrop blur, tint gradient, hairline border, top specular.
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

    default property alias content: contentArea.data
    property alias contentItem: contentArea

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
        opacity: root.shadow ? 0.62 : 0.0
        layer.enabled: root.shadow
    }
    MultiEffect {
        anchors.fill: shadowSrc
        source: shadowSrc
        visible: root.shadow && shadowSrc.opacity > 0
        blurEnabled: true
        blur: 1.0
        blurMax: 36
        autoPaddingEnabled: true
    }

    // Live frosted backdrop, clipped to the rounded shape by a mask.
    Item {
        id: blurLayer
        anchors.fill: parent
        visible: root.blur > 0.0 && root.backdrop !== null
        opacity: Math.min(1.0, root.blur)

        ShaderEffectSource {
            id: blurSource
            anchors.fill: parent
            live: true
            sourceItem: root.backdrop
            sourceRect: {
                if (!root.backdrop)
                    return Qt.rect(0, 0, 0, 0)
                // touch geometry so the binding re-evaluates on layout changes
                var gx = root.x + root.y + root.width + root.height
                var p = root.mapToItem(root.backdrop, 0, 0)
                return Qt.rect(p.x, p.y, root.width, root.height)
            }
        }
        MultiEffect {
            anchors.fill: parent
            source: blurSource
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1.0
            blurMax: 34
            saturation: 0.12
            brightness: 0.015
            maskEnabled: true
            maskSource: roundMask
        }
        Item {
            id: roundMask
            anchors.fill: parent
            visible: false
            layer.enabled: true
            Rectangle {
                anchors.fill: parent
                radius: root.radius
                color: "white"
                antialiasing: true
            }
        }
    }

    // Tint.
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        antialiasing: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.fillTop }
            GradientStop { position: 1.0; color: root.fillBottom }
        }
    }

    // Border on its own layer so the tint gradient does not fade it.
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        antialiasing: true
        color: "transparent"
        border.width: 1
        border.color: root.borderColor
    }

    // Top specular hairline.
    Rectangle {
        visible: root.highlight
        anchors.top: parent.top
        anchors.topMargin: 1
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(0, parent.width - root.radius * 2.0)
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#00FFFFFF" }
            GradientStop { position: 0.5; color: "#3AFFFFFF" }
            GradientStop { position: 1.0; color: "#00FFFFFF" }
        }
    }

    Item {
        id: contentArea
        anchors.fill: parent
    }
}
