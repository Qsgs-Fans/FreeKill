// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Fk
import Fk.Widgets as W

Rectangle {
  id: root
  required property int playerid
  required property string screenName
  property bool observer: false
  readonly property bool hasPlayer: playerid !== 0 && screenName !== ""
  width: Config.touchUi ? 184 : 148
  height: buttonFlow.implicitHeight
  radius: 10
  color: Config.surfaceColor
  border.width: root.hasPlayer ? 1 : 0
  border.color: Config.outlineVariantColor
  visible: false
  clip: true

  Column {
    id: buttonFlow
    width: parent.width
    padding: 4
    spacing: 3

    Grid {
      width: parent.width - 8
      columns: 2
      spacing: 3

      WButton {
        id: flowerButton
        width: (parent.width - 3) / 2
        height: Config.touchUi ? 58 : 48
        text: Lua.tr("Give Flower")
        title.anchors.topMargin: 20
        textFont.pixelSize: Config.uiFontSize(12)
        bg.radius: 6
        bg.color: Config.surface2Color
        title.color: Config.surfaceTextColor
        Image {
          anchors.horizontalCenter: parent.title.horizontalCenter
          y: 5
          width: 22; height: 22
          source: SkinBank.pixAnimDir + "/flower/egg3"
        }
        onClicked: {
          if (!enabled) return;
          enabled = false;
          roomScene.givePresent("Flower", root.playerid);
          roomScene.areaHandler.closeItem();
        }
      }

      WButton {
        id: eggButton
        width: (parent.width - 3) / 2
        height: Config.touchUi ? 58 : 48
        text: Lua.tr("Give Egg")
        title.anchors.topMargin: 20
        textFont.pixelSize: Config.uiFontSize(12)
        bg.radius: 6
        bg.color: Config.surface2Color
        title.color: Config.surfaceTextColor
        Image {
          anchors.horizontalCenter: parent.title.horizontalCenter
          y: 5
          width: 17; height: 21
          source: SkinBank.pixAnimDir + "/egg/egg"
        }
        onClicked: {
          if (!enabled) return;
          enabled = false;
          if (Math.random() < 0.03) {
            roomScene.givePresent("GiantEgg", root.playerid);
          } else {
            roomScene.givePresent("Egg", root.playerid);
          }
          roomScene.areaHandler.closeItem();
        }
      }

      WButton {
        id: wineButton
        width: (parent.width - 3) / 2
        height: Config.touchUi ? 58 : 48
        text: Lua.tr("Give Wine")
        title.anchors.topMargin: 20
        textFont.pixelSize: Config.uiFontSize(12)
        bg.radius: 6
        bg.color: Config.surface2Color
        title.color: Config.surfaceTextColor
        Image {
          anchors.horizontalCenter: parent.title.horizontalCenter
          y: 5
          width: 20; height: 20
          source: SkinBank.pixAnimDir + "/wine/shoe"
        }
        onClicked: {
          if (!enabled) return;
          enabled = false;
          roomScene.givePresent("Wine", root.playerid);
          roomScene.areaHandler.closeItem();
        }
      }

      WButton {
        id: shoeButton
        width: (parent.width - 3) / 2
        height: Config.touchUi ? 58 : 48
        text: Lua.tr("Give Shoe")
        title.anchors.topMargin: 20
        textFont.pixelSize: Config.uiFontSize(12)
        bg.radius: 6
        bg.color: Config.surface2Color
        title.color: Config.surfaceTextColor
        Image {
          anchors.horizontalCenter: parent.title.horizontalCenter
          y: 5
          width: 16; height: 21
          source: SkinBank.pixAnimDir + "/shoe/shoe"
        }
        onClicked: {
          if (!enabled) return;
          enabled = false;
          roomScene.givePresent("Shoe", root.playerid);
          roomScene.areaHandler.closeItem();
        }
      }
    }

    W.MButton {
      width: parent.width - 8
      size: "sm"
      visible: root.playerid !== Self?.id && root.playerid > 0
      text: !Config.blockedUsers.includes(root.screenName)
          ? Lua.tr("Block Chatter") : Lua.tr("Unblock Chatter")
      onClicked: {
        const name = root.screenName;
        const idx = Config.blockedUsers.indexOf(name);
        if (idx === -1) {
          if (name === "") return;
          Config.blockedUsers.push(name);
        } else {
          Config.blockedUsers.splice(idx, 1);
        }
        Config.blockedUsersChanged();
        roomScene.areaHandler.closeItem();
      }
    }

    W.MButton {
      objectName: root.observer ? "waitingKickObserver" : "waitingKickPlayer"
      width: parent.width - 8
      size: "sm"
      variant: "danger"
      iconName: "close"
      text: Lua.tr("Kick From Room")
      visible: {
        if (!roomScene.isOwner || roomScene.isRoomObserver || !root.hasPlayer) return false;
        if (root.playerid === Self.id || (root.observer && root.playerid <= 0)) return false;
        if (root.playerid < -1) {
          const { minComp, curComp } = Lua.getCompNum();
          return curComp > minComp;
        }
        return true;
      }
      onClicked: {
        if (!enabled || !visible || !roomScene.isOwner || roomScene.isRoomObserver) return;
        Cpp.notifyServer("KickPlayer", Math.floor(root.playerid));
        roomScene.sendDanmu(Lua.tr("Player %1 Kicked by %2").arg(root.screenName).arg(Self.screenName));
        roomScene.areaHandler.closeItem();
      }
    }
  }

  function dismiss() {
    if (visible && roomScene?.areaHandler?.tmpItem === root) roomScene.areaHandler.closeItem();
  }
  onPlayeridChanged: dismiss()
  Component.onDestruction: dismiss()

  function show() {
    flowerButton.enabled = true;
    eggButton.enabled = true;
    wineButton.enabled = Math.random() < 0.3;
    shoeButton.enabled = Math.random() < 0.3;
    visible = true;
  }

  function close() {
    visible = false;
  }
}
