// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

import Fk
import Fk.Components.Common
import Fk.Widgets as W

Item {
  id: root
  implicitWidth: 320
  implicitHeight: 54
  RowLayout {
    anchors.fill: parent
    spacing: 10
    Avatar {
      Layout.preferredWidth: 36
      Layout.preferredHeight: 36
      general: Self.avatar
    }

    ColumnLayout {
      spacing: 1
      Layout.fillWidth: true
      RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Text {
          text: Self.screenName
          visible: !Config.hideScreenName
          font.pixelSize: Config.uiFontSize(15)
          font.bold: true
          textFormat: Text.PlainText
          color: Config.inkColor
          elide: Text.ElideRight
          Layout.maximumWidth: Math.max(40, root.width - 155)
        }
        Item { Layout.fillWidth: true }
      }
      Text {
        text: {
          const gamedata = Lua.getPlayerGameData(Self.id);
          const totalTime = gamedata[3];
          const h = (totalTime / 3600).toFixed(2);
          const m = Math.floor(totalTime / 60);
          if (m < 100) {
            return Lua.tr("TotalGameTime: %1 min").arg(m);
          } else {
            return Lua.tr("TotalGameTime: %1 h").arg(h);
          }
        }
        Layout.fillWidth: true
        elide: Text.ElideRight
        font.pixelSize: Config.uiFontSize(12)
        color: Config.mutedColor
      }
    }
  }

  W.TapHandler {
    gesturePolicy: TapHandler.WithinBounds

    onTapped: {
      // TODO 解耦
      lobby_drawer.sourceComponent = Qt.createComponent("Fk.Pages.Lobby", "EditProfile");
      lobby_drawer.open();
    }
  }
}
