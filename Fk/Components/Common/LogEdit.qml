// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls

import Fk
import Fk.Widgets as W

ListView {
  id: root
  property bool chatHistory: false

  clip: true

  highlight: Rectangle { color: root.chatHistory ? "transparent" : Config.lineColor; radius: 5 }
  highlightMoveDuration: 500

  ScrollBar.vertical: ScrollBar {
    parent: root.parent
    anchors.top: root.top
    anchors.right: root.right
    anchors.bottom: root.bottom
  }

  property bool globalChannel: false
  property bool channelActive: true
  readonly property bool readingGlobal: globalChannel && channelActive && visible
  onReadingGlobalChanged: if (readingGlobal) GlobalChat.unread = false
  onGlobalChannelChanged: Qt.callLater(scrollToLatest)

  function scrollToLatest() {
    currentIndex = count - 1;
    positionViewAtEnd();
  }

  Connections {
    target: GlobalChat
    function onArrived() {
      if (!root.globalChannel) return;
      if (root.readingGlobal) GlobalChat.unread = false;
      if (root.currentIndex >= root.count - 2) root.currentIndex = root.count - 1;
    }
  }

  ListModel { id: logModel }
  model: root.globalChannel ? GlobalChat.messages : logModel
  delegate: Rectangle {
    width: root.width
    height: childrenRect.height
    color: "transparent"

    W.TapHandler {
      onTapped: {
        root.currentIndex = index;
      }
    }

    TextEdit {
      color: Config.inkColor
      z: -1 // 挡住我taphandler了
      text: logText
      width: parent.width
      clip: true
      readOnly: true
      selectByKeyboard: true
      selectByMouse: false
      wrapMode: TextEdit.WrapAnywhere
      textFormat: TextEdit.RichText
      font.pixelSize: Config.uiFontSize(16)
    }
  }

  Button {
    text: Lua.tr("Return to Bottom")
    visible: root.count > 0 && root.currentIndex !== root.count - 1
    onClicked: root.scrollToLatest()
  }

  function clear() {
    logModel.clear();
    if (!root.globalChannel) root.currentIndex = 0;
  }

  function append(data) {
    const autoScroll = root.currentIndex === logModel.count - 1;
    logModel.append(data);
    if (autoScroll && !root.globalChannel) {
      root.currentIndex = logModel.count - 1;
    }
  }
}
