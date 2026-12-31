// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

Rectangle {
  id: root
  anchors.fill: parent
  color: Config.surfaceColor
  radius: 16
  clip: true

  property bool inRoom: false
  property int currentTab: inRoom ? 1 : 0

  signal finish()

  readonly property var tabs: [
    { id: "profile", icon: "user", title: Lua.tr("Userinfo Settings"), roomAllowed: false },
    { id: "bg", icon: "image", title: Lua.tr("BG Settings"), roomAllowed: true },
    { id: "audio", icon: "volume", title: Lua.tr("Audio Settings"), roomAllowed: true },
    { id: "control", icon: "gamepad", title: Lua.tr("Control Settings"), roomAllowed: true },
    { id: "ui", icon: "palette", title: Lua.tr("UI settings"), roomAllowed: false }
  ]

  ColumnLayout {
    anchors.fill: parent
    spacing: 0

    // 52px Modal Header
    RowLayout {
      Layout.fillWidth: true
      Layout.preferredHeight: 52
      Layout.leftMargin: 20
      Layout.rightMargin: 14
      spacing: 10

      Text {
        text: "设置"
        color: Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(18)
        font.weight: Font.Bold
      }

      Item { Layout.fillWidth: true }

      W.MIconButton {
        small: true
        iconName: "close"
        onClicked: {
          Config.saveConf();
          root.finish();
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      height: 1
      color: Config.outlineVariantColor
    }

    // Body: 164px Left Rail + Right Content Pane
    RowLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      spacing: 0

      Item {
        Layout.preferredWidth: 164
        Layout.fillHeight: true

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: 10
          spacing: 3

          Repeater {
            model: root.tabs
            delegate: Rectangle {
              id: tabItem
              required property int index
              required property var modelData
              visible: !root.inRoom || modelData.roomAllowed
              Layout.fillWidth: true
              Layout.preferredHeight: Config.touchUi ? Config.touchHeight : 38
              radius: 19
              readonly property bool active: root.currentTab === index
              color: active ? Config.primaryContainerColor
                   : (tabHover.hovered ? Qt.alpha(Config.surfaceTextColor, 0.05) : "transparent")

              HoverHandler { id: tabHover }
              W.TapHandler { onTapped: root.currentTab = tabItem.index }

              RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 8

                W.UiIcon {
                  name: tabItem.modelData.icon
                  size: 15
                  iconColor: tabItem.active ? Config.primaryColor : Config.surfaceVarTextColor
                }

                Text {
                  Layout.fillWidth: true
                  text: tabItem.modelData.title
                  color: tabItem.active ? Config.primaryContainerTextColor : Config.surfaceVarTextColor
                  font.family: Config.fontBody
                  font.pixelSize: Config.uiFontSize(13)
                  font.weight: tabItem.active ? Font.DemiBold : Font.Medium
                  elide: Text.ElideRight
                }

                Rectangle {
                  visible: tabItem.modelData.id === "profile" && Config.hasNewTitles
                  width: 7
                  height: 7
                  radius: 3.5
                  color: Config.errorColor
                }
              }
            }
          }

          Item { Layout.fillHeight: true }
        }

        Rectangle {
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.bottom: parent.bottom
          width: 1
          color: Config.outlineVariantColor
        }
      }

      SwipeView {
        id: paneSwipe
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        interactive: false
        orientation: Qt.Vertical
        currentIndex: root.currentTab

        UserInfo {}
        BGSetting {}
        AudioSetting {}
        ControlSetting {}
        UISetting {}
      }
    }
  }
}
