// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts

import Fk
import Fk.Widgets as W
import LunarLtk

Rectangle {
  id: root
  property string openPanel: ""
  color: "transparent"
  property bool isLobby: false
  property bool globalChannel: false
  property bool channelActive: true
  readonly property bool cooling: globalChannel ? GlobalChat.remaining > 0 : opTimer.running
  property string otherDraft: ""

  onGlobalChannelChanged: {
    openPanel = "";
    const draft = chatEdit.text;
    chatEdit.text = otherDraft;
    otherDraft = draft;
  }

  function append(chatter) {
    chatLogBox.append({ logText: chatter });
  }

  function loadSkills() {
    skills.clear();
    for (let i = 1; i <= 23; i++) {
      skills.append({ name: "fastchat_m", idx: i });
    }
  }

  function sendCurrentMessage() {
    if (cooling) return;
    const msg = chatEdit.text.trim();
    if (msg === "") return;
    if (globalChannel) {
      if (GlobalChat.send(msg)) chatEdit.clear();
      return;
    }
    opTimer.start();
    ClientInstance.notifyServer("Chat", {
      type: root.isLobby ? 1 : 2,
      msg: chatEdit.text
    });
    chatEdit.text = "";
  }

  Timer {
    id: opTimer
    interval: 1200
  }

  ColumnLayout {
    anchors.fill: parent
    spacing: 0

    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true

      LogEdit {
        id: chatLogBox
        globalChannel: root.globalChannel
        channelActive: root.channelActive
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 10
        anchors.topMargin: 8
        anchors.bottomMargin: 6
      }
    }

    Rectangle {
      visible: root.openPanel === "emoji"
      Layout.fillWidth: true
      Layout.preferredHeight: 124
      color: Config.surface2Color

      Rectangle {
        anchors.top: parent.top
        width: parent.width
        height: 1
        color: Config.outlineVariantColor
      }

      GridView {
        id: emojiSelector
        anchors.fill: parent
        anchors.margins: 6
        cellHeight: 40
        cellWidth: 40
        model: 59
        clip: true
        ScrollBar.vertical: W.CommonScrollBar {}

        delegate: ItemDelegate {
          id: emDel
          required property int index
          width: 38
          height: 38
          leftPadding: 3
          rightPadding: 3
          topPadding: 3
          bottomPadding: 3
          background: Rectangle {
            radius: 6
            color: emDel.hovered ? Config.primaryContainerColor : "transparent"
          }
          contentItem: Image {
            fillMode: Image.PreserveAspectFit
            source: emojiSelector.visible ? Cpp.path + "/image/emoji/" + emDel.index : ""
          }
          onClicked: {
            chatEdit.insert(chatEdit.cursorPosition, "{emoji" + emDel.index + "}");
            chatEdit.forceActiveFocus();
          }
        }
      }
    }

    Rectangle {
      visible: root.openPanel === "sound"
      Layout.fillWidth: true
      Layout.preferredHeight: 164
      color: Config.surface2Color

      Rectangle {
        anchors.top: parent.top
        width: parent.width
        height: 1
        color: Config.outlineVariantColor
      }

      ListView {
        id: soundSelector
        objectName: "chatPhrases"
        anchors.fill: parent
        anchors.margins: 4
        clip: true
        ScrollBar.vertical: W.CommonScrollBar {}
        model: ListModel { id: skills }

        delegate: ItemDelegate {
          id: sndDel
          required property string name
          required property int idx
          width: soundSelector.width
          height: 30
          contentItem: Text {
            text: Lua.tr("$" + sndDel.name + (sndDel.idx ? sndDel.idx.toString() : ""))
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(13)
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
          }
          background: Rectangle {
            radius: 6
            color: sndDel.hovered ? Config.primaryContainerColor : "transparent"
          }
          onClicked: {
            if (root.cooling) return;
            if (root.globalChannel) {
              const phrase = "$" + sndDel.name + ":" + sndDel.idx;
              if (GlobalChat.send(phrase)) root.openPanel = "";
              return;
            }
            opTimer.start();
            const general = (typeof roomScene !== "undefined" && roomScene)
                          ? (roomScene.getPhoto(Self.id)?.general ?? "") : "";
            let skill = "fastchat_m";
            if (general !== "") {
              const data = Ltk.getGeneralDetail(general);
              if (data.gender !== 1) skill = "fastchat_f";
            }
            ClientInstance.notifyServer("Chat", {
              type: root.isLobby ? 1 : 2,
              msg: "$" + skill + ":" + sndDel.idx
            });
            root.openPanel = "";
          }
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      height: 1
      color: Config.outlineVariantColor
    }

    RowLayout {
      Layout.fillWidth: true
      Layout.preferredHeight: Config.touchUi ? Config.touchHeight + 12 : 50
      Layout.leftMargin: 8
      Layout.rightMargin: 10
      spacing: 5

      W.MIconButton {
        id: soundBtn
        visible: !root.isLobby || root.globalChannel
        small: true
        iconName: "volume"
        active: soundSelector.visible
        enabled: !root.cooling
        onClicked: {
          root.openPanel = root.openPanel === "sound" ? "" : "sound";
        }
      }

      W.MIconButton {
        id: emojiBtn
        small: true
        iconName: "smile"
        active: emojiSelector.visible
        onClicked: {
          root.openPanel = root.openPanel === "emoji" ? "" : "emoji";
        }
      }

      Basic.TextField {
        id: chatEdit
        objectName: "chatEdit"
        Layout.fillWidth: true
        Layout.preferredHeight: Config.touchUi ? Config.touchHeight : 34
        leftPadding: 10
        rightPadding: 10
        topPadding: 0
        bottomPadding: 0
        verticalAlignment: TextInput.AlignVCenter
        color: Config.surfaceTextColor
        placeholderTextColor: Config.surfaceFaintTextColor
        selectionColor: Config.primaryContainerColor
        selectedTextColor: Config.primaryContainerTextColor
        placeholderText: root.globalChannel ? "发送到全服…" : "说点什么…"
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(13)
        maximumLength: 300
        selectByMouse: true
        onAccepted: root.sendCurrentMessage()

        background: Rectangle {
          radius: 8
          color: Config.surface2Color
          border.width: chatEdit.activeFocus ? 1 : 0
          border.color: Config.primaryColor
        }
      }

      AbstractButton {
        id: sendBtn
        objectName: "chatSend"
        Layout.preferredWidth: Config.touchUi ? Config.touchHeight : 32
        Layout.preferredHeight: Layout.preferredWidth
        hoverEnabled: true
        enabled: !root.cooling && chatEdit.text.trim().length > 0
        onClicked: root.sendCurrentMessage()

        contentItem: Item {
          Text {
            anchors.centerIn: parent
            visible: root.globalChannel && root.cooling
            color: Config.surfaceVarTextColor
            font.pixelSize: 12
            text: GlobalChat.remaining + "s"
          }
          W.UiIcon {
            anchors.centerIn: parent
            visible: !root.globalChannel || !root.cooling
            name: "send"
            size: Config.touchUi ? 20 : 14
            iconColor: sendBtn.enabled ? Config.primaryTextColor : Config.surfaceVarTextColor
          }
        }

        background: Rectangle {
          radius: height / 2
          color: !sendBtn.enabled ? Config.disabledBgColor
               : (sendBtn.down ? Config.primaryPressColor
                  : (sendBtn.hovered ? Config.primaryHoverColor : Config.primaryColor))
          Behavior on color { ColorAnimation { duration: 110 } }
        }
      }
    }
  }

  Component.onCompleted: {
    loadSkills();
  }
}
