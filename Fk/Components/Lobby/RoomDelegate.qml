import QtQuick
import QtQuick.Controls

import Fk

Item {
  id: root

  width: GridView.view.cellWidth - 8
  height: 60

  required property int roomId
  required property string roomName
  required property string gameMode
  required property int playerNum
  required property int capacity
  required property bool hasPassword
  required property bool outdated

  required property var timer

  Rectangle {
    anchors.fill: parent
    radius: 10
    color: root.outdated ? Config.panelColor : Config.surfaceColor
    border.color: Config.lineColor
    Text {
      x: 10; y: 7
      width: capacityText.x - 16
      elide: Text.ElideRight
      text: Lua.tr(root.gameMode) + "  #" + root.roomId
      font.pixelSize: Config.uiFontSize(13)
      font.bold: true
      font.strikeout: root.outdated
      color: Config.inkColor
    }
    Text {
      id: capacityText
      y: 7
      anchors.right: parent.right
      anchors.rightMargin: 10
      text: root.playerNum + "/" + root.capacity
      font.pixelSize: Config.uiFontSize(13)
      font.bold: true
      color: root.playerNum >= root.capacity ? Config.mutedColor : Config.accentColor
    }
    Text {
      x: 10; y: 34
      width: enterButton.x - 16
      text: root.roomName
      textFormat: Text.PlainText
      elide: Text.ElideRight
      visible: !passwordEdit.visible
      color: Config.mutedColor
      font.pixelSize: Config.uiFontSize(12)
    }
    Rectangle {
      x: 9; y: parent.height - 3; height: 2
      width: (parent.width - 18) * Math.min(1, root.playerNum / Math.max(1,root.capacity))
      color: Config.accentColor
    }

    TextField {
      id: passwordEdit
      visible: hasPassword && !outdated
      x: 6; y: 26
      width: enterButton.x - 10
      height: 30
      padding: 4
      font.pixelSize: Config.uiFontSize(12)
      echoMode: TextInput.Password
      placeholderText: root.roomName
      ToolTip.visible: hovered
      ToolTip.text: root.roomName
    }

    ToolButton {
      id: enterButton
      text: Lua.tr("Enter")
      enabled: !outdated && !timer.running && playerNum < capacity
      font.pixelSize: Config.uiFontSize(13)
      width: 42; height: 32; padding: 0
      font.bold: true
      anchors.bottom: parent.bottom
      anchors.right: observeButton.left
      anchors.bottomMargin: 2
      onClicked: {
        timer.start();
        enterRoom(roomId, playerNum, capacity,
        hasPassword ? passwordEdit.text : "");
      }
    }

    ToolButton {
      id: observeButton
      text: Lua.tr("Observe")
      enabled: !outdated && !timer.running
      font.pixelSize: Config.uiFontSize(13)
      width: 42; height: 32; padding: 0
      font.bold: true
      anchors.bottom: parent.bottom
      anchors.right: parent.right
      anchors.bottomMargin: 2
      onClicked: {
        timer.start();
        observeRoomOnly(roomId, hasPassword ? passwordEdit.text : "");
      }
    }
  }
}
