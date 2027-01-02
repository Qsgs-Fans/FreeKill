// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts

import Fk.Widgets as W
import Fk
import LunarLtk
import Fk.Components.WaitingRoom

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

  function append(chatter, data) {
    let general = data.general;
    let avatar;
    if (general == "__server") {
      general = "";
      avatar = "__server";
    } else if (!Ltk.getPlayer(data.sender)) {
      avatar = "__observer";
    }
    chatLogBox.append({
      avatar: avatar || data.general || "unknown",
      general: general,
      msg: data.msg,
      userName: data.userName,
      userTitle: data.title ?? Config.titleForPlayer(data.sender).title,
      userTitleStyle: data.titleStyle ?? Config.titleForPlayer(data.sender).style,
      time: data.time,
      isSelf: data.sender === Cpp.self.id,
    });
  }

  function clear() {
    chatLogBox.clear();
  }

  function loadGeneralSkillAudios(general) {
    if (general === "") return;
    const sks = Ltk.getGeneralDetail(general).skill;
    sks.forEach(t => {
      if (!t.name.startsWith('#')) {
        const gdata = Ltk.getGeneralData(general);
        const extension = gdata.extension;
        let ret = false;
        for (let i = 0; i < 999; i++) {
          const fname = SkinBank.getAudioRealPath(t.name + "_" + general + (i !== 0 ? i.toString() : ""), extension, "skill");
          if (fname !== undefined) {
            ret = true;
            skills.append({ name: t.name, idx: i, specific: true, general: general });
          } else {
            if (i > 0) break;
          }
        }
        if (!ret) {
          const skilldata = Ltk.getSkillData(t.name);
          if (!skilldata) return;
          const extension = skilldata.extension;
          for (let i = 0; i < 999; i++) {
            const fname = SkinBank.getAudioRealPath(t.name + (i !== 0 ? i.toString() : ""), extension, "skill");
            if (fname !== undefined) {
              skills.append({ name: t.name, idx: i, specific: false, general: general });
            } else {
              if (i > 0) break;
            }
          }
        }
      }
    });
  }

  function findWinDeathAudio(general, isWin) {
    if (general === "") return;
    const extension = Ltk.getGeneralData(general).extension;
    const fname = SkinBank.getAudioRealPath(general, extension, isWin ? "win" : "death");
    if (Backend.exists(fname)) {
      skills.append({ name: (isWin ? "!" : "~") + general, idx: 0, specific: false, general: general });
    }
  }

  function loadSkills() {
    skills.clear();
    const self = Lua.selfPlayer;
    const general = self ? self.general : "";
    if (general) {
      loadGeneralSkillAudios(general);
      findWinDeathAudio(general, true);
      findWinDeathAudio(general, false);
    }
    const deputyGeneral = self ? self.deputyGeneral : "";
    if (deputyGeneral) {
      loadGeneralSkillAudios(deputyGeneral);
      findWinDeathAudio(deputyGeneral, true);
      findWinDeathAudio(deputyGeneral, false);
    }
    for (let i = 1; i <= 23; i++) {
      skills.append({ name: "fastchat_m", idx: i, specific: false, general: "" });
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

  Component {
    id: avatarDelegate
    Item {
      id: chatRow
      readonly property var invitation: root.globalChannel && model.inviteId ? model : null
      width: chatLogBox.width
      height: invitation ? inviteLoader.y + inviteLoader.height + 8 : childrenRect.height + 6

      Avatar {
        id: avatarPic
        width: 34
        height: 34
        general: avatar
        anchors.top: parent.top
        anchors.topMargin: 6
        anchors.left: isSelf ? undefined : parent.left
        anchors.right: !isSelf ? undefined : parent.right
      }

      Item {
        id: chatHeader
        readonly property real availableWidth: Math.max(0, parent.width - avatarPic.width - 14)
        width: Math.min(availableWidth, unameLbl.implicitWidth
                        + (chatTitle.visible ? chatTitle.width + 6 : 0))
        height: Math.max(unameLbl.implicitHeight, chatTitle.visible ? chatTitle.height : 0)
        anchors.top: parent.top
        anchors.topMargin: 4
        anchors.left: isSelf ? undefined : avatarPic.right
        anchors.right: !isSelf ? undefined : avatarPic.left
        anchors.leftMargin: 8
        anchors.rightMargin: 8

        TitleItem {
          id: chatTitle
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, chatHeader.availableWidth * 0.45)
          visible: !Config.hideAllTitles && userTitle !== "" && width > 0
          title: userTitle ? "【" + userTitle + "】" : ""
          style: userTitleStyle
        }

        Text {
          id: unameLbl
          color: Config.surfaceVarTextColor
          anchors.left: chatTitle.visible ? chatTitle.right : parent.left
          anchors.leftMargin: chatTitle.visible ? 6 : 0
          anchors.verticalCenter: parent.verticalCenter
          width: Math.max(0, chatHeader.width - (chatTitle.visible ? chatTitle.width + 6 : 0))
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.Medium
          textFormat: Text.StyledText
          wrapMode: Text.NoWrap
          elide: Text.ElideRight
          text: userName + (general ? (" (" + Lua.tr(general) + ")") : "")
            + ' <font color="#8A857A">' + time + "</font>"
        }
      }

      Loader {
        id: inviteLoader
        active: !!chatRow.invitation
        anchors.left: isSelf ? undefined : avatarPic.right
        anchors.right: isSelf ? avatarPic.left : undefined
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.top: chatHeader.bottom
        anchors.topMargin: 4
        width: Math.min(340, chatHeader.availableWidth)
        sourceComponent: RoomInviteCard { card: chatRow.invitation }
      }

      Text {
        anchors.left: isSelf ? undefined : avatarPic.right
        visible: !chatRow.invitation
        anchors.right: isSelf ? avatarPic.left : undefined
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.top: chatHeader.bottom
        anchors.topMargin: 3
        width: Math.max(1, parent.width - avatarPic.width - 16)
        horizontalAlignment: isSelf ? Text.AlignRight : Text.AlignLeft
        color: Config.inkColor
        text: msg
        textFormat: root.globalChannel ? Text.RichText : Text.AutoText
        wrapMode: Text.Wrap
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(13)
        lineHeight: 1.35
      }

      W.TapHandler {
        enabled: !chatRow.invitation
        onTapped: chatLogBox.currentIndex = index
      }
    }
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
        anchors.margins: 10
        chatHistory: true
        delegate: avatarDelegate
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
      Layout.preferredHeight: 176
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
        property int soundIdx: 0

        onVisibleChanged: {
          if (soundSelector.visible) {
            root.loadSkills();
            soundSelector.contentY = soundIdx;
          } else {
            soundIdx = soundSelector.contentY;
            skills.clear();
          }
        }

        delegate: ItemDelegate {
          id: sndDel
          width: soundSelector.width
          height: 30
          contentItem: Text {
            text: {
              const isWinOrDeathAudio = name.startsWith("~") || name.startsWith("!");
              let ret = name;
              if (!isWinOrDeathAudio) {
                ret = `$${name}${specific ? '_' + general : ""}${idx ? idx.toString() : ""}`;
              }
              return Lua.tr(ret);
            }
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
              const phrase = (name.startsWith("~") || name.startsWith("!"))
                ? "$" + name : "$" + name + ":" + (idx || "") + (specific ? ":" + general : "");
              if (GlobalChat.send(phrase)) root.openPanel = "";
              return;
            }
            opTimer.start();
            const curGeneral = Lua.selfPlayer ? Lua.selfPlayer.general : "";
            let sendName = name;
            if (sendName === "fastchat_m" && curGeneral !== "") {
              const data = Ltk.getGeneralDetail(curGeneral);
              if (data.gender !== 1) sendName = "fastchat_f";
            }
            ClientInstance.notifyServer("Chat", {
              type: root.isLobby ? 1 : 2,
              msg: (sendName.startsWith("~") || sendName.startsWith("!"))
                ? ("$" + sendName)
                : ("$" + sendName + ":" + (idx ? idx.toString() : "") + (specific ? ":" + general : ""))
            });
            root.openPanel = "";
          }
        }
      }
    }

    Rectangle {
      visible: !Config.replaying
      Layout.fillWidth: true
      height: 1
      color: Config.outlineVariantColor
    }

    RowLayout {
      id: inputPanel
      visible: !Config.replaying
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
