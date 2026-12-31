// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import Fk

Rectangle {
  id: root

  property int value: 0
  property int from: 0
  property int to: 100
  property int stepSize: 1
  property string suffix: ""
  property list<var> items: []

  signal valueModified(int newValue)

  implicitHeight: 32
  implicitWidth: 124
  radius: 8
  color: enabled ? Config.surfaceColor : Config.disabledBgColor
  border.width: 1
  border.color: Config.outlineColor

  function itemIndex() {
    if (items.length === 0) return value;
    for (let i = 0; i < items.length; ++i) {
      if (Number(items[i]) === value || String(items[i]) === String(value)) return i;
    }
    return 0;
  }

  readonly property bool canDec: enabled && (items.length > 0 ? itemIndex() > 0 : value > Math.min(from, to))
  readonly property bool canInc: enabled && (items.length > 0 ? itemIndex() < items.length - 1 : value < Math.max(from, to))

  function step(delta) {
    if (items.length > 0) {
      const idx = Math.max(0, Math.min(items.length - 1, itemIndex() + delta));
      const next = Number(items[idx]);
      const resolved = isNaN(next) ? items[idx] : next;
      if (root.value !== resolved) {
        root.value = resolved;
        root.valueModified(root.value);
      }
      return;
    }
    const lo = Math.min(from, to);
    const hi = Math.max(from, to);
    const next = Math.max(lo, Math.min(hi, value + delta * stepSize));
    if (root.value !== next) {
      root.value = next;
      root.valueModified(root.value);
    }
  }

  RowLayout {
    anchors.fill: parent
    spacing: 0

    Rectangle {
      Layout.preferredWidth: 30
      Layout.fillHeight: true
      radius: 7
      color: decMouse.pressed && root.canDec ? Config.surface2Color
           : (decMouse.containsMouse && root.canDec ? Qt.alpha(Config.surfaceTextColor, 0.04) : "transparent")

      UiIcon {
        anchors.centerIn: parent
        name: "minus"
        size: 13
        strokeWidth: 2.0
        iconColor: root.canDec ? Config.surfaceVarTextColor : Config.disabledTextColor
      }

      MouseArea {
        id: decMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.canDec
        onClicked: root.step(-1)
      }
    }

    Rectangle {
      Layout.preferredWidth: 1
      Layout.fillHeight: true
      Layout.topMargin: 5
      Layout.bottomMargin: 5
      color: Config.outlineVariantColor
    }

    Text {
      Layout.fillWidth: true
      Layout.fillHeight: true
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: (root.items.length > 0 ? String(root.items[root.itemIndex()]) : String(root.value)) + root.suffix
      color: root.enabled ? Config.surfaceTextColor : Config.disabledTextColor
      font.family: Config.fontMono
      font.pixelSize: Config.uiFontSize(13)
      font.weight: Font.DemiBold
      elide: Text.ElideRight
    }

    Rectangle {
      Layout.preferredWidth: 1
      Layout.fillHeight: true
      Layout.topMargin: 5
      Layout.bottomMargin: 5
      color: Config.outlineVariantColor
    }

    Rectangle {
      Layout.preferredWidth: 30
      Layout.fillHeight: true
      radius: 7
      color: incMouse.pressed && root.canInc ? Config.surface2Color
           : (incMouse.containsMouse && root.canInc ? Qt.alpha(Config.surfaceTextColor, 0.04) : "transparent")

      UiIcon {
        anchors.centerIn: parent
        name: "plus"
        size: 13
        strokeWidth: 2.0
        iconColor: root.canInc ? Config.surfaceVarTextColor : Config.disabledTextColor
      }

      MouseArea {
        id: incMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.canInc
        onClicked: root.step(1)
      }
    }
  }
}
