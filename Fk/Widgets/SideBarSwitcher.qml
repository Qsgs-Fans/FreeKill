import QtQuick
import QtQuick.Controls

import Fk
import Fk.Widgets as W

ListView {
  id: root
  clip: true
  width: 130
  height: parent.height - 20
  y: 10
  ScrollBar.vertical: CommonScrollBar {}
  flickableDirection: Flickable.AutoFlickIfNeeded

  property alias background: bg
  Rectangle {
    id: bg
    z: -5
    anchors.fill: parent
    color: Config.surfaceColor
  }

  highlight: Rectangle {
    color: Config.selectedColor
    radius: 16
    scale: 0.9
  }
  highlightMoveDuration: 150

  delegate: Item {
    width: root.width
    height: 46

    Text {
      color: parent.ListView.isCurrentItem ? Config.accentColor : Config.inkColor
      font.bold: parent.ListView.isCurrentItem
      text: Lua.tr(name)
      anchors.centerIn: parent
    }

    W.TapHandler {
      onTapped: {
        root.currentIndex = index;
      }
    }
  }
}
