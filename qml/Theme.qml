pragma Singleton
import QtQuick
import AuroraHub

QtObject {
    readonly property string font: "Inter"
    readonly property int wRegular: 400
    readonly property int wMedium: 500
    readonly property int wSemiBold: 600
    readonly property int wBold: 700

    // Ground
    readonly property color ground: "#09090C"
    readonly property color surface: "#121216"

    // Ink
    readonly property color ink: "#F4F3F8"
    readonly property color inkSoft: "#C6C4D0"
    readonly property color inkMuted: "#9896A5"
    readonly property color inkDim: "#858392"
    readonly property color inkFaint: "#615F6D"

    // Accent
    readonly property color accent: "#CDB9FF"
    readonly property color accentSoft: "#B49BF3"
    readonly property color accentDeep: "#8A6FE0"
    readonly property color accentInk: "#1A1526"

    // Glass
    readonly property color glassTop: "#14FFFFFF"
    readonly property color glassBottom: "#07FFFFFF"
    readonly property color glassBorder: "#1FFFFFFF"
    readonly property color hairline: "#14FFFFFF"
    readonly property color hairlineStrong: "#29FFFFFF"
    readonly property color hover: "#0EFFFFFF"

    // Rows
    readonly property color rowTop: "#0FFFFFFF"
    readonly property color rowBottom: "#08FFFFFF"
    readonly property color rowBorder: "#14FFFFFF"
    readonly property color rowHover: "#16FFFFFF"

    readonly property color danger: "#FF8A9A"

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
}
