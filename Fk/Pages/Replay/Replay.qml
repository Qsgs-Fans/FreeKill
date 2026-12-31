// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

W.PageBase {
  id: root

  property int currentTab: 0

  readonly property var navItems: [
    { key: "Game Data Overview", icon: "trophy" },
    { key: "Statistics Overview", icon: "sliders" },
    { key: "Favorite Replay", icon: "star" }
  ]

  W.SceneCanvas {
    anchors.fill: parent
  }

  RowLayout {
    anchors.fill: parent
    spacing: 0

    // Left 168px Navigation Rail
    Rectangle {
      Layout.preferredWidth: 168
      Layout.fillHeight: true
      color: Config.surface2Color

      Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: Config.outlineVariantColor
      }

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 3

        Repeater {
          model: root.navItems
          delegate: Rectangle {
            id: railItem
            required property int index
            required property var modelData
            Layout.fillWidth: true
            Layout.preferredHeight: 76
            radius: 20
            readonly property bool active: root.currentTab === index
            color: active ? Config.primaryContainerColor
                 : (railHover.hovered ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent")

            HoverHandler { id: railHover }
            W.TapHandler { onTapped: root.currentTab = railItem.index }

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 10
              anchors.rightMargin: 10
              spacing: 6

              W.UiIcon {
                name: railItem.modelData.icon
                size: 24
                iconColor: railItem.active ? Config.primaryColor : Config.surfaceVarTextColor
              }

              Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: Lua.tr(railItem.modelData.key)
                color: railItem.active ? Config.primaryContainerTextColor : Config.surfaceVarTextColor
                font.family: Config.fontBody
                font.pixelSize: 28
                minimumPixelSize: 14
                fontSizeMode: Text.HorizontalFit
                font.weight: railItem.active ? Font.DemiBold : Font.Medium
                elide: Text.ElideRight
              }
            }
          }
        }

        Item { Layout.fillHeight: true }
      }
    }

    // Right Main Content Area
    ColumnLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.leftMargin: 18
      Layout.rightMargin: 18
      Layout.topMargin: 14
      Layout.bottomMargin: 14
      spacing: 12

      // Top Header (.repHead)
      RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Text {
          text: Lua.tr("Replay")
          color: Config.surfaceTextColor
          font.family: Config.fontBody
          font.pixelSize: 23
          font.weight: Font.Bold
          font.letterSpacing: 2
        }

        Text {
          text: (Config.hideScreenName ? "Player" : Self.screenName)
              + " · 共 " + gameDataPage.totalMatches + " 局"
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: 12
        }

        Item { Layout.fillWidth: true }

        W.MButton {
          size: "sm"
          variant: "ghost"
          iconName: "exit"
          text: Lua.tr("Quit")
          onClicked: App.quitPage()
        }
      }

      SwipeView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        interactive: false
        clip: true
        orientation: Qt.Vertical
        currentIndex: root.currentTab

        GameDataOverview { id: gameDataPage }
        StatisticsOverview {}
        ReplayRecordingFile {}
      }
    }
  }
}
