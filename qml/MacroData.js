// Aurora Hub — static UI data for the macro hub.
// Mirrors the layout of the original Infinity 1.1 macro menu.
.pragma library

var initialToggles = {
    "editing.dragEdit": true,
    "editing.quickReset": true,
    "building.instantBuild": true
};

var tabs = [
    { id: "editing", label: "Editing", icon: "layout-grid" },
    { id: "building", label: "Building", icon: "grid-2x2" },
    { id: "movement", label: "Movement", icon: "chevrons-right" },
    { id: "utility", label: "Utility", icon: "zap" },
    { id: "aim", label: "Aim", icon: "crosshair" },
    { id: "keys", label: "Keys", icon: "keyboard" }
];

var rows = {
    editing: [
        { id: "dragEdit", title: "Drag edit", desc: "Hold to select tiles, release to finish.", key: "C", icon: "layout-grid", wait: 15, hold: 1, tiles: 0 },
        { id: "singleEdit", title: "Single edit", desc: "One edit, tile and confirm per press.", key: "Mouse 5", icon: "square-dot", wait: 18, hold: 1, tiles: 1 },
        { id: "doubleEdit", title: "Double edit", desc: "Repeats the whole edit while held.", key: "Mouse 5", icon: "copy", wait: 24, hold: 2, tiles: 1 },
        { id: "simpleEdit", title: "Simple edit", desc: "Repeats only the edit key while held.", key: "C", icon: "repeat", wait: 12, hold: 1, tiles: 0 },
        { id: "quickReset", title: "Quick reset", desc: "Closes an edited piece in one press.", key: "Mouse 5", icon: "rotate-ccw", wait: 9, hold: 1, tiles: 0 },
        { id: "editAssist", title: "Edit assist", desc: "Less mouse movement from tile to tile. For practice.", key: "During drag edit", icon: "grid-2x2", wait: 20, hold: 1, tiles: 2 }
    ],
    building: [
        { id: "instantBuild", title: "Instant build", desc: "Places a piece as soon as you select it.", key: "Piece keys", icon: "grid-2x2", wait: 8, hold: 1, tiles: 0 },
        { id: "prefire", title: "Prefire", desc: "Shoots, then places a wall.", key: "Mouse 4", icon: "crosshair", wait: 14, hold: 1, tiles: 0 },
        { id: "wallRetake", title: "Wall retake", desc: "Shoots, switches to wall, then places it.", key: "F5", icon: "brick-wall", wait: 22, hold: 2, tiles: 1 }
    ],
    movement: [
        { id: "clickSprint", title: "Click sprint", desc: "Taps sprint after each left click.", key: "Left click", icon: "chevrons-right", wait: 10, hold: 1, tiles: 0 },
        { id: "zennMantle", title: "Zenn mantle", desc: "Repeats jump while held.", key: "F6", icon: "move-up", wait: 16, hold: 2, tiles: 0 },
        { id: "crouchPeek", title: "Crouch peek", desc: "Taps crouch when you release left click.", key: "Left click", icon: "chevrons-down-up", wait: 13, hold: 1, tiles: 0 },
        { id: "antiAim", title: "Anti aim", desc: "Repeats crouch while your crouch key is held.", key: "L Ctrl", icon: "move-vertical", wait: 28, hold: 2, tiles: 0 }
    ],
    utility: [
        { id: "weaponPullout", title: "Weapon pullout", desc: "Equips a weapon when an edit finishes.", key: "After edit", icon: "sword", wait: 19, hold: 1, tiles: 0 },
        { id: "quickFire", title: "Quick fire", desc: "Swings the pickaxe, then snaps to the shotgun.", key: "Mouse 5", icon: "zap", wait: 17, hold: 2, tiles: 0 },
        { id: "fastHeal", title: "Fast heal", desc: "Selects your heal slot and uses it.", key: "T", icon: "plus", wait: 11, hold: 1, tiles: 0 },
        { id: "pickup", title: "Pickup", desc: "Repeats interact while held.", key: "B", icon: "arrow-down-to-line", wait: 25, hold: 1, tiles: 0 },
        { id: "ownCombo", title: "Own combo", desc: "Plays back keys you recorded yourself.", key: "None", icon: "list", wait: 15, hold: 1, tiles: 0 }
    ],
    aim: [
        { id: "dynamicSensitivity", title: "Dynamic sensitivity", desc: "Evens out your aim in every direction.", key: "Mouse 4", icon: "waves", wait: 15, hold: 1, tiles: 0 },
        { id: "keepLearning", title: "Keep learning", desc: "Learns from flicks that end in a click.", key: "After a click", icon: "refresh-cw", wait: 15, hold: 1, tiles: 0 }
    ]
};

var tabHints = {
    editing: "",
    building: "",
    movement: "",
    utility: "",
    aim: "",
    keys: "Lift keys, start something. Drag an action to rebind."
};

// Readable key map for the Keys tab. Order follows the original hub.
var actions = [
    { label: "Edit", key: "C" },
    { label: "Wall", key: "Q" },
    { label: "Stairs", key: "E" },
    { label: "Floor", key: "F" },
    { label: "Cone", key: "V" },
    { label: "Place", key: "Left click" },
    { label: "Select", key: "O" },
    { label: "Look around", key: "Mouse 6" },
    { label: "Single edit", key: "Mouse 4" },
    { label: "Double edit", key: "Mouse 5" },
    { label: "Simple edit", key: "X" },
    { label: "Quick reset", key: "F3" },
    { label: "Jump", key: "Space" },
    { label: "Crouch", key: "L Ctrl" },
    { label: "Sprint", key: "L Shift" },
    { label: "Interact", key: "G" },
    { label: "Pickaxe", key: "1" },
    { label: "Shots", key: "Left click" },
    { label: "Stop", key: "F8" },
    { label: "Prefire", key: "F4" },
    { label: "Wall retake", key: "F5" },
    { label: "Zenn mantle", key: "F6" },
    { label: "Quick fire", key: "F7" },
    { label: "Fast heal", key: "F9" },
    { label: "Swap slot", key: "F10" },
    { label: "Own combo", key: "B" },
    { label: "Dynamic sensitivity", key: "N" },
    { label: "Full turn finder", key: "F11" },
    { label: "Open menu", key: "Insert" }
];

// Keyboard layout for the Keys tab. Each row is 15 units wide.
var keyboardRows = [
    [
        { l: "esc", u: 1 }, { l: "F1", u: 1 }, { l: "F2", u: 1 }, { l: "F3", u: 1 }, { l: "F4", u: 1 },
        { l: "F5", u: 1 }, { l: "F6", u: 1 }, { l: "F7", u: 1 }, { l: "F8", u: 1 }, { l: "F9", u: 1 },
        { l: "F10", u: 1 }, { l: "F11", u: 1 }, { l: "F12", u: 1 }, { l: "ins", u: 1 }, { l: "del", u: 1 }
    ],
    [
        { l: "`", u: 1 }, { l: "1", u: 1 }, { l: "2", u: 1 }, { l: "3", u: 1 }, { l: "4", u: 1 },
        { l: "5", u: 1 }, { l: "6", u: 1 }, { l: "7", u: 1 }, { l: "8", u: 1 }, { l: "9", u: 1 },
        { l: "0", u: 1 }, { l: "-", u: 1 }, { l: "=", u: 1 }, { l: "back", u: 2 }
    ],
    [
        { l: "tab", u: 1.5 }, { l: "Q", u: 1 }, { l: "W", u: 1 }, { l: "E", u: 1 }, { l: "R", u: 1 },
        { l: "T", u: 1 }, { l: "Y", u: 1 }, { l: "U", u: 1 }, { l: "I", u: 1 }, { l: "O", u: 1 },
        { l: "P", u: 1 }, { l: "[", u: 1 }, { l: "]", u: 1 }, { l: "\\", u: 1.5 }
    ],
    [
        { l: "caps", u: 1.75 }, { l: "A", u: 1 }, { l: "S", u: 1 }, { l: "D", u: 1 }, { l: "F", u: 1 },
        { l: "G", u: 1 }, { l: "H", u: 1 }, { l: "J", u: 1 }, { l: "K", u: 1 }, { l: "L", u: 1 },
        { l: ";", u: 1 }, { l: "'", u: 1 }, { l: "enter", u: 2.25 }
    ],
    [
        { l: "shift", u: 2.25 }, { l: "Z", u: 1 }, { l: "X", u: 1 }, { l: "C", u: 1 }, { l: "V", u: 1 },
        { l: "B", u: 1 }, { l: "N", u: 1 }, { l: "M", u: 1 }, { l: ",", u: 1 }, { l: ".", u: 1 },
        { l: "/", u: 1 }, { l: "shift", u: 2.75 }
    ],
    [
        { l: "ctrl", u: 1.5 }, { l: "alt", u: 1.5 }, { l: "space", u: 9 }, { l: "alt", u: 1.5 }, { l: "ctrl", u: 1.5 }
    ]
];

var keyLights = {
    "1": true, "Q": true, "E": true, "F": true, "G": true, "O": true, "X": true, "C": true, "V": true,
    "B": true, "N": true, "F3": true, "F4": true, "F5": true, "F6": true, "F7": true, "F8": true,
    "F9": true, "F10": true, "F11": true, "ins": true, "alt": true, "space": true, "shift": true,
    "ctrl": true
};

var extraOptions = ["Reset tiles first", "Equip pickaxe", "Shoot after"];

function findRow(tabId, rowId) {
    var list = rows[tabId] || [];
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === rowId)
            return list[i];
    }
    return null;
}

function tabLabel(tabId) {
    for (var i = 0; i < tabs.length; i++) {
        if (tabs[i].id === tabId)
            return tabs[i].label;
    }
    return "";
}

function defaultToggles() {
    var out = {};
    for (var tabId in rows) {
        var list = rows[tabId];
        for (var i = 0; i < list.length; i++) {
            var key = tabId + "." + list[i].id;
            out[key] = initialToggles[key] === true;
        }
    }
    return out;
}

function buildSearchIndex() {
    var out = [];
    for (var t = 0; t < tabs.length; t++) {
        var tab = tabs[t];
        out.push({
            kind: "tab", tabId: tab.id, rowId: "", title: tab.label,
            desc: tab.id === "keys" ? "Keyboard map and key bindings" : "Macros, keys and tuning",
            icon: tab.icon, keyLabel: "", tabLabel: tab.label
        });
        var list = rows[tab.id] || [];
        for (var i = 0; i < list.length; i++) {
            var r = list[i];
            out.push({
                kind: "macro", tabId: tab.id, rowId: r.id, title: r.title, desc: r.desc,
                icon: r.icon, keyLabel: r.key, tabLabel: tab.label
            });
        }
    }
    out.push({ kind: "settings", tabId: "", rowId: "", title: "Settings", desc: "Background style and cursor light", icon: "sliders-horizontal", keyLabel: "", tabLabel: "Aurora Hub" });
    out.push({ kind: "about", tabId: "", rowId: "", title: "About & credits", desc: "Licenses and credits", icon: "info", keyLabel: "", tabLabel: "Aurora Hub" });
    return out;
}
