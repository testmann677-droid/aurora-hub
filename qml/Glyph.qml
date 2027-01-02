import QtQuick
import AuroraHub
import QtQuick.Shapes
import "IconData.js" as IconData

// Crisp, stroke-only Lucide glyph. Coordinates live in a 24x24 box.
// The glyph is rasterised through a 4x multisampled layer at its final pixel size,
// so strokes stay smooth on every scale and backend.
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

    layer.enabled: size > 0
    layer.samples: 4
    layer.smooth: true

    Shape {
        width: root.size
        height: root.size
        antialiasing: true

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            scale: Qt.size(root.size / 24, root.size / 24)
            PathSvg { path: IconData.path(root.name) }
        }
    }
}
