// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import Fk
import Fk.Widgets as W

ListView {
  id: root
  clip: true
  width: 156
  height: parent.height - 20
  y: 10
  spacing: 3
  topMargin: 8
  bottomMargin: 8
  ScrollBar.vertical: CommonScrollBar {}
  flickableDirection: Flickable.AutoFlickIfNeeded

  property alias background: bg
  Rectangle {
    id: bg
    z: -5
    anchors.fill: parent
    radius: 12
    color: Config.surfaceColor
    border.width: 1
    border.color: Config.outlineVariantColor
  }

  delegate: Item {
    id: navDel
    required property int index
    required property string name
    width: root.width
    height: 38

    readonly property bool active: ListView.isCurrentItem

    Rectangle {
      anchors.fill: parent
      anchors.leftMargin: 8
      anchors.rightMargin: 8
      radius: 9
      color: navDel.active ? Config.primaryContainerColor
           : (navTap.hovered ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent")

      Behavior on color { ColorAnimation { duration: 110 } }
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.leftMargin: 18
      anchors.rightMargin: 14
      text: Lua.tr(navDel.name)
      color: navDel.active ? Config.primaryContainerTextColor : Config.surfaceVarTextColor
      font.family: Config.fontBody
      font.pixelSize: Config.uiFontSize(13)
      font.weight: navDel.active ? Font.DemiBold : Font.Medium
      elide: Text.ElideRight
    }

    HoverHandler {
      id: navTap
    }

    W.TapHandler {
      onTapped: root.currentIndex = navDel.index
    }
  }
}
