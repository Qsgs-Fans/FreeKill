// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

W.PreferencePage {
  groupWidth: width - 48

  Text {
    text: "游戏 UI 设置"
    color: Config.surfaceTextColor
    font.family: Config.fontBody
    font.pixelSize: Config.uiFontSize(16)
    font.weight: Font.Bold
  }

  W.PreferenceGroup {
    id: boardGameUI
    property list<string> visibleBoardgames: []
    visible: visibleBoardgames.length > 0
    title: Lua.tr("Game UI settings")

    Repeater {
      id: currentRepeater
      model: getBoardGames()

      W.ComboRow {
        id: selfCombo
        title: Lua.tr(modelData)
        subTitle: "对局内界面包，按玩法分别设置"
        textRole: "translation"
        property list<string> uipaks: currentRepeater.getUIPackagesByBoardGame(modelData)
        visible: uipaks.length > 1
        model: ListModel {
          id: boardgameListModel
          Component.onCompleted: {
            for (let i = 0; i < selfCombo.uipaks.length; i++) {
              boardgameListModel.append({
                name: selfCombo.uipaks[i],
                translation: Lua.tr(selfCombo.uipaks[i])
              });
            }
            if (selfCombo.uipaks.length > 1) {
              boardGameUI.visibleBoardgames.push(modelData);
            }
          }
        }

        onCurrentValueChanged: {
          if (currentValue !== undefined) {
            Config.enabledUIPackages[modelData] = currentValue.name;
          }
        }

        Component.onCompleted: {
          const config_ui = Config.enabledUIPackages[modelData] || "default";
          if (config_ui !== "default") {
            selfCombo.setCurrentIndex(uipaks.indexOf(config_ui));
          } else {
            selfCombo.setCurrentIndex(0);
          }
        }
      }

      function getBoardGames() {
        return Lua.evaluate(`(function()
          local names = {}
          for k, v in pairs(Fk.boardgames) do
            table.insertIfNeed(names, k)
          end
          return names
        end) ()`);
      }

      function getUIPackagesByBoardGame(boardgame) {
        let list = Lua.evaluate(`(function()
          local list = Fk:listUIPackages() or {}
          return json.encode(list["${boardgame}"] or {})
        end)()`);
        let _list = JSON.parse(list);
        _list.splice(0, 0, "default");
        return _list;
      }
    }
  }

  Rectangle {
    visible: boardGameUI.visibleBoardgames.length === 0
    Layout.fillWidth: true
    implicitHeight: 52
    radius: 10
    color: Config.surfaceColor
    border.width: 1
    border.color: Config.outlineVariantColor

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 14
      anchors.rightMargin: 14
      spacing: 8

      Text {
        text: Lua.tr("No available UI package")
        color: Config.surfaceVarTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(13)
        font.weight: Font.Medium
      }
      Item { Layout.fillWidth: true }
      W.MTag {
        tone: "mute"
        text: "默认界面"
      }
    }
  }

  Rectangle {
    Layout.fillWidth: true
    implicitHeight: infoRow.implicitHeight + 26
    radius: 10
    color: Config.surface2Color
    border.width: 1
    border.color: Config.outlineVariantColor

    RowLayout {
      id: infoRow
      anchors.fill: parent
      anchors.margins: 13
      spacing: 12

      W.UiIcon {
        name: "info"
        size: 16
        iconColor: Config.primaryColor
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: 2
      }

      Text {
        Layout.fillWidth: true
        textFormat: Text.RichText
        wrapMode: Text.WordWrap
        lineHeight: 1.55
        color: Config.surfaceVarTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(12)
        text: "<b>关于界面包</b><br>对局内牌桌界面可由独立界面包替换（例如经典 OL / 手杀风格界面包），外围启动、大厅、房间、图鉴与设置统一采用当前五色浅深主题。<br>切换对局界面包后，将在下一次进入对局时生效。"
      }
    }
  }
}
