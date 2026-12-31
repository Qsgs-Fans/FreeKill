// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

import Fk
import Fk.Components.WaitingRoom
import Fk.Components.Common
import Fk.Widgets as W

Item {
  id: root
  implicitWidth: 330
  implicitHeight: 54

  signal clicked()

  RowLayout {
    anchors.fill: parent
    spacing: 10

    Item {
      Layout.preferredWidth: 36
      Layout.preferredHeight: 36
      Layout.alignment: Qt.AlignVCenter

      Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        radius: 19
        color: "transparent"
        border.width: profHover.hovered ? 1.5 : 1
        border.color: profHover.hovered ? Config.primaryColor : Config.outlineVariantColor
      }

      Avatar {
        anchors.fill: parent
        general: Self.avatar

        Rectangle {
          objectName: "newTitleDot"
          visible: Config.hasNewTitles
          anchors.top: parent.top
          anchors.right: parent.right
          anchors.margins: 1
          width: 9
          height: 9
          radius: 4.5
          color: Config.errorColor
          border.color: Config.surfaceColor
          border.width: 1.5
        }
      }
    }

    ColumnLayout {
      spacing: 2
      Layout.fillWidth: true
      Layout.alignment: Qt.AlignVCenter

      RowLayout {
        Layout.fillWidth: true
        spacing: 7

        Text {
          text: Config.hideScreenName ? "Player" : Self.screenName
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(15)
          font.weight: Font.Bold
          textFormat: Text.PlainText
          color: Config.surfaceTextColor
          elide: Text.ElideRight
          Layout.maximumWidth: Math.max(48, root.width - 165)
        }

        TitleItem {
          visible: !Config.hideAllTitles && Config.myTitle !== ""
          title: Config.myTitle ? "【" + Config.myTitle + "】" : ""
          style: Config.myTitleStyle
          Layout.preferredWidth: 92
          Layout.preferredHeight: 20
        }

        Item { Layout.fillWidth: true }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 4

        readonly property var gamedata: Lua.getPlayerGameData(Self.id)
        readonly property real totalSec: gamedata[3] || 0
        readonly property int totalMin: Math.floor(totalSec / 60)
        readonly property string timeNum: totalMin < 100 ? String(totalMin) : (totalSec / 3600).toFixed(2)
        readonly property string timeUnit: totalMin < 100 ? "分钟" : "小时"
        readonly property int achPts: Config.titleForPlayer(Self.id).achievementPoints

        Text {
          text: "已游玩"
          font.family: Config.fontBody
          font.pixelSize: 11
          color: Config.surfaceVarTextColor
        }
        Text {
          text: parent.timeNum
          font.family: Config.fontMono
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.DemiBold
          color: Config.primaryColor
        }
        Text {
          text: parent.timeUnit
          font.family: Config.fontBody
          font.pixelSize: 11
          color: Config.surfaceVarTextColor
        }

        Text {
          visible: parent.achPts >= 0
          text: "·"
          font.family: Config.fontBody
          font.pixelSize: 11
          color: Config.surfaceFaintTextColor
        }
        Text {
          visible: parent.achPts >= 0
          text: "战功"
          font.family: Config.fontBody
          font.pixelSize: 11
          color: Config.surfaceVarTextColor
        }
        Text {
          visible: parent.achPts >= 0
          text: String(parent.achPts)
          font.family: Config.fontMono
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.DemiBold
          color: Config.primaryColor
        }
        Text {
          visible: parent.achPts >= 0
          text: "点"
          font.family: Config.fontBody
          font.pixelSize: 11
          color: Config.surfaceVarTextColor
        }

        Item { Layout.fillWidth: true }
      }
    }
  }

  HoverHandler { id: profHover }

  W.TapHandler {
    gesturePolicy: TapHandler.WithinBounds
    onTapped: {
      root.clicked();
      if (typeof openSettingsDialog === "function") {
        openSettingsDialog();
      } else if (typeof lobby_drawer !== "undefined" && lobby_drawer) {
        lobby_drawer.sourceComponent = Qt.createComponent("Fk.Pages.Lobby", "EditProfile");
        lobby_drawer.open();
      }
    }
  }
}
