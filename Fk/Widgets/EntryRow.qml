// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import Fk

TextField {
  id: root

  property string title
  property alias value: root.text

  placeholderText: title
  implicitHeight: 38
  leftPadding: 12
  rightPadding: 12
  verticalAlignment: TextInput.AlignVCenter
  selectByMouse: true

  color: enabled ? Config.surfaceTextColor : Config.disabledTextColor
  placeholderTextColor: Config.surfaceFaintTextColor
  selectionColor: Config.primaryContainerColor
  selectedTextColor: Config.primaryContainerTextColor
  font.family: Config.fontBody
  font.pixelSize: Config.uiFontSize(13)

  background: Rectangle {
    radius: 8
    color: root.enabled ? Config.surfaceColor : Config.disabledBgColor
    border.width: root.activeFocus ? 1.5 : 1
    border.color: root.activeFocus ? Config.primaryColor : Config.outlineColor
  }
}
