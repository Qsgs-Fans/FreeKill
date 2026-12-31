// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import Fk

RowLayout {
  id: root

  property string text: ""
  property string trailingText: ""
  property bool showRule: true

  spacing: 8

  Rectangle {
    width: 3
    height: 12
    radius: 1.5
    color: Config.primaryColor
    Layout.alignment: Qt.AlignVCenter
  }

  Text {
    text: root.text
    color: Config.primaryColor
    font.family: Config.fontBody
    font.pixelSize: Config.uiFontSize(13)
    font.weight: Font.DemiBold
    Layout.alignment: Qt.AlignVCenter
  }

  Rectangle {
    visible: root.showRule
    Layout.fillWidth: true
    height: 1
    color: Config.outlineVariantColor
    Layout.alignment: Qt.AlignVCenter
  }

  Item {
    visible: !root.showRule
    Layout.fillWidth: true
  }

  Text {
    visible: root.trailingText !== ""
    text: root.trailingText
    color: Config.surfaceFaintTextColor
    font.family: Config.fontBody
    font.pixelSize: Config.uiFontSize(12)
    Layout.alignment: Qt.AlignVCenter
  }
}
