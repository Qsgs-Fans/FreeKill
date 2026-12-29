// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import Fk
import Fk.Widgets as W

W.PageBase {
  id: root

  Rectangle { anchors.fill: parent; z: -10; color: Config.panelColor }

  RowLayout {
    anchors.fill: parent
    spacing: 10

    Rectangle {
      color: Config.surfaceColor
      radius: 6
      width: parent.width * 0.2
      height: parent.height

      ListView {
        id: listView
        clip: true
        //width: parent.width * 0.2
        //height: parent.height
        anchors.fill:parent
        model: ListModel {
          id: modeList
        }
        highlight: Rectangle { color: Config.selectedColor; radius: 5 }
        delegate: Item {
          width: parent.width
          height: 40

          Text {
            color: Config.inkColor
            text: name
            anchors.centerIn: parent
          }

          W.TapHandler {
            onTapped: {
              listView.currentIndex = index;
              detailFlickable.contentY = 0; // 重置滚动条
            }
          }
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.fillHeight: true
      color: Config.surfaceColor
      Flickable {
        id: detailFlickable
        width: parent.width - 16
        height: parent.height - 16
        anchors.centerIn: parent
        contentHeight: modeDesc.height
        ScrollBar.vertical: ScrollBar {}
        clip: true

        Text {
          id: modeDesc
          color: Config.inkColor
          width: parent.width - 16
          wrapMode: Text.WordWrap
          text: Lua.tr(":" + modeList.get(listView.currentIndex).orig_name)
          textFormat: Text.MarkdownText
          font.pixelSize: 16
        }
      }
    }
  }

  Button {
    text: Lua.tr("Quit")
    anchors.top: parent.top
    anchors.right: parent.right
    visible: root.parent instanceof StackView
    onClicked: {
      App.quitPage();
    }
  }

  Component.onCompleted: {
    const mode_data = Lua.getGameModes();
    for (let d of mode_data) {
      modeList.append(d);
    }
    listView.currentIndex = 0;
  }
}
