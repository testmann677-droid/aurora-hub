// Aurora Hub — clean top-down keyboard layouts for the Keybinds page.
//
// Three layouts: "60" (compact), "75" (compact with function row and arrows)
// and "100" (full size with navigation cluster and number pad).
//
// Every key is { l: legend, u: width in units, g: extra gap in units BEFORE
// the key }. A row may carry a "trail" value (empty units after its last key).
// All rows of one layout span the same number of units so the board is a
// clean rectangle.
.pragma library

function k(l, u, g) {
    return { l: l, u: u, g: g || 0 };
}

// Number-pad key / full-size key with display (d), canonical (c) override and
// row span (rs). The canonical override keeps numpad keys distinct from the
// main block so they never double-highlight the top-row keys.
function nk(l, d, c, u, g, rs) {
    return { l: l, d: d, c: c, u: u, g: g || 0, rs: rs || 1 };
}

// Empty spacer cell (advances the row without drawing a key).
function sp(u, g) {
    return { l: "", u: u, g: g || 0, blank: true };
}

var layouts = {
    "60": {
        label: "60%",
        rows: [
            { keys: [k("`", 1), k("1", 1), k("2", 1), k("3", 1), k("4", 1), k("5", 1), k("6", 1),
                     k("7", 1), k("8", 1), k("9", 1), k("0", 1), k("-", 1), k("=", 1), k("back", 2)] },
            { keys: [k("tab", 1.5), k("Q", 1), k("W", 1), k("E", 1), k("R", 1), k("T", 1), k("Y", 1),
                     k("U", 1), k("I", 1), k("O", 1), k("P", 1), k("[", 1), k("]", 1), k("\\", 1.5)] },
            { keys: [k("caps", 1.75), k("A", 1), k("S", 1), k("D", 1), k("F", 1), k("G", 1), k("H", 1),
                     k("J", 1), k("K", 1), k("L", 1), k(";", 1), k("'", 1), k("enter", 2.25)] },
            { keys: [k("shift", 2.25), k("Z", 1), k("X", 1), k("C", 1), k("V", 1), k("B", 1), k("N", 1),
                     k("M", 1), k(",", 1), k(".", 1), k("/", 1), k("shift", 2.75)] },
            { keys: [k("ctrl", 1.25), k("win", 1.25), k("alt", 1.25), k("space", 7.5),
                     k("alt", 1.25), k("fn", 1.25), k("ctrl", 1.25)] }
        ]
    },
    "75": {
        label: "75%",
        rows: [
            { trail: 1.25, keys: [k("esc", 1), k("F1", 1, 0.25), k("F2", 1), k("F3", 1), k("F4", 1),
                     k("F5", 1, 0.25), k("F6", 1), k("F7", 1), k("F8", 1),
                     k("F9", 1, 0.25), k("F10", 1), k("F11", 1), k("F12", 1),
                     k("del", 1, 0.25)] },
            { keys: [k("`", 1), k("1", 1), k("2", 1), k("3", 1), k("4", 1), k("5", 1), k("6", 1),
                     k("7", 1), k("8", 1), k("9", 1), k("0", 1), k("-", 1), k("=", 1), k("back", 2),
                     k("home", 1, 0.25)] },
            { keys: [k("tab", 1.5), k("Q", 1), k("W", 1), k("E", 1), k("R", 1), k("T", 1), k("Y", 1),
                     k("U", 1), k("I", 1), k("O", 1), k("P", 1), k("[", 1), k("]", 1), k("\\", 1.5),
                     k("pgup", 1, 0.25)] },
            { keys: [k("caps", 1.75), k("A", 1), k("S", 1), k("D", 1), k("F", 1), k("G", 1), k("H", 1),
                     k("J", 1), k("K", 1), k("L", 1), k(";", 1), k("'", 1), k("enter", 2.25),
                     k("pgdn", 1, 0.25)] },
            { keys: [k("shift", 2.25), k("Z", 1), k("X", 1), k("C", 1), k("V", 1), k("B", 1), k("N", 1),
                     k("M", 1), k(",", 1), k(".", 1), k("/", 1), k("shift", 2.75),
                     k("\u2191", 1, 0.25)] },
            { keys: [k("ctrl", 1.25), k("win", 1.25), k("alt", 1.25), k("space", 5.5),
                     k("alt", 1.25), k("fn", 1.25), k("ctrl", 1.25),
                     k("\u2190", 1, 0.25), k("\u2193", 1), k("\u2192", 1)] }
        ]
    },
    // Full-size board: 15u main block + 0.25 gap + 3u nav cluster + 0.25 gap
    // + 4u numpad = 22.5u on every row. Numpad + and Enter span two rows.
    "100": {
        label: "100%",
        rows: [
            { keys: [k("esc", 1), sp(0.5), k("F1", 1), k("F2", 1), k("F3", 1), k("F4", 1), sp(0.25),
                     k("F5", 1), k("F6", 1), k("F7", 1), k("F8", 1), sp(0.25),
                     k("F9", 1), k("F10", 1), k("F11", 1), k("F12", 1), sp(1.25),
                     k("prt", 1), k("scr", 1), k("pause", 1), sp(0.25), sp(4)] },
            { keys: [k("`", 1), k("1", 1), k("2", 1), k("3", 1), k("4", 1), k("5", 1), k("6", 1),
                     k("7", 1), k("8", 1), k("9", 1), k("0", 1), k("-", 1), k("=", 1), k("back", 2),
                     sp(0.25), k("ins", 1), k("home", 1), k("pgup", 1), sp(0.25),
                     nk("num", "Num", "NumLock", 1), nk("n/div", "/", "Num /", 1),
                     nk("n*", "*", "Num *", 1), nk("n-", "-", "Num -", 1)] },
            { keys: [k("tab", 1.5), k("Q", 1), k("W", 1), k("E", 1), k("R", 1), k("T", 1), k("Y", 1),
                     k("U", 1), k("I", 1), k("O", 1), k("P", 1), k("[", 1), k("]", 1), k("\\", 1.5),
                     sp(0.25), k("del", 1), k("end", 1), k("pgdn", 1), sp(0.25),
                     nk("n7", "7", "Num 7", 1), nk("n8", "8", "Num 8", 1), nk("n9", "9", "Num 9", 1),
                     nk("n+", "+", "Num +", 1, 0, 2)] },
            { keys: [k("caps", 1.75), k("A", 1), k("S", 1), k("D", 1), k("F", 1), k("G", 1), k("H", 1),
                     k("J", 1), k("K", 1), k("L", 1), k(";", 1), k("'", 1), k("enter", 2.25),
                     sp(0.25), sp(3), sp(0.25),
                     nk("n4", "4", "Num 4", 1), nk("n5", "5", "Num 5", 1), nk("n6", "6", "Num 6", 1),
                     sp(1)] },
            { keys: [k("shift", 2.25), k("Z", 1), k("X", 1), k("C", 1), k("V", 1), k("B", 1), k("N", 1),
                     k("M", 1), k(",", 1), k(".", 1), k("/", 1), k("shift", 2.75),
                     sp(0.25), sp(1), k("\u2191", 1), sp(1), sp(0.25),
                     nk("n1", "1", "Num 1", 1), nk("n2", "2", "Num 2", 1), nk("n3", "3", "Num 3", 1),
                     nk("nenter", "Enter", "Num Enter", 1, 0, 2)] },
            { keys: [k("ctrl", 1.25), k("win", 1.25), k("alt", 1.25), k("space", 6.25),
                     k("alt", 1.25), k("win", 1.25), k("menu", 1.25), k("ctrl", 1.25),
                     sp(0.25), k("\u2190", 1), k("\u2193", 1), k("\u2192", 1), sp(0.25),
                     nk("n0", "0", "Num 0", 2), nk("n.", ".", "Num .", 1), sp(1)] }
        ]
    }
};

// Sum of key widths and gaps in a row (units).
function rowUnits(row) {
    var sum = 0;
    for (var i = 0; i < row.keys.length; i++)
        sum += row.keys[i].u + row.keys[i].g;
    return sum;
}

// Total horizontal span of a row, including any empty trailing space (units).
function rowSpan(row) {
    return rowUnits(row) + (row.trail || 0);
}

// Normalised row list for a layout id.
function rowsFor(id) {
    var layout = layouts[id] || layouts["75"];
    var out = [];
    for (var r = 0; r < layout.rows.length; r++) {
        var row = layout.rows[r];
        out.push({ keys: row.keys, trail: row.trail || 0 });
    }
    return out;
}

// Widest row span of a layout (the grid width in units).
function layoutUnits(id) {
    var rows = rowsFor(id);
    var best = 1;
    for (var i = 0; i < rows.length; i++)
        best = Math.max(best, rowSpan(rows[i]));
    return best;
}
