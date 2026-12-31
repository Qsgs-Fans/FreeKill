// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import Fk
import Fk.Components.GameCommon as GameCommon
import Fk.Widgets as W

Flickable {
  id: root
  clip: true
  contentWidth: width
  contentHeight: contentCol.implicitHeight + 28
  ScrollBar.vertical: W.CommonScrollBar {}

  readonly property string defaultLobbyBg: Cpp.path + "/image/background"
  readonly property string defaultRoomBg: Cpp.path + "/image/gamebg"

  function openMediaPicker(key, filters) {
    if (Qt.platform.os === "android" && (key === "lobbyBg" || key === "roomBg")
        && typeof Backend.pickBackground === "function") {
      Config.importingBackground = true;
      Backend.pickBackground(key, Config[key], filters);
      return;
    }
    // 每次独立选择，旧客户端获取地址失败时不沿用上次的文件。
    const dialog = mediaPicker.createObject(root, { configKey: key, nameFilters: filters });
    dialog.open();
  }

  component BgPreviewCard: Rectangle {
    id: thumbCard
    property string caption: ""
    property string mediaSource: ""
    property string fallbackSource: ""
    property bool active: false
    property bool isCustomPicker: false

    signal clicked()

    Layout.preferredWidth: 168
    Layout.preferredHeight: 84
    radius: 10
    clip: true
    color: Config.surface2Color
    border.width: active ? 2 : 1
    border.color: active ? Config.primaryColor : Config.outlineVariantColor

    GameCommon.BackgroundMedia {
      visible: thumbCard.mediaSource !== ""
      anchors.fill: parent
      anchors.margins: thumbCard.active ? 2 : 1
      source: thumbCard.mediaSource
      fallbackSource: thumbCard.fallbackSource
    }

    ColumnLayout {
      visible: thumbCard.isCustomPicker && thumbCard.mediaSource === ""
      anchors.centerIn: parent
      spacing: 4

      W.UiIcon {
        Layout.alignment: Qt.AlignHCenter
        name: "plus"
        size: 18
        iconColor: Config.primaryColor
      }

      Text {
        Layout.alignment: Qt.AlignHCenter
        text: "选择本地媒体…"
        color: Config.surfaceVarTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(12)
        font.weight: Font.Medium
      }
    }

    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      height: 24
      color: "#99101218"

      Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        text: thumbCard.caption
        color: "#F5F3EE"
        font.family: Config.fontBody
        font.pixelSize: 11
        font.weight: Font.Medium
        elide: Text.ElideMiddle
      }
    }

    Rectangle {
      visible: thumbCard.active
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.margins: 6
      width: 20
      height: 20
      radius: 10
      color: Config.primaryColor

      W.UiIcon {
        anchors.centerIn: parent
        name: "check"
        size: 11
        strokeWidth: 2.6
        iconColor: Config.primaryTextColor
      }
    }

    W.TapHandler {
      onTapped: thumbCard.clicked()
    }
  }

  ColumnLayout {
    id: contentCol
    x: 24
    y: 16
    width: root.width - 48
    spacing: 14

    Text {
      text: "游戏背景与资源"
      color: Config.surfaceTextColor
      font.family: Config.fontBody
      font.pixelSize: Config.uiFontSize(16)
      font.weight: Font.Bold
    }

    // Lobby Background Section
    ColumnLayout {
      Layout.fillWidth: true
      spacing: 8

      RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Text {
          text: Lua.tr("Lobby BG")
          color: Config.surfaceTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(13)
          font.weight: Font.DemiBold
        }
        Text {
          text: "显示在大厅，顶栏与底栏以毛玻璃透出（支持图片 / GIF / 视频）"
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
          elide: Text.ElideRight
          Layout.fillWidth: true
        }
        W.MButton {
          size: "xs"
          iconName: "upload"
          text: "更换文件"
          enabled: !Config.importingBackground
          onClicked: root.openMediaPicker("lobbyBg",
            ["媒体文件 (*.png *.jpg *.jpeg *.webp *.gif *.bmp *.heic *.heif *.avif *.mp4 *.m4v *.webm *.mov *.mkv *.avi *.3gp)", "所有文件 (*)"])
        }
      }

      RowLayout {
        spacing: 10

        BgPreviewCard {
          readonly property bool isDef: Config.lobbyBg === root.defaultLobbyBg || Config.lobbyBg === ""
          caption: "默认大厅背景"
          mediaSource: root.defaultLobbyBg
          fallbackSource: root.defaultLobbyBg
          active: isDef
          onClicked: {
            Config.lobbyBg = root.defaultLobbyBg;
            Config.saveConf();
          }
        }

        BgPreviewCard {
          readonly property bool hasCustom: Config.lobbyBg !== "" && Config.lobbyBg !== root.defaultLobbyBg
          caption: hasCustom ? "自定义背景（点击更换）" : "自定义图片 / 视频"
          mediaSource: hasCustom ? Config.lobbyBg : ""
          fallbackSource: root.defaultLobbyBg
          isCustomPicker: true
          active: hasCustom
          onClicked: {
            if (!Config.importingBackground) {
              root.openMediaPicker("lobbyBg",
                ["媒体文件 (*.png *.jpg *.jpeg *.webp *.gif *.bmp *.heic *.heif *.avif *.mp4 *.m4v *.webm *.mov *.mkv *.avi *.3gp)", "所有文件 (*)"]);
            }
          }
        }
      }
    }

    // Room Background Section
    ColumnLayout {
      Layout.fillWidth: true
      spacing: 8

      RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Text {
          text: Lua.tr("Room BG")
          color: Config.surfaceTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(13)
          font.weight: Font.DemiBold
        }
        Text {
          text: "显示在等待房间与对局桌面底层（支持图片 / GIF / 视频）"
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
          elide: Text.ElideRight
          Layout.fillWidth: true
        }
        W.MButton {
          size: "xs"
          iconName: "upload"
          text: "更换文件"
          enabled: !Config.importingBackground
          onClicked: root.openMediaPicker("roomBg",
            ["媒体文件 (*.png *.jpg *.jpeg *.webp *.gif *.bmp *.heic *.heif *.avif *.mp4 *.m4v *.webm *.mov *.mkv *.avi *.3gp)", "所有文件 (*)"])
        }
      }

      RowLayout {
        spacing: 10

        BgPreviewCard {
          readonly property bool isDef: Config.roomBg === root.defaultRoomBg || Config.roomBg === ""
          caption: "默认房间背景"
          mediaSource: root.defaultRoomBg
          fallbackSource: root.defaultRoomBg
          active: isDef
          onClicked: {
            Config.roomBg = root.defaultRoomBg;
            Config.saveConf();
          }
        }

        BgPreviewCard {
          readonly property bool hasCustom: Config.roomBg !== "" && Config.roomBg !== root.defaultRoomBg
          caption: hasCustom ? "自定义背景（点击更换）" : "自定义图片 / 视频"
          mediaSource: hasCustom ? Config.roomBg : ""
          fallbackSource: root.defaultRoomBg
          isCustomPicker: true
          active: hasCustom
          onClicked: {
            if (!Config.importingBackground) {
              root.openMediaPicker("roomBg",
                ["媒体文件 (*.png *.jpg *.jpeg *.webp *.gif *.bmp *.heic *.heif *.avif *.mp4 *.m4v *.webm *.mov *.mkv *.avi *.3gp)", "所有文件 (*)"]);
            }
          }
        }
      }
    }

    Rectangle { Layout.fillWidth: true; height: 1; color: Config.outlineVariantColor }

    // Additional Media & Language Rows
    RowLayout {
      Layout.fillWidth: true
      spacing: 10

      Text {
        Layout.preferredWidth: 82
        text: Lua.tr("Game BGM")
        color: Config.surfaceVarTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(13)
      }

      W.MTextField {
        small: true
        Layout.fillWidth: true
        text: Config.bgmFile
        onEditingFinished: {
          Config.bgmFile = text;
          Config.saveConf();
        }
      }

      W.MButton {
        size: "sm"
        iconName: "music"
        text: "浏览"
        onClicked: root.openMediaPicker("bgmFile", ["Music Files (*.mp3 *.ogg *.wav *.flac)", "所有文件 (*)"])
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: 10

      Text {
        Layout.preferredWidth: 82
        text: "界面语言"
        color: Config.surfaceVarTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(13)
      }

      ComboBox {
        id: langCombo
        model: ["zh_CN", "en_US", "vi_VN"]
        currentIndex: Math.max(0, model.indexOf(Config.language))
        implicitWidth: 160
        implicitHeight: 32
        leftPadding: 10
        rightPadding: 28
        onActivated: index => {
          Config.language = model[index];
          Config.saveConf();
        }

        contentItem: Text {
          text: langCombo.displayText
          color: Config.surfaceTextColor
          font.family: Config.fontMono
          font.pixelSize: Config.uiFontSize(13)
          verticalAlignment: Text.AlignVCenter
        }

        indicator: W.UiIcon {
          x: langCombo.width - width - 8
          y: (langCombo.height - height) / 2
          name: "chevDown"
          size: 14
          iconColor: Config.surfaceVarTextColor
        }

        background: Rectangle {
          radius: 8
          color: Config.surfaceColor
          border.width: 1
          border.color: Config.outlineColor
        }
      }

      Item { Layout.fillWidth: true }
    }
  }

  Component {
    id: mediaPicker
    FileDialog {
      required property string configKey
      onRejected: destroy()
      onAccepted: {
        destroy()
        const background = configKey === "lobbyBg" || configKey === "roomBg";
        if (background && (Qt.platform.os === "android" || Qt.platform.os === "ios")) {
          if (!selectedFile.toString()) {
            App.showToast("未获取到文件地址，请从系统“文件”的内部存储中选择");
            return;
          }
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
        Config.saveConf();
      }
    }
  }
}
