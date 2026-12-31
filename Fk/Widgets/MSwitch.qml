// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import Fk

Switch {
  id: root

  padding: 0
  spacing: 8
  implicitWidth: root.text !== "" ? Math.max(42, labelText.implicitWidth) : 42
  implicitHeight: Config.touchUi ? Config.touchHeight : 24
  hoverEnabled: true

  indicator: Rectangle {
    implicitWidth: 42
    implicitHeight: 24
    x: root.leftPadding
    y: parent.height / 2 - height / 2
    radius: 12
    color: !root.enabled ? Config.disabledBgColor
         : (root.checked ? Config.primaryColor : Config.surface3Color)
    border.width: root.checked ? 0 : 1
    border.color: Config.outlineColor

    Behavior on color { ColorAnimation { duration: 140 } }

    Rectangle {
      width: root.down ? 20 : (root.checked ? 18 : 16)
      height: root.checked ? 18 : 16
      radius: height / 2
      y: (parent.height - height) / 2
      x: root.checked ? (parent.width - width - 3) : 4
      color: !root.enabled ? Config.disabledTextColor
           : (root.checked ? Config.primaryTextColor : Config.surfaceVarTextColor)

      Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
      Behavior on width { NumberAnimation { duration: 100 } }
    }
  }

  contentItem: Text {
    id: labelText
    visible: root.text !== ""
    leftPadding: root.text !== "" ? (root.indicator.width + root.spacing) : 0
    text: root.text
    color: root.enabled ? Config.surfaceTextColor : Config.disabledTextColor
    font.family: Config.fontBody
    font.pixelSize: Config.uiFontSize(13)
    verticalAlignment: Text.AlignVCenter
  }
}
