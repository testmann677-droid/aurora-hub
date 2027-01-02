// Aurora Hub — static UI data for the macro hub.
// The app starts clean: every module is off and every key is unbound.
.pragma library

var initialToggles = {};

var tabs = [
    { id: "editing", label: "Editing", icon: "pencil" },
    { id: "building", label: "Building", icon: "hammer" },
    { id: "movement", label: "Movement", icon: "move" },
    { id: "utility", label: "Utility", icon: "wrench" },
    { id: "aim", label: "Aim", icon: "crosshair" },
    { id: "keys", label: "Keybinds", icon: "keyboard" }
];

var rows = {
    editing: [
        { id: "dragEdit", title: "Drag edit", desc: "Hold edit, then hold Select Edit.", key: "", icon: "mouse-pointer-2", wait: 15, hold: 1, tiles: 0 },
        { id: "singleEdit", title: "Single edit", desc: "Edits, then selects the building once.", key: "", icon: "square-dot", wait: 18, hold: 1, tiles: 1 },
        { id: "doubleEdit", title: "Rapid edit", desc: "Repeats the single edit while held.", key: "", icon: "copy", wait: 24, hold: 2, tiles: 1 },
        { id: "simpleEdit", title: "Simple edit", desc: "Spams Building Edit while held.", key: "", icon: "repeat", wait: 12, hold: 1, tiles: 0 }
    ],
    building: [
        { id: "instantBuild", title: "Instant build", desc: "Holds Place Building while toggled on.", key: "", icon: "hammer", wait: 8, hold: 1, tiles: 0 },
        { id: "prefire", title: "Prefire", desc: "Shoot, delay, Wall, then Place Building.", key: "", icon: "crosshair", wait: 14, hold: 1, tiles: 0 },
        { id: "wallRetake", title: "Wall retake", desc: "Hold Shoot. Release to place a Wall.", key: "", icon: "brick-wall", wait: 22, hold: 2, tiles: 1 }
    ],
    movement: [
        { id: "clickSprint", title: "Click sprint", desc: "Taps Sprint after each Shoot press.", key: "", icon: "move", wait: 10, hold: 1, tiles: 0 },
        { id: "zennMantle", title: "Zenn mantle", desc: "Stair or Wall / Floor with Jump spam.", key: "", icon: "move-up", wait: 16, hold: 2, tiles: 0 },
        { id: "crouchPeek", title: "Crouch peek", desc: "Crouches before each shot.", key: "", icon: "chevrons-down-up", wait: 13, hold: 1, tiles: 0 },
        { id: "antiAim", title: "Anti aim", desc: "Spams Crouch while activation is on.", key: "", icon: "move-vertical", wait: 28, hold: 2, tiles: 0 }
    ],
    utility: [
        { id: "weaponPullout", title: "Weapon pullout", desc: "Pulls a weapon before or after edit.", key: "", icon: "sword", wait: 19, hold: 1, tiles: 0 },
        { id: "fastHeal", title: "Fast heal", desc: "Selects Util, delays, then shoots.", key: "", icon: "plus", wait: 11, hold: 1, tiles: 0 },
        { id: "pickup", title: "Pickup", desc: "Repeats Interact while held or toggled.", key: "", icon: "arrow-down-to-line", wait: 25, hold: 1, tiles: 0 }
    ],
    aim: []
};

// Own combo is shown as sub-tabs in the Utility tab, not as a normal row.
var comboRow = { id: "ownCombo", title: "Own combo", desc: "Record your own key sequences.", key: "", icon: "list", wait: 15, hold: 1, tiles: 0 };

var tabHints = {
    editing: "",
    building: "",
    movement: "",
    utility: "",
    aim: "",
    keys: ""
};

// Kept for compatibility. Keyboard lighting is computed from real bindings.
var keyLights = {};

function findRow(tabId, rowId) {
    var list = rows[tabId] || [];
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === rowId)
            return list[i];
    }
    if (tabId === "utility" && rowId === comboRow.id)
        return comboRow;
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
        if (tab.id === "aim")
            continue
        out.push({
            kind: "tab", tabId: tab.id, rowId: "", title: tab.label,
            desc: tab.id === "keys" ? "Keyboard layouts and Fortnite keybinds" : "Macros, keys and tuning",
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
        if (tab.id === "utility") {
            out.push({
                kind: "combo", tabId: "utility", rowId: comboRow.id, title: comboRow.title,
                desc: comboRow.desc, icon: comboRow.icon, keyLabel: comboRow.key, tabLabel: tab.label
            });
        }
    }
    out.push({ kind: "settings", tabId: "", rowId: "", title: "Settings", desc: "Background, glass and cursor light.", icon: "sliders-horizontal", keyLabel: "", tabLabel: "Aurora Hub" });
    return out;
}
