// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Fk
import Fk.Widgets as W

W.PreferencePage {
  groupWidth: width - 48

  Text {
    text: "音频"
    color: Config.surfaceTextColor
    font.family: Config.fontBody
    font.pixelSize: Config.uiFontSize(16)
    font.weight: Font.Bold
  }

  W.PreferenceGroup {
    title: "音量调节"

    W.SliderRow {
      title: Lua.tr("BGM Volume")
      subTitle: "对局与等待房间的背景音乐音量"
      from: 0
      to: 100
      value: Config.bgmVolume
      onValueChanged: Config.bgmVolume = value
    }

    W.SliderRow {
      title: Lua.tr("Effect Volume")
      subTitle: "出牌、武将台词与结算音效音量"
      from: 0
      to: 100
      value: Backend.volume
      onValueChanged: Backend.volume = value
    }
  }

  W.PreferenceGroup {
    title: "音频与消息屏蔽"

    W.SwitchRow {
      title: Lua.tr("Disable message audio")
      subTitle: Lua.tr("help: Disable message audio")
      checked: Config.disableMsgAudio
      onCheckedChanged: Config.disableMsgAudio = checked
    }

    W.SwitchRow {
      title: Lua.tr("Disable game over audio")
      subTitle: Lua.tr("help: Disable game over audio")
      checked: Config.disableGameOverAudio
      onCheckedChanged: Config.disableGameOverAudio = checked
    }

    W.SwitchRow {
      title: Lua.tr("Hide observer chatter")
      subTitle: Lua.tr("help: Hide observer chatter")
      checked: Config.hideObserverChatter
      onCheckedChanged: Config.hideObserverChatter = checked
    }

    W.SwitchRow {
      title: Lua.tr("Hide presents")
      subTitle: Lua.tr("help: Hide presents")
      checked: Config.hidePresents
      onCheckedChanged: Config.hidePresents = checked
    }
  }
}
