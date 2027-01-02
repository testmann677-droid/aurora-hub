pragma Singleton
import QtQuick
import AuroraHub

QtObject {
    readonly property string font: "Inter"
    readonly property int wRegular: 400
    readonly property int wMedium: 500
    readonly property int wSemiBold: 600
    readonly property int wBold: 700

    // Ground (true neutral grey, no blue)
    readonly property color ground: "#0A0A0A"
    readonly property color surface: "#131313"

    // Ink (neutral greys, R = G = B)
    readonly property color ink: "#F4F4F4"
    readonly property color inkSoft: "#CCCCCC"
    readonly property color inkMuted: "#9C9C9C"
    readonly property color inkDim: "#939393"
    readonly property color inkFaint: "#7A7A7A"

    // Accent — neutral silver-white
    readonly property color accent: "#ECECEC"
    readonly property color accentSoft: "#D8D8D8"
    readonly property color accentDeep: "#BCBCBC"
    readonly property color accentInk: "#131313"
    readonly property color focusRing: "#66ECECEC"

    // Status (neutral greys only — no hue anywhere in the UI)
    readonly property color positive: "#DEDEDE"
    readonly property color positiveDim: "#26DEDEDE"
    readonly property color danger: "#F2F2F2"

    // Glass (white overlays stay neutral; QML order is #AARRGGBB)
    readonly property color glassTop: "#17FFFFFF"
    readonly property color glassBottom: "#07FFFFFF"
    readonly property color glassBorder: "#24FFFFFF"
    readonly property color hairline: "#14FFFFFF"
    readonly property color hairlineStrong: "#2EFFFFFF"
    readonly property color hover: "#0EFFFFFF"
    readonly property color sheenColor: "#F2F2F2"
    readonly property color sheenDim: "#59F2F2F2"

    // Global switch for glass light sweeps (Settings → Light sweeps).
    property bool sheen: true

    // Background motion speed multiplier (Settings → Motion speed).
    property real motionSpeed: 1.0

    // Glass frost (0 = clear, 1 = fully frosted). Applies evenly to every
    // non-background panel: shelf, tabs, rows, cards, sheets and lists.
    property real tabFrost: 0.65
    readonly property real frost: tabFrost

    // Cursor light strength (0..1).
    property real cursorStrength: 1.0

    // Shared slow clock in seconds, driven by one timer in Main.qml (~30 fps).
    // Every glass panel and the background read this value, so the app does
    // not run one animation per panel.
    property real clock: 0

    // Rows
    readonly property color rowTop: "#0FFFFFFF"
    readonly property color rowBottom: "#08FFFFFF"
    readonly property color rowBorder: "#14FFFFFF"
    readonly property color rowHover: "#1AFFFFFF"

    // Topography
    readonly property color topoInk: "#E4E4E4"

    // Keyboard (solid graphite deck + keycaps; lit keys are neutral white)
    readonly property color keyDeckTop: "#181818"
    readonly property color keyDeckBottom: "#0D0D0D"
    readonly property color keyDeckBorder: "#1FFFFFFF"
    readonly property color keyTop: "#2A2A2A"
    readonly property color keyBottom: "#181818"
    readonly property color keyLip: "#080808"
    readonly property color keyBorder: "#26FFFFFF"
    readonly property color keyLegend: "#DADADA"
    readonly property color keyLegendDim: "#9A9A9A"
    readonly property color keyLitTop: "#FFFFFF"
    readonly property color keyLitBottom: "#E4E4E4"
    readonly property color keyLitLegend: "#141414"
    readonly property color keyLitGlow: "#40ECECEC"

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
}
