import QtQuick

// Aim tab is intentionally blank.
Item {
    id: root

    property int rev: 0
    property var stateFor: function(rowId) { return false }
    property var onToggle: function(rowId, value) {}
    property var onOpenTune: function(rowId) {}
    property var notify: function(text) {}
    property Item backdrop: null
}
