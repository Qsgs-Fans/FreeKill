// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

import Fk
import Fk.Components.GameCommon
import Fk.Components.Common
import Fk.Components.WaitingRoom
import Fk.Widgets as W

BasicItem {
  id: root

  signal emptySeatClicked()

  width: 170
  height: 115 + titleRowHeight

  // Every seat has the same compact title band, independent of style or ownership.
  readonly property real titleRowHeight: Config.hideAllTitles ? 0 : TitleBank.badgeHeight + 6

  property string screenName: ""
  property string avatar: "caocao"
  property string title: ""
  readonly property var accountTitle: Config.titleForPlayer(playerid)
  property bool ready: false
  property real winGame: 0
  property real runGame: 0
  property real totalGame: 0
  property real gameTime: 0

  property real winRate: totalGame > 0 ? (winGame / totalGame * 100).toFixed(1) : 0
  property real escapeRate: totalGame > 0 ? (runGame / totalGame * 100).toFixed(1) : 0

  property bool isOwner: false
  property int playerid: 0

  readonly property bool hasPlayer: screenName !== "" && playerid !== 0

  Rectangle {
    id: backRotateRect
    anchors.fill: parent
    color: Config.primaryContainerColor
    radius: 10
    rotation: root.hasPlayer ? 5 : 0
    Behavior on rotation {
      NumberAnimation{ easing.type: Easing.OutCubic; duration: 300 }
    }
  }

  Rectangle {
    id: bg
    anchors.fill: parent
    color: Config.surfaceColor
    border.width: root.hasPlayer ? 1 : 0
    border.color: Config.primaryColor
    radius: 10
    clip: true

    Rectangle {
      width: root.hasPlayer ? parent.width - 2 : 0
      height: 17
      x: 1; y: 5 + root.titleRowHeight
      color: Config.surface2Color
      Behavior on width {
        NumberAnimation{ easing.type: Easing.OutCubic; duration: 300 }
      }
    }

    Rectangle {
      anchors.fill: parent
      color: Config.primaryColor
      opacity: root.hasPlayer ? 0 : 0.15
      radius: 10
      Behavior on opacity {
        NumberAnimation{ easing.type: Easing.OutCubic; duration: 200 }
      }
    }
  }

  Rectangle {
    anchors.fill: avatarImg
    anchors.margins: avatarImg.visible ? -2 : 0
    color: avatarImg.visible ? Config.outlineVariantColor : Config.primaryContainerColor
    radius: 6
    // visible: avatarImg.visible
  }

  Rectangle {
    height: 15
    width: parent.width
    color: Config.primaryContainerColor
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 15
    visible: !root.hasPlayer
  }

  Rectangle {
    id: avatarImg
    objectName: "waitingPlayerAvatar"
    height: 58
    width: 58
    radius: 5
    color: "white"
    visible: root.hasPlayer
    anchors {
      left: parent.left
      top: parent.top
      margins: 10
      topMargin: 6 + root.titleRowHeight
    }

    Image {
      id: img
      anchors.fill: parent
      source: SkinBank.getGeneralExtraPic(root.avatar, "avatar/")
      ?? SkinBank.getGeneralPicture(root.avatar)
      sourceClipRect: !!SkinBank.getGeneralExtraPic(root.avatar, "avatar/") ? undefined : Qt.rect(61, 20, 128, 128)
      clip: true
      visible: false
    }
    OpacityMask {
      anchors.fill: img
      source: img
      maskSource: parent
    }

    Rectangle {
      width: 28
      height: 14
      radius: 1
      x: 1; y: 1
      color: Config.primaryColor
      border.width: 1
      border.color: Config.accentLineColor
      visible: Self?.id === root.playerid
      Text {
        text: Lua.tr("Self")
        color: Config.primaryTextColor
        font.bold: true
        font.pixelSize: 12
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        anchors.fill: parent
      }
    }
    

    Rectangle {
      height: 16
      anchors.verticalCenter: parent.verticalCenter
      width: (Config.blockedUsers ?? []).includes(root.screenName) ? parent.width + 2 : 0
      x: -1
      visible: width !== 0
      color: '#922b2b'
      clip: true
      Text {
        text:  Lua.tr("Blocked")
        font.bold: true
        font.pixelSize: 12
        font.letterSpacing: 3
        color: '#e8eee5'
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        anchors.fill: parent
      }
      Behavior on width {
        NumberAnimation{ easing.type: Easing.OutCubic; duration: 100 }
      }
    }
  }

  Column {
    id: statusColumn
    anchors {
      top: avatarImg.top
      left: avatarImg.right
      right: parent.right
      leftMargin: 10
      rightMargin: 10
    }
    height: implicitHeight
    spacing: 4

    Text {
      id: screenNameText
      width: parent.width
      text: root.screenName
      elide: Text.ElideRight
      color: Config.surfaceTextColor
      font.pixelSize: 14
      font.family: Config.fontBody
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignTop
    }

    Rectangle {
      width: root.ready ? 30 : 40
      height: 16
      anchors.horizontalCenter: parent.horizontalCenter
      radius: 3
      color: root.ready ? Config.successContainerColor : Config.surface2Color
      visible: root.hasPlayer && !root.isOwner
      Text {
        text: root.ready ? Lua.tr("Ready") : Lua.tr("Unready")
        font.bold: true
        anchors.fill: parent
        color: root.ready ? Config.successContainerTextColor : Config.surfaceTextColor
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: 12
      }
      Behavior on width {
        NumberAnimation{ easing.type: Easing.OutCubic; duration: 300 }
      }
    }

    Rectangle {
      width: 30
      height: 16
      anchors.horizontalCenter: parent.horizontalCenter
      radius: 3
      color: '#920707'
      visible: root.isOwner
      Text {
        text: Lua.tr("Room Owner")
        font.bold: true
        anchors.fill: parent
        color: "white"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: 12
      }
    }

    Rectangle {
      objectName: "waitingAchievementBadge"
      readonly property int points: typeof root.accountTitle.achievementPoints === "number"
        ? root.accountTitle.achievementPoints : -1
      visible: root.hasPlayer && points >= 0
      width: Math.min(parent.width, achPtsTxt.implicitWidth + 10)
      height: 15
      anchors.horizontalCenter: parent.horizontalCenter
      radius: 3
      color: Config.primaryContainerColor
      border.color: Config.primaryColor
      border.width: 1
      Text {
        id: achPtsTxt
        anchors.centerIn: parent
        text: "战功 " + parent.points
        font.pixelSize: 12
        font.bold: true
        color: Config.primaryColor
      }
    }
  }

  Rectangle {
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 1
    width: parent.width - 10
    height: 40
    clip: true
    color: "transparent"
    visible: root.hasPlayer
    Column {
      width: parent.width

      WChatBubble {
        id: chatBubble
        width: parent.width
        z: 9
      }

      Grid {
        width: 75 * 2 + 4
        anchors.horizontalCenter: parent.horizontalCenter
        columns: 2
        columnSpacing: 4
        rowSpacing: -2

        RowLayout {
          width: 73
          Text {
            text: "胜:"
            font.pixelSize: 12
            font.bold: true
            color: Config.surfaceVarTextColor
          }
          Text {
            text: root.winRate.toString() + "%"
            font.pixelSize: 12
            font.bold: true
            color: Config.surfaceTextColor
          }
        }

        RowLayout {
          width: 77
          Text {
            text: "局:"
            font.pixelSize: 12
            font.bold: true
            color: Config.surfaceVarTextColor
          }
          Text {
            text: root.totalGame.toString()
            font.pixelSize: 12
            font.bold: true
            color: Config.surfaceTextColor
          }
        }

        RowLayout {
          width: 73
          Text {
            text: "逃:"
            font.pixelSize: 12
            font.bold: true
            color: Config.surfaceVarTextColor
          }
          Text {
            text: root.escapeRate.toString() + "%"
            font.pixelSize: 12
            font.bold: true
            color: root.escapeRate > 30 ? Config.errorColor : Config.surfaceTextColor
          }
        }


        RowLayout {
          width: 77
          Text {
            text: "时:"
            font.pixelSize: 12
            font.bold: true
            color: Config.surfaceVarTextColor
          }
          Text {
            text: {
              const gameTime = root.gameTime;
              // if (gameTime > 10000) return "1万+ h"
              // if (gameTime > 1000) return gameTime.toFixed(0).toString() + "h"
              // return (root.gameTime / 3600).toFixed(1).toString() + "h"
              const h = (gameTime / 3600).toFixed(2);
              const m = Math.floor(gameTime / 60);
              if (m < 100) {
                return ("%1 min").arg(m);
              } else {
                return ("%1 h").arg(h);
              }
            }
            font.pixelSize: 12
            font.bold: true
            color: Config.surfaceTextColor
          }
        }

      }
    }
  }

  TitleItem {
    id: playerTitle
    objectName: "waitingPlayerTitle"
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.top
    anchors.topMargin: 4
    visible: !Config.hideAllTitles && root.hasPlayer && (root.accountTitle.title !== "" || root.title !== "")
    // Keep the artwork's proportions inside the shared title row above player information.
    width: Math.min(Math.max(0, root.width - 20), TitleBank.badgeWidth)
    height: visible ? TitleBank.heightForWidth(width) : 0
    title: root.accountTitle.title ? "【" + root.accountTitle.title + "】" : root.title
    style: root.accountTitle.style || "orange"
  }

  PlayerActions {
    id: panel
    x: 68
    y: 16
    playerid: root.playerid
    screenName: root.screenName
  }

  onClicked: {
    if (root.hasPlayer) {
      roomScene.areaHandler.show(panel);
    } else {
      root.emptySeatClicked();
    }
  }

  onRightClicked: {
    roomScene.areaHandler.closeItem();
    if (root.hasPlayer) {
      roomScene.areaHandler.show(panel);
    }
  }

  function chat(msg) {
    chatBubble.text = msg;
    chatBubble.show();
  }
}
