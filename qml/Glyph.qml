import QtQuick
import AuroraHub
import QtQuick.Shapes
import "IconData.js" as IconData

// Crisp, stroke-only Lucide glyph. Coordinates live in a 24x24 box.
Item {
    id: root
    property string name: ""
    property color color: Theme.ink
    property real size: 20
    property real stroke: 1.7

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        antialiasing: true
        opacity: root.opacity

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.size > 0 ? root.stroke * 24 / root.size : 1.7
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: IconData.path(root.name) }
        }
    }
}
