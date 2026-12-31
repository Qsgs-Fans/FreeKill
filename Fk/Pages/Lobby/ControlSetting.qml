// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

W.PreferencePage {
  id: root
  groupWidth: width - 48

  readonly property int gridCols: width >= 540 ? 2 : 1

  Text {
    text: "游戏控制"
    color: Config.surfaceTextColor
    font.family: Config.fontBody
    font.pixelSize: Config.uiFontSize(16)
    font.weight: Font.Bold
  }

  GridLayout {
    Layout.fillWidth: true
    columns: root.gridCols
    columnSpacing: 10
    rowSpacing: 8

    W.SwitchRow {
      Layout.fillWidth: true
      title: Lua.tr("Hide unselectable cards")
      subTitle: Lua.tr("help: Hide unselectable cards")
      checked: Config.hideUseless
      onCheckedChanged: Config.hideUseless = checked
    }

    W.SwitchRow {
      Layout.fillWidth: true
      title: Lua.tr("Rotate table card")
      subTitle: Lua.tr("help: Rotate table card")
      checked: Config.rotateTableCard
      onCheckedChanged: Config.rotateTableCard = checked
    }

    W.SwitchRow {
      Layout.fillWidth: true
      title: Lua.tr("Auto select the only target")
      subTitle: Lua.tr("help: Auto select the only target")
      checked: Config.autoTarget
      onCheckedChanged: Config.autoTarget = checked
    }

    W.SwitchRow {
      Layout.fillWidth: true
      title: Lua.tr("Do not use nullification to own one-target trick")
      subTitle: Lua.tr("help: Do not use nullification to own one-target trick")
      checked: Config.noSelfNullification
      onCheckedChanged: Config.noSelfNullification = checked
    }

    W.SwitchRow {
      Layout.fillWidth: true
      title: Lua.tr("Enable Super Drag")
      subTitle: Lua.tr("help: Enable Super Drag")
      checked: Config.enableSuperDrag
      onCheckedChanged: Config.enableSuperDrag = checked
    }

    W.SwitchRow {
      Layout.fillWidth: true
      title: Lua.tr("Hide Screen Name")
      subTitle: Lua.tr("help: Hide Screen Name")
      checked: Config.hideScreenName
      onCheckedChanged: Config.hideScreenName = checked
    }

    W.SwitchRow {
      Layout.fillWidth: true
      title: Lua.tr("Ban Change Skins")
      subTitle: Lua.tr("help: Ban Change Skins")
      checked: Config.banChangeSkin
      onCheckedChanged: Config.banChangeSkin = checked
    }

    W.SwitchRow {
      Layout.fillWidth: true
      title: Lua.tr("关闭名将杀皮肤特效")
      subTitle: Lua.tr("保留人物和背景，减少显存占用")
      checked: Config.reduceMjsEffects
      onCheckedChanged: Config.reduceMjsEffects = checked
    }

    W.ActionRow {
      id: invitationSetting
      objectName: "blockRoomInvitationsSetting"
      Layout.fillWidth: true
      title: Lua.tr("Block all room invitations")
      subTitle: RoomInvites.networkEnabled
        ? Lua.tr("help: Block all room invitations")
        : Lua.tr("Room invitations are unavailable on this server")
      enabled: RoomInvites.networkEnabled && !RoomInvites.settingPending
      onClicked: RoomInvites.setBlocked(!RoomInvites.blocked)
      suffixComponent: W.MSwitch {
        checked: RoomInvites.blocked
        enabled: invitationSetting.enabled
        onToggled: {
          RoomInvites.setBlocked(checked);
          checked = Qt.binding(() => RoomInvites.blocked);
        }
      }
    }

    W.ActionRow {
      objectName: "hideAllTitlesSetting"
      Layout.fillWidth: true
      title: Lua.tr("Hide all player titles")
      subTitle: Lua.tr("help: Hide all player titles")
      onClicked: Config.hideAllTitles = !Config.hideAllTitles
      suffixComponent: W.MSwitch {
        checked: Config.hideAllTitles
        onToggled: {
          Config.hideAllTitles = checked;
          checked = Qt.binding(() => Config.hideAllTitles);
        }
      }
    }
  }
}
