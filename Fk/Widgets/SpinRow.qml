// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Fk

ActionRow {
  id: root

  property bool editable: false
  property int from
  property int to
  property int stepSize: 1
  property int value
  property list<var> items: []

  suffixComponent: SpinBox {
    id: spinBox
    editable: root.editable
    from: root.items.length > 0 ? 0 : root.from
    to: root.items.length > 0 ? root.items.length - 1 : root.to
    stepSize: root.stepSize
    value: root.value
    implicitWidth: 136
    implicitHeight: 32

    property bool _syncing: false
    property bool _syncScheduled: false

    validator: root.items.length > 0 ? itemValidator : rangeValidator

    IntValidator {
      id: rangeValidator
      bottom: Math.min(root.from, root.to)
      top: Math.max(root.from, root.to)
    }

    RegularExpressionValidator {
      id: itemValidator
      regularExpression: spinBox.itemRegularExpression()
    }

    function escapeRegularExpression(text) {
      return String(text).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    }

    function itemRegularExpression() {
      if (root.items.length === 0) return /^.*$/;
      const values = [];
      for (let i = 0; i < root.items.length; ++i) {
        const value = String(root.items[i]);
        if (!values.includes(value)) values.push(value);
      }
      return new RegExp("^(" + values.map(escapeRegularExpression).join("|") + ")$");
    }

    function itemIndexFromValue(value) {
      if (root.items.length === 0) return Number(value) || 0;
      const stringValue = String(value);
      for (let i = 0; i < root.items.length; ++i) {
        if (String(root.items[i]) === stringValue) return i;
      }
      const numericValue = Number(value);
      if (!isNaN(numericValue)) {
        let bestIndex = 0;
        let bestDiff = Number.MAX_VALUE;
        for (let i = 0; i < root.items.length; ++i) {
          const itemValue = Number(root.items[i]);
          if (isNaN(itemValue)) continue;
          const diff = Math.abs(itemValue - numericValue);
          if (diff < bestDiff) {
            bestDiff = diff;
            bestIndex = i;
          }
        }
        return bestIndex;
      }
      return 0;
    }

    function itemValueFromIndex(index) {
      if (root.items.length === 0) return Number(index) || 0;
      const safeIndex = Number(index);
      if (!isFinite(safeIndex)) return root.items[0];
      const clampedIndex = Math.min(Math.max(Math.floor(safeIndex), 0), root.items.length - 1);
      return Number(root.items[clampedIndex]) || root.items[clampedIndex];
    }

    function clampIndex(index) {
      if (root.items.length > 0) {
        return Math.min(Math.max(Math.floor(Number(index) || 0), 0), root.items.length - 1);
      }
      return Math.min(Math.max(Number(index) || 0, root.from), root.to);
    }

    function syncFromRoot() {
      spinBox._syncScheduled = false;
      spinBox._syncing = true;
      try {
        if (root.items.length > 0) {
          const itemIndex = clampIndex(itemIndexFromValue(root.value));
          const itemValue = itemValueFromIndex(itemIndex);
          spinBox.value = -1;
          spinBox.value = itemIndex;
          if (root.value !== itemValue) root.value = itemValue;
        } else {
          const boundedValue = Math.min(Math.max(root.value, root.from), root.to);
          spinBox.value = -1;
          spinBox.value = boundedValue;
          if (root.value !== boundedValue) root.value = boundedValue;
        }
      } finally {
        spinBox._syncing = false;
      }
    }

    function scheduleSyncFromRoot() {
      spinBox._syncing = true;
      if (spinBox._syncScheduled) return;
      spinBox._syncScheduled = true;
      Qt.callLater(spinBox.syncFromRoot);
    }

    Component.onCompleted: syncFromRoot()

    Connections {
      target: root
      function onValueChanged() {
        if (!spinBox._syncing) spinBox.syncFromRoot();
      }
      function onFromChanged() { spinBox.scheduleSyncFromRoot(); }
      function onToChanged() { spinBox.scheduleSyncFromRoot(); }
      function onItemsChanged() { spinBox.scheduleSyncFromRoot(); }
    }

    onFromChanged: scheduleSyncFromRoot()
    onToChanged: scheduleSyncFromRoot()

    onValueChanged: {
      if (spinBox._syncing) return;
      if (root.items.length > 0) {
        const mapped = itemValueFromIndex(value);
        if (root.value !== mapped) root.value = mapped;
      } else if (root.value !== value) {
        root.value = value;
      }
    }

    textFromValue: function(value) {
      if (root.items.length === 0) return value;
      const safeIndex = Math.min(Math.max(Math.floor(Number(value) || 0), 0), root.items.length - 1);
      return root.items[safeIndex];
    }

    valueFromText: function(text) {
      if (root.items.length > 0) {
        for (let i = 0; i < root.items.length; ++i) {
          if (String(root.items[i]) === String(text)) return i;
        }
        return Math.min(Math.max(spinBox.value, 0), root.items.length - 1);
      }
      const parsed = Number(text);
      if (isNaN(parsed)) return spinBox.value;
      return Math.min(Math.max(parsed, Math.min(root.from, root.to)), Math.max(root.from, root.to));
    }

    contentItem: TextInput {
      text: spinBox.displayText
      font.family: Config.fontMono
      font.pixelSize: Config.uiFontSize(13)
      font.weight: Font.DemiBold
      color: spinBox.enabled ? Config.surfaceTextColor : Config.disabledTextColor
      selectionColor: Config.primaryContainerColor
      selectedTextColor: Config.primaryContainerTextColor
      horizontalAlignment: Qt.AlignHCenter
      verticalAlignment: Qt.AlignVCenter
      readOnly: !spinBox.editable
      validator: spinBox.validator
      inputMethodHints: spinBox.inputMethodHints
    }

    down.indicator: Rectangle {
      x: 1
      y: 1
      width: 30
      height: parent.height - 2
      radius: 7
      color: spinBox.down.pressed ? Config.surface2Color
           : (spinBox.down.hovered ? Qt.alpha(Config.surfaceTextColor, 0.04) : "transparent")
      UiIcon {
        anchors.centerIn: parent
        name: "minus"
        size: 13
        strokeWidth: 2.0
        iconColor: spinBox.enabled && spinBox.value > spinBox.from
                 ? Config.surfaceVarTextColor : Config.disabledTextColor
      }
    }

    up.indicator: Rectangle {
      x: parent.width - width - 1
      y: 1
      width: 30
      height: parent.height - 2
      radius: 7
      color: spinBox.up.pressed ? Config.surface2Color
           : (spinBox.up.hovered ? Qt.alpha(Config.surfaceTextColor, 0.04) : "transparent")
      UiIcon {
        anchors.centerIn: parent
        name: "plus"
        size: 13
        strokeWidth: 2.0
        iconColor: spinBox.enabled && spinBox.value < spinBox.to
                 ? Config.surfaceVarTextColor : Config.disabledTextColor
      }
    }

    background: Rectangle {
      implicitWidth: 136
      implicitHeight: 32
      radius: 8
      color: spinBox.enabled ? Config.surfaceColor : Config.disabledBgColor
      border.width: spinBox.activeFocus ? 1.5 : 1
      border.color: spinBox.activeFocus ? Config.primaryColor : Config.outlineColor

      Rectangle {
        x: 31
        y: 5
        width: 1
        height: parent.height - 10
        color: Config.outlineVariantColor
      }

      Rectangle {
        x: parent.width - 32
        y: 5
        width: 1
        height: parent.height - 10
        color: Config.outlineVariantColor
      }
    }
  }
}
