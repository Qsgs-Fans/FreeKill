// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import Fk

ColumnLayout {
  RowLayout {
    anchors.rightMargin: 8
    spacing: 16
    Label {
      text: Lua.tr("Lobby BG")
    }
    TextField {
      Layout.fillWidth: true
      readOnly: true
      text: Config.lobbyBg
    }
    Button {
      text: "..."
      enabled: !Config.importingBackground
      onClicked: {
        fdialog.nameFilters = ["媒体文件 (*.png *.jpg *.jpeg *.webp *.gif *.mp4 *.webm *.mov *.mkv *.avi)", "所有文件 (*)"];
        fdialog.configKey = "lobbyBg";
        fdialog.open();
      }
    }
  }

  RowLayout {
    anchors.rightMargin: 8
    spacing: 16
    Label {
      text: Lua.tr("Room BG")
    }
    TextField {
      Layout.fillWidth: true
      readOnly: true
      text: Config.roomBg
    }
    Button {
      text: "..."
      enabled: !Config.importingBackground
      onClicked: {
        fdialog.nameFilters = ["媒体文件 (*.png *.jpg *.jpeg *.webp *.gif *.mp4 *.webm *.mov *.mkv *.avi)", "所有文件 (*)"];
        fdialog.configKey = "roomBg";
        fdialog.open();
      }
    }
  }

  RowLayout {
    anchors.rightMargin: 8
    spacing: 16
    Label {
      text: Lua.tr("Game BGM")
    }
    TextField {
      Layout.fillWidth: true
      text: Config.bgmFile
    }
    Button {
      text: "..."
      onClicked: {
        fdialog.nameFilters = ["Music Files (*.mp3)"];
        fdialog.configKey = "bgmFile";
        fdialog.open();
      }
    }
  }

  RowLayout {
    anchors.rightMargin: 8
    spacing: 16
    Label {
      text: Lua.tr("Poster Girl")
    }
    TextField {
      Layout.fillWidth: true
      text: Config.ladyImg
    }
    Button {
      text: "..."
      onClicked: {
        fdialog.nameFilters = ["Image Files (*.jpg *.png)"];
        fdialog.configKey = "ladyImg";
        fdialog.open();
      }
    }
  }

  RowLayout {
    anchors.rightMargin: 8
    spacing: 16
    Label {
      text: "Language"
    }
    ComboBox {
      model: ["zh_CN", "en_US", "vi_VN"]
      currentIndex: model.indexOf(Config.language)
      onCurrentTextChanged: { Config.language = currentText; }
    }
  }

  FileDialog {
    id: fdialog
    property string configKey
    onAccepted: {
      const background = configKey === "lobbyBg" || configKey === "roomBg";
      if (background && (Qt.platform.os === "android" || Qt.platform.os === "ios")) {
        if (typeof Backend.importBackground === "function") {
          Config.importingBackground = true;
          Backend.importBackground(configKey, selectedFile, Config[configKey]);
          return;
        }
        if (selectedFile.toString().startsWith("content:")) {
          App.showToast("请更新客户端后再导入手机背景");
          return;
        }
      }
      Config[configKey] = selectedFile.toString();
      if (background) Config.saveConf();
    }
  }
}
