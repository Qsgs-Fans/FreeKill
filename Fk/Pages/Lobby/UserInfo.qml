// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk

ColumnLayout {
  spacing: 6

  RowLayout {
    anchors.rightMargin: 8
    spacing: 16
    Label {
      text: Lua.tr("Username")
    }
    Label {
      text: Self.screenName
      visible: !Config.hideScreenName
      font.pixelSize: Config.uiFontSize(18)
    }
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: 16
    Label { Layout.preferredWidth: 100; text: "主题色"; color: Config.inkColor }
    Row {
      spacing: 4
      Repeater {
        model: Config.themeColors
        delegate: ToolButton {
          id: swatch
          required property int index
          required property var modelData
          width: 44; height: 44
          checked: index === Config.themeIndex
          Accessible.name: modelData[0]
          Accessible.role: Accessible.RadioButton
          ToolTip.visible: hovered || down
          ToolTip.text: modelData[0]
          onClicked: Config.setAppearance(index, Config.darkMode)
          background: Rectangle {
            anchors.centerIn: parent
            width: 38; height: 38; radius: 19
            color: "transparent"
            border.width: swatch.checked || swatch.visualFocus ? 2 : 0
            border.color: swatch.visualFocus ? Config.inkColor : Config.accentColor
            Rectangle {
              anchors.centerIn: parent
              width: 28; height: 28; radius: 14
              color: swatch.modelData[Config.darkMode ? 2 : 1]
              Text {
                anchors.centerIn: parent
                text: swatch.checked ? "✓" : ""
                color: Config.darkMode ? "#171719" : "white"
                font.pixelSize: Config.uiFontSize(18)
              }
            }
          }
        }
      }
    }
    Label { text: Config.themeRow[0]; color: Config.accentColor; Layout.fillWidth: true }
    Switch {
      text: "深色模式"
      checked: Config.darkMode
      onToggled: Config.setAppearance(Config.themeIndex, checked)
    }
  }

  RowLayout {
    Layout.fillWidth: true
    Layout.minimumHeight: 50
    spacing: 16
    Text {
      Layout.preferredWidth: 100
      text: "字体大小"
      color: Config.inkColor
      font.pixelSize: Config.uiFontSize(13)
    }
    Row {
      spacing: 6
      Repeater {
        model: ["小", "中", "大"]
        delegate: AbstractButton {
          id: sizeOption
          required property int index
          required property string modelData
          width: 64
          height: 34
          checked: Config.fontSizeIndex === index
          Accessible.role: Accessible.RadioButton
          text: modelData
          onClicked: Config.setFontSize(index)
          contentItem: Text {
            text: sizeOption.text
            font.pixelSize: Config.uiFontSize(14)
            font.bold: sizeOption.checked
            color: sizeOption.checked ? Config.accentColor : Config.inkColor
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
          }
          background: Rectangle {
            radius: 8
            color: sizeOption.checked || sizeOption.down ? Config.selectedColor : Config.surfaceColor
            border.color: sizeOption.checked || sizeOption.visualFocus ? Config.accentColor : Config.lineColor
          }
        }
      }
    }
    Item { Layout.fillWidth: true }
  }

  Timer {
    id: opTimer
    interval: 1000
  }

  RowLayout {
    anchors.rightMargin: 8
    spacing: 16
    Label {
      text: Lua.tr("Avatar")
    }
    TextField {
      id: avatarName
      maximumLength: 64
      font.pixelSize: Config.uiFontSize(18)
      text: Self.avatar
      Layout.fillWidth: true
    }
    Button {
      text: Lua.tr("Update Avatar")
      enabled: avatarName.text !== "" && !opTimer.running
      onClicked: {
        App.setBusy(true);
        opTimer.start();
        ClientInstance.notifyServer(
          "UpdateAvatar",
          avatarName.text
        );
      }
    }
  }

  RowLayout {
    anchors.rightMargin: 8
    spacing: 16
    Label {
      text: Lua.tr("Old Password")
    }
    TextField {
      id: oldPassword
      echoMode: TextInput.Password
      passwordCharacter: "*"
      Layout.rightMargin: 16
      Layout.fillWidth: true
    }
  }

  RowLayout {
    anchors.rightMargin: 8
    spacing: 16
    Label {
      text: Lua.tr("New Password")
    }
    TextField {
      id: newPassword
      echoMode: TextInput.Password
      passwordCharacter: "*"
      Layout.fillWidth: true
    }
    Button {
      text: Lua.tr("Update Password")
      enabled: oldPassword.text !== "" && newPassword.text !== ""
               && !opTimer.running
      onClicked: {
        App.setBusy(true);
        opTimer.start();
        ClientInstance.notifyServer(
          "UpdatePassword",
          [oldPassword.text, newPassword.text]
        );
      }
    }
  }
}
