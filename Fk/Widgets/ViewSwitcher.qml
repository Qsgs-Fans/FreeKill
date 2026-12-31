// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Fk
import Fk.Widgets as W

ListView {
  id: root

  readonly property bool classicHighlight: root.highlight !== null

  interactive: false
  implicitWidth: count > 0 ? count * 100 + (count - 1) * spacing : 400
  height: classicHighlight ? 40 : (Config.touchUi ? Config.touchHeight : 36)
  spacing: classicHighlight ? 0 : 4
  currentIndex: 0
  orientation: Qt.Horizontal
  highlightMoveDuration: 200

  property color fontColor: classicHighlight ? "black" : Config.surfaceVarTextColor

  Rectangle {
    visible: !root.classicHighlight
    anchors.fill: parent
    z: -1
    radius: 10
    color: Config.surface2Color
    border.width: 1
    border.color: Config.outlineVariantColor
  }

  delegate: Item {
    id: segItem
    required property int index
    required property var modelData
    width: 100
    height: root.classicHighlight ? 32 : root.height - 6
    y: root.classicHighlight ? 4 : 3

    readonly property bool active: root.currentIndex === index

    Rectangle {
      visible: !root.classicHighlight
      anchors.fill: parent
      anchors.leftMargin: 3
      anchors.rightMargin: 3
      radius: 7
      color: segItem.active ? Config.primaryContainerColor : "transparent"
    }

    Text {
      text: segItem.modelData
      anchors.centerIn: parent
      color: root.classicHighlight ? root.fontColor
           : (segItem.active ? Config.primaryContainerTextColor : root.fontColor)
      font.family: root.classicHighlight ? Qt.application.font.family : Config.fontBody
      font.pixelSize: root.classicHighlight ? 16 : Config.uiFontSize(13)
      font.bold: root.classicHighlight
      font.weight: root.classicHighlight ? Font.Bold : (segItem.active ? Font.DemiBold : Font.Medium)
    }

    W.TapHandler {
      onTapped: root.currentIndex = segItem.index
    }
  }
}
