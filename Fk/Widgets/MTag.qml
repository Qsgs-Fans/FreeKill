// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import Fk

Rectangle {
  id: root

  // tone: "gold" | "solid-gold" | "red" | "jade" | "sky" | "mute"
  property string tone: "gold"
  property string text: ""
  property string iconName: ""
  property bool mono: false

  implicitHeight: 22
  implicitWidth: tagRow.implicitWidth + 16
  radius: 6

  color: {
    if (tone === "solid-gold") return Config.primaryColor;
    if (tone === "red") return Config.errorContainerColor;
    if (tone === "jade") return Config.successContainerColor;
    if (tone === "sky") return Config.infoContainerColor;
    if (tone === "mute") return Qt.alpha(Config.surfaceTextColor, Config.darkMode ? 0.10 : 0.06);
    return Config.primaryContainerColor;
  }

  readonly property color fgColor: {
    if (tone === "solid-gold") return Config.primaryTextColor;
    if (tone === "red") return Config.errorContainerTextColor;
    if (tone === "jade") return Config.successContainerTextColor;
    if (tone === "sky") return Config.infoContainerTextColor;
    if (tone === "mute") return Config.surfaceVarTextColor;
    return Config.primaryContainerTextColor;
  }

  RowLayout {
    id: tagRow
    width: Math.max(0, root.width - 16)
    anchors.centerIn: parent
    spacing: 4

    UiIcon {
      visible: root.iconName !== ""
      name: root.iconName
      size: 12
      strokeWidth: 2.0
      iconColor: root.fgColor
    }

    Text {
      Layout.fillWidth: true
      Layout.minimumWidth: 0
      text: root.text
      maximumLineCount: 1
      elide: Text.ElideRight
      color: root.fgColor
      font.family: root.mono ? Config.fontMono : Config.fontBody
      font.pixelSize: 11
      font.weight: root.tone === "solid-gold" ? Font.DemiBold : Font.Medium
      verticalAlignment: Text.AlignVCenter
    }
  }
}
