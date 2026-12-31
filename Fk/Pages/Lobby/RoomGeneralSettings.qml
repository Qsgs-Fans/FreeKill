// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import Fk
import Fk.Widgets as W
import LunarLtk

Item {
  id: root

  width: 600
  height: 800

  required property var config
  property bool isChangeRoom: false

  readonly property alias roomName: roomName.text
  readonly property alias playerNum: playerNum.value
  readonly property alias roomPassword: roomPassword.text

  signal settingsUpdated()

  W.PreferencePage {
    id: prefPage
    anchors.fill: parent
    groupWidth: width - 44

    RowLayout {
      Layout.fillWidth: true
      Layout.topMargin: 6
      spacing: 10
      Text {
        text: Lua.tr("Basic settings")
        color: Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(18)
        font.weight: Font.Bold
      }
      Text {
        text: "房间名称与基础属性"
        color: Config.surfaceFaintTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(12)
        Layout.alignment: Qt.AlignBottom
        Layout.bottomMargin: 2
      }
      Item { Layout.fillWidth: true }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 10

      ColumnLayout {
        Layout.fillWidth: true
        spacing: 4
        Text {
          text: Lua.tr("Room Name")
          color: Config.surfaceVarTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.Medium
        }
        W.MTextField {
          id: roomName
          Layout.fillWidth: true
          maximumLength: 64
          placeholderText: Lua.tr("Room Name")
          text: root.isChangeRoom
              ? Config.headerName.replace(/\[\d+\]$/, "")
              : Lua.tr("$RoomName").arg(Config.hideScreenName ? Lua.tr("Player") : Self.screenName)
        }
      }

      ColumnLayout {
        Layout.fillWidth: true
        spacing: 4
        Text {
          text: Lua.tr("Room Password")
          color: Config.surfaceVarTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.Medium
        }
        W.MTextField {
          id: roomPassword
          Layout.fillWidth: true
          maximumLength: 32
          clearable: true
          placeholderText: "留空则房间公开，可被大厅的玩家搜索到"
        }
      }
    }

    W.PreferenceGroup {
      title: Lua.tr("Properties")

      W.SpinRow {
        id: playerNum
        title: Lua.tr("Player num")
        subTitle: "包括自己在内的座位数量"
        from: 1
        to: 10
        editable: true
        value: Config.preferedPlayerNum

        onValueChanged: {
          Config.preferedPlayerNum = value;
          root.config.playerNum = value;
          root.settingsUpdated();
        }
      }

      W.SpinRow {
        title: Lua.tr("Operation timeout")
        subTitle: "超时后由系统自动代为操作"
        from: 10
        to: 60
        editable: true
        value: Config.preferredTimeout

        onValueChanged: {
          Config.preferredTimeout = value;
          root.config.timeout = value;
          root.settingsUpdated();
        }
      }
    }

    Component.onCompleted: {
      playerNum.value = Config.preferedPlayerNum;

      for (let k in Config.curScheme.banPkg) {
        if (Config.curScheme.banPkg[k].length === 0)
          Ltk.updatePackageEnable(k, false);
      }
      Config.curScheme.banCardPkg.forEach(p => Ltk.updatePackageEnable(p, false));
      Config.curSchemeChanged();
    }
  }

  function refreshGameMode(gameMode) {
    const data = Lua.fn(`function(mode)
      local m = Fk.game_modes[mode]
      return {
        minPlayer = m.minPlayer,
        maxPlayer = m.maxPlayer,
        playerNums = m.playerNums,
      }
    end`)(gameMode);
    if (data.playerNums !== undefined) {
      playerNum.items = data.playerNums;
    } else {
      playerNum.from = data.minPlayer;
      playerNum.to = data.maxPlayer;
      playerNum.items = [];
    }
  }
}
