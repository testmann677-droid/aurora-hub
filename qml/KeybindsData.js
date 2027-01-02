// Aurora Hub — Fortnite keybinds (used by macros) and key-name helpers.
// One bind = two slots. Slot 0 and slot 1 can both hold a key; "" means empty.
// The app starts clean: every bind is empty until the user sets it.
.pragma library

var groups = [
    { title: "Building", binds: [
        { id: "wall", label: "Wall" },
        { id: "stair", label: "Stair" },
        { id: "cone", label: "Cone" },
        { id: "floor", label: "Floor" },
        { id: "rotate", label: "Rotate Building" },
        { id: "placeBuilding", label: "Place Building" }
    ] },
    { title: "Editing", binds: [
        { id: "selectEdit", label: "Select Building Edit" },
        { id: "edit", label: "Building Edit" },
        { id: "resetEdit", label: "Reset Building Edit" }
    ] },
    { title: "Movement", binds: [
        { id: "jump", label: "Jump" },
        { id: "sprint", label: "Sprint" },
        { id: "crouch", label: "Crouch" },
        { id: "reload", label: "Reload" },
        { id: "interact", label: "Interact" }
    ] },
    { title: "Weapons", binds: [
        { id: "shoot", label: "Shoot" },
        { id: "pickaxe", label: "Pickaxe" },
        { id: "rifle", label: "Rifle" },
        { id: "shotgun", label: "Shotgun" },
        { id: "smg", label: "SMG" },
        { id: "heals", label: "Heals" },
        { id: "util", label: "Util" }
    ] }
];

// Every bind starts unbound.
var defaults = {
    wall: ["", ""],
    stair: ["", ""],
    cone: ["", ""],
    floor: ["", ""],
    rotate: ["", ""],
    placeBuilding: ["", ""],
    selectEdit: ["", ""],
    edit: ["", ""],
    resetEdit: ["", ""],
    jump: ["", ""],
    sprint: ["", ""],
    crouch: ["", ""],
    reload: ["", ""],
    interact: ["", ""],
    shoot: ["", ""],
    pickaxe: ["", ""],
    rifle: ["", ""],
    shotgun: ["", ""],
    smg: ["", ""],
    heals: ["", ""],
    util: ["", ""]
};

var keyNames = [
    "LMB", "RMB", "MMB", "M4", "M5", "Wheel Up", "Wheel Down",
    "Tab", "Space", "LShift", "RShift", "LeftCtrl", "RightCtrl", "L Alt", "R Alt",
    "Insert", "Delete", "End", "Home", "PgUp", "PgDn",
    "Up", "Down", "Left", "Right",
    "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12",
    "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P",
    "A", "S", "D", "F", "G", "H", "J", "K", "L",
    "Z", "X", "C", "V", "B", "N", "M",
    "1", "2", "3", "4", "5", "6", "7", "8", "9", "0"
];

function defaultKeybinds() {
    var out = {};
    for (var k in defaults)
        out[k] = defaults[k].slice();
    return out;
}

function findBind(id) {
    for (var g = 0; g < groups.length; g++) {
        var binds = groups[g].binds;
        for (var i = 0; i < binds.length; i++) {
            if (binds[i].id === id)
                return binds[i];
        }
    }
    return null;
}

function bindLabel(id) {
    var b = findBind(id);
    return b ? b.label : id;
}

// First non-empty key of a bind, or "".
function firstKey(binds, id) {
    var arr = binds && binds[id] ? binds[id] : [];
    for (var i = 0; i < arr.length; i++) {
        if (arr[i] && arr[i] !== "")
            return arr[i];
    }
    return "";
}

// Key of one slot, falling back to the other slot when the slot is empty.
function keyAt(binds, id, slot) {
    var arr = binds && binds[id] ? binds[id] : [];
    var s = slot === 1 ? 1 : 0;
    if (arr[s] && arr[s] !== "")
        return arr[s];
    var other = s === 0 ? 1 : 0;
    if (arr[other] && arr[other] !== "")
        return arr[other];
    return "";
}

// True for mouse buttons and wheel keys.
function isMouseKey(key) {
    var k = canonicalKey(key);
    return k === "LMB" || k === "RMB" || k === "MMB" || k === "M4" || k === "M5"
        || k === "Wheel Up" || k === "Wheel Down";
}

// First filled keyboard key of a bind, or "".
function keyboardKey(binds, id) {
    var arr = binds && binds[id] ? binds[id] : [];
    for (var i = 0; i < arr.length; i++) {
        if (arr[i] && arr[i] !== "" && !isMouseKey(arr[i]))
            return arr[i];
    }
    return "";
}

// First filled key of a bind (keyboard or mouse), or "".
function anyKey(binds, id) {
    return firstKey(binds, id);
}

// True when at least one key is filled and every filled key is a mouse button.
function isMouseOnly(binds, id) {
    var arr = binds && binds[id] ? binds[id] : [];
    var filled = 0;
    for (var i = 0; i < arr.length; i++) {
        if (arr[i] && arr[i] !== "") {
            filled++;
            if (!isMouseKey(arr[i]))
                return false;
        }
    }
    return filled > 0;
}

// Number of filled slots for a bind (0, 1 or 2).
function filledSlots(binds, id) {
    var arr = binds && binds[id] ? binds[id] : [];
    var n = 0;
    for (var i = 0; i < arr.length; i++) {
        if (arr[i] && arr[i] !== "")
            n++;
    }
    return n;
}

// Next slot that holds a key (for click-to-choose when a bind has two keys).
function nextFilledSlot(binds, id, slot) {
    var arr = binds && binds[id] ? binds[id] : [];
    var start = slot === 1 ? 1 : 0;
    var other = start === 0 ? 1 : 0;
    if (arr[start] && arr[start] !== "" && arr[other] && arr[other] !== "")
        return other;
    return start;
}

// Slot index (0 or 1) that holds `key`, or -1 when neither slot has it.
function slotForKey(binds, id, key) {
    var arr = binds && binds[id] ? binds[id] : [];
    for (var s = 0; s < arr.length && s < 2; s++) {
        if (keyMatches(arr[s], key))
            return s;
    }
    return -1;
}

// ——————————————— Key-name normalisation ———————————————
// One canonical name for a key, no matter if it comes from a keyboard legend,
// a Fortnite keybind or a capture overlay press.
var _canonical = {
    "space": "Space",
    "shift": "LShift", "lshift": "LShift", "leftshift": "LShift",
    "rshift": "RShift", "rightshift": "RShift",
    "ctrl": "LeftCtrl", "control": "LeftCtrl", "leftctrl": "LeftCtrl", "lctrl": "LeftCtrl", "leftcontrol": "LeftCtrl",
    "rctrl": "RightCtrl", "rightctrl": "RightCtrl", "rightcontrol": "RightCtrl",
    "alt": "L Alt", "lalt": "L Alt", "leftalt": "L Alt",
    "ralt": "R Alt", "rightalt": "R Alt",
    "ins": "Insert", "insert": "Insert",
    "del": "Delete", "delete": "Delete",
    "esc": "Esc", "escape": "Esc",
    "back": "Backspace", "backspace": "Backspace",
    "enter": "Enter", "return": "Enter", "ent": "Enter",
    "caps": "CapsLock", "capslock": "CapsLock",
    "tab": "Tab",
    "win": "Win", "windows": "Win",
    "fn": "Fn",
    "pgup": "PgUp", "pageup": "PgUp",
    "pgdn": "PgDn", "pagedown": "PgDn",
    "home": "Home", "end": "End",
    "up": "Up", "down": "Down", "left": "Left", "right": "Right",
    "lmb": "LMB", "leftclick": "LMB", "leftmouse": "LMB", "mouse1": "LMB",
    "rmb": "RMB", "rightclick": "RMB", "rightmouse": "RMB", "mouse2": "RMB",
    "mmb": "MMB", "middleclick": "MMB", "middlemouse": "MMB", "mouse3": "MMB",
    "m4": "M4", "mouse4": "M4", "xbutton1": "M4", "side1": "M4", "sidebutton1": "M4", "backbutton": "M4",
    "m5": "M5", "mouse5": "M5", "xbutton2": "M5", "side2": "M5", "sidebutton2": "M5", "forwardbutton": "M5",
    "wheelup": "Wheel Up", "scrollup": "Wheel Up",
    "wheeldown": "Wheel Down", "scrolldown": "Wheel Down",
    "prt": "PrtSc", "prtsc": "PrtSc", "printscreen": "PrtSc",
    "scr": "ScrollLock", "scrolllock": "ScrollLock",
    "pause": "Pause", "num": "Num", "numlock": "Num", "menu": "Menu"
};

var _symbolKeys = "\u2191\u2193\u2190\u2192";

function canonicalKey(name) {
    if (name === null || name === undefined)
        return "";
    var t = String(name).trim();
    if (t === "")
        return "";
    if (t === "\u2191") return "Up";
    if (t === "\u2193") return "Down";
    if (t === "\u2190") return "Left";
    if (t === "\u2192") return "Right";
    var low = t.toLowerCase();
    var compact = low.replace(/[\s_-]+/g, "");
    if (_canonical[compact])
        return _canonical[compact];
    if (/^f([1-9]|1[0-9]|2[0-4])$/.test(low))
        return "F" + low.substring(1);
    if (t.length === 1) {
        // Letters go uppercase; digits and punctuation stay as they are.
        if (t >= "a" && t <= "z")
            return t.toUpperCase();
        return t;
    }
    return t;
}

function keyMatches(a, b) {
    var ca = canonicalKey(a);
    var cb = canonicalKey(b);
    return ca !== "" && cb !== "" && ca === cb;
}

// Legend id used by KeyLayout.js for a key, or "" when the key is not on the deck.
function layoutLegend(name) {
    var c = canonicalKey(name);
    if (c === "")
        return "";
    if (c === "Space") return "space";
    if (c === "LShift" || c === "RShift") return "shift";
    if (c === "LeftCtrl" || c === "RightCtrl") return "ctrl";
    if (c === "L Alt" || c === "R Alt") return "alt";
    if (c === "Insert") return "ins";
    if (c === "Delete") return "del";
    if (c === "Esc") return "esc";
    if (c === "PgUp") return "pgup";
    if (c === "PgDn") return "pgdn";
    if (c === "Home") return "home";
    if (c === "End") return "end";
    if (c === "Up") return "\u2191";
    if (c === "Down") return "\u2193";
    if (c === "Left") return "\u2190";
    if (c === "Right") return "\u2192";
    if (c === "Tab") return "tab";
    if (c === "CapsLock") return "caps";
    if (c === "Enter") return "enter";
    if (c === "Backspace") return "back";
    if (c === "PrtSc") return "prt";
    if (c === "ScrollLock") return "scr";
    if (c === "Pause") return "pause";
    if (c === "Num") return "num";
    if (c === "Win") return "win";
    if (c === "Fn") return "fn";
    if (c === "Menu") return "menu";
    if (/^F\d+$/.test(c)) return c;
    if (/^[A-Z0-9]$/.test(c)) return c;
    if ("`-=[]\\;',./*+".indexOf(c) >= 0) return c;
    return "";
}

// Normalised key name from a Qt key event (Keys.onPressed) or "" when not usable.
function fromKeyEvent(event) {
    var k = event.key;
    if (k === Qt.Key_Escape)
        return "ESC_CANCEL";
    if (k === Qt.Key_Backspace || k === Qt.Key_Delete)
        return "DELETE";
    if (k >= Qt.Key_A && k <= Qt.Key_Z)
        return String.fromCharCode(k);
    if (k >= Qt.Key_0 && k <= Qt.Key_9)
        return String.fromCharCode(k);
    if (k >= Qt.Key_F1 && k <= Qt.Key_F12)
        return "F" + (k - Qt.Key_F1 + 1);
    if (k === Qt.Key_Tab) return "Tab";
    if (k === Qt.Key_Space) return "Space";
    if (k === Qt.Key_Shift) return "LShift";
    if (k === Qt.Key_Control) return "LeftCtrl";
    if (k === Qt.Key_Alt) return "L Alt";
    if (k === Qt.Key_Insert) return "Insert";
    if (k === Qt.Key_End) return "End";
    if (k === Qt.Key_Home) return "Home";
    if (k === Qt.Key_PageUp) return "PgUp";
    if (k === Qt.Key_PageDown) return "PgDn";
    if (k === Qt.Key_Up) return "Up";
    if (k === Qt.Key_Down) return "Down";
    if (k === Qt.Key_Left) return "Left";
    if (k === Qt.Key_Right) return "Right";
    if (k === Qt.Key_Backtab) return "Tab";
    if (k === Qt.Key_Return || k === Qt.Key_Enter) return "Enter";
    if (k === Qt.Key_CapsLock) return "CapsLock";
    if (k === Qt.Key_Minus) return "-";
    if (k === Qt.Key_Equal) return "=";
    if (k === Qt.Key_BracketLeft) return "[";
    if (k === Qt.Key_BracketRight) return "]";
    if (k === Qt.Key_Backslash) return "\\";
    if (k === Qt.Key_Semicolon) return ";";
    if (k === Qt.Key_Apostrophe) return "'";
    if (k === Qt.Key_Comma) return ",";
    if (k === Qt.Key_Period) return ".";
    if (k === Qt.Key_Slash) return "/";
    if (k === Qt.Key_QuoteLeft) return "`";
    return "";
}

// Normalised key name from a mouse press (Qt.LeftButton ...) or "". 
// Side buttons map to M4 (back) and M5 (forward).
function fromMouseButton(button) {
    if (button === Qt.LeftButton) return "LMB";
    if (button === Qt.RightButton) return "RMB";
    if (button === Qt.MiddleButton) return "MMB";
    if (typeof Qt.BackButton !== "undefined" && button === Qt.BackButton) return "M4";
    if (typeof Qt.ForwardButton !== "undefined" && button === Qt.ForwardButton) return "M5";
    // Fallback numeric values for Qt::BackButton (8) and Qt::ForwardButton (16).
    if (button === 8) return "M4";
    if (button === 16) return "M5";
    return "";
}
