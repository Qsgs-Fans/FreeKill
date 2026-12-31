// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

Item {
  id: root

  property string gameMode

  ListView {
    id: morePagesListView
    anchors.fill: parent
    anchors.leftMargin: 22
    anchors.rightMargin: 16
    topMargin: 16
    bottomMargin: 16
    clip: true
    spacing: 16
    ScrollBar.vertical: W.CommonScrollBar {}

    header: RowLayout {
      width: morePagesListView.width - 8
      spacing: 10
      Layout.bottomMargin: 8

      Text {
        text: "游戏模式"
        color: Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(18)
        font.weight: Font.Bold
      }
      Text {
        text: "选择本房间要进行的玩法"
        color: Config.surfaceFaintTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(12)
        Layout.alignment: Qt.AlignBottom
        Layout.bottomMargin: 2
      }
      Item { Layout.fillWidth: true }
    }

    model: ListModel { id: morePagesModel }

    delegate: ColumnLayout {
      id: pkgGroup
      width: morePagesListView.width - 8
      spacing: 8

      W.SectionEyebrow {
        Layout.fillWidth: true
        text: Lua.tr(pkname)
      }

      GridLayout {
        Layout.fillWidth: true
        columns: Math.max(2, Math.min(4, Math.floor(pkgGroup.width / 200)))
        columnSpacing: 8
        rowSpacing: 8

        Repeater {
          model: modes
          delegate: Rectangle {
            id: optCard
            readonly property bool selected: root.gameMode === name
            Layout.fillWidth: true
            Layout.preferredHeight: 38
            radius: 9
            color: selected ? Config.primaryContainerColor
                 : (optHover.hovered ? Config.surface2Color : Config.surfaceColor)
            border.width: selected ? 1.5 : 1
            border.color: selected ? Config.primaryColor : Config.outlineVariantColor

            HoverHandler { id: optHover }

            W.TapHandler {
              onTapped: {
                root.gameMode = name;
                Config.preferedMode = name;
              }
            }

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 10
              anchors.rightMargin: 10
              spacing: 8

              Rectangle {
                width: 15
                height: 15
                radius: 7.5
                color: "transparent"
                border.width: 1.5
                border.color: optCard.selected ? Config.primaryColor : Config.outlineColor

                Rectangle {
                  visible: optCard.selected
                  anchors.centerIn: parent
                  width: 7
                  height: 7
                  radius: 3.5
                  color: Config.primaryColor
                }
              }

              Text {
                Layout.fillWidth: true
                text: Lua.tr(name)
                color: optCard.selected ? Config.primaryContainerTextColor : Config.surfaceTextColor
                font.family: Config.fontBody
                font.pixelSize: Config.uiFontSize(13)
                font.weight: optCard.selected ? Font.DemiBold : Font.Medium
                elide: Text.ElideRight
              }

              Text {
                visible: minPlayer > 0 && maxPlayer > 0
                text: minPlayer === maxPlayer ? (minPlayer + "人") : (minPlayer + "-" + maxPlayer + "人")
                color: optCard.selected ? Config.primaryColor : Config.surfaceFaintTextColor
                font.family: Config.fontMono
                font.pixelSize: 11
              }
            }
          }
        }
      }
    }
  }

  Component.onCompleted: {
    gameMode = Config.preferedMode;

    const modeData = Lua.fn(`function()
      local pkgs = table.map(table.filter(Fk.package_names, function(name)
        return #Fk.packages[name].game_modes > 0
      end), function(name)
        return {
          name = name,
          modes = table.map(Fk.packages[name].game_modes, function(v)
            return {
              name = v.name,
              minPlayer = v.minPlayer,
              maxPlayer = v.maxPlayer,
            }
          end),
        }
      end)
      return pkgs
    end`)();

    for (const v of modeData) {
      morePagesModel.append({
        pkname: v.name,
        modes: v.modes,
      });
    }
  }
}
