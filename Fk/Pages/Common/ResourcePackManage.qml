// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import Fk
import Fk.Widgets as W

W.PageBase {
  id: root

  Rectangle { anchors.fill: parent; z: -10; color: Config.panelColor }

  property var currentEnabled: []
  property var missingPacks: []
  property var fullAvailableList: []
  property var fullEnabledList: []

  ListModel { id: availablePackModel }
  ListModel { id: enabledPackModel }

  function rebuildListModels() {
    let keyword = header.query.trim().toLowerCase();
    availablePackModel.clear();
    enabledPackModel.clear();
    const availList = keyword === "" ? fullAvailableList :
      fullAvailableList.filter(n => n.toLowerCase().includes(keyword));
    const enableList = keyword === "" ? fullEnabledList :
      fullEnabledList.filter(n => n.toLowerCase().includes(keyword));
    availList.forEach(p => availablePackModel.append({ name: p }));
    enableList.forEach(p => enabledPackModel.append({
      name: p, priority: fullEnabledList.indexOf(p) + 1, last: p === fullEnabledList[fullEnabledList.length - 1]
    }));
  }

  function applyFilter() { rebuildListModels(); }

  // 将可用包移动到已启用列表（头部）
  function enablePack(name) {
    const idx = fullAvailableList.indexOf(name);
    if (idx !== -1) fullAvailableList.splice(idx, 1);
    if (fullEnabledList.indexOf(name) === -1)
      fullEnabledList.unshift(name);
    applyFilter();
  }

  // 将已启用包移动到可用列表（头部）
  function disablePack(name) {
    const idx = fullEnabledList.indexOf(name);
    if (idx !== -1) fullEnabledList.splice(idx, 1);
    if (!missingPacks.includes(name) && fullAvailableList.indexOf(name) === -1)
      fullAvailableList.unshift(name);
    applyFilter();
  }

  // 在已启用列表中上移一条（根据名称在 full 列表里的位置操作）
  function moveEnabledUp(name) {
    const fi = fullEnabledList.indexOf(name);
    if (fi > 0) {
      const tmp = fullEnabledList[fi - 1];
      fullEnabledList[fi - 1] = name;
      fullEnabledList[fi] = tmp;
      applyFilter();
    }
  }

  function moveEnabledToTop(name) {
    const fi = fullEnabledList.indexOf(name);
    if (fi > 0) {
      fullEnabledList.splice(fi, 1);
      fullEnabledList.unshift(name);
      applyFilter();
    }
  }

  function moveEnabledDown(name) {
    const fi = fullEnabledList.indexOf(name);
    if (fi !== -1 && fi < fullEnabledList.length - 1) {
      const tmp = fullEnabledList[fi + 1];
      fullEnabledList[fi + 1] = name;
      fullEnabledList[fi] = tmp;
      applyFilter();
    }
  }

  function moveEnabledToBottom(name) {
    const fi = fullEnabledList.indexOf(name);
    if (fi !== -1 && fi < fullEnabledList.length - 1) {
      fullEnabledList.splice(fi, 1);
      fullEnabledList.push(name);
      applyFilter();
    }
  }

  Component.onCompleted: loadPacks()

  Connections {
    target: Qt.application
    enabled: ResourcePacks.android && root.visible
    function onStateChanged() {
      if (Qt.application.state === Qt.ApplicationActive && !ResourcePacks.importing)
        root.loadPacks(true);
    }
  }

  function loadPacks(keepChanges = false) {
    const allPacks = ResourcePacks.scan();
    const saved = keepChanges ? fullEnabledList : (Config.enabledResourcePacks || []);
    const enabled = [];
    for (let i = 0; i < saved.length; ++i) {
      const name = String(saved[i]);
      if (ResourcePacks.validName(name) && !enabled.includes(name)
          && (ResourcePacks.android || allPacks.includes(name))) enabled.push(name);
    }
    // Android 暂时读不到目录时保留原顺序，避免一次保存清空已启用的包。
    missingPacks = enabled.filter(name => !allPacks.includes(name));
    if (!keepChanges) currentEnabled = enabled.slice();
    fullEnabledList = enabled;
    fullAvailableList = allPacks.filter(name => !enabled.includes(name));
    applyFilter();
  }

  FolderDialog {
    id: packPicker
    title: "选择已解压的资源包文件夹"
    onAccepted: ResourcePacks.importFolder(selectedFolder)
  }

  Connections {
    target: ResourcePacks
    function onFinished(name, error) {
      if (error) {
        App.showToast(error);
        return;
      }
      header.query = "";
      root.loadPacks(true);
      App.showToast("已导入 " + name);
    }
  }

  MessageDialog {
    id: quitDialog
    title: qsTr("Quit")
    informativeText: qsTr("Unsaved settings. Are you sure to exit?")
    buttons: MessageDialog.Ok | MessageDialog.Cancel
    onButtonClicked: function (button) {
      switch (button) {
        case MessageDialog.Ok: {
          App.quitPage();
          break;
        }
        case MessageDialog.Cancel: {
          quitDialog.close();
        }
      }
    }
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: 16
    spacing: 12

    RowLayout {
      Layout.fillWidth: true
      spacing: 12

      PackageHeader {
        id: header
        Layout.preferredWidth: 1
        title: qsTr("Resource Package Manager")
        placeholder: qsTr("Search Resource Packs")
        onQueryChanged: root.applyFilter()
        onBackRequested: {
          if (root.fullEnabledList.length === root.currentEnabled.length &&
              root.fullEnabledList.every((name, i) => name === root.currentEnabled[i]))
            App.quitPage();
          else
            quitDialog.open();
        }
      }
      W.MButton {
        visible: ResourcePacks.android
        enabled: !ResourcePacks.importing
        text: enabled ? "导入文件夹" : "导入中 " + ResourcePacks.copied
        onClicked: packPicker.open()
      }
      W.MButton {
        variant: "ghost"
        iconName: "refresh"
        text: qsTr("Undo Changes")
        onClicked: root.loadPacks()
      }
      W.MButton {
        variant: "gold"
        iconName: "check"
        text: qsTr("Save")
        onClicked: {
          Config.enabledResourcePacks = root.fullEnabledList.slice();
          Config.saveConf();
          App.quitPage();
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      spacing: 14
      PackColumn { activeList: false }
      PackColumn { activeList: true }
    }
  }

  component PackColumn: Rectangle {
    id: pane
    required property bool activeList
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    Layout.fillHeight: true
    color: Config.surfaceColor
    border.color: Config.outlineVariantColor
    radius: 14

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: 14
      spacing: 10

      RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: pane.activeList ? qsTr("Enabled Resource Packs (Highest Priority at Top)") : qsTr("Available Resource Packs")
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(15)
          font.weight: Font.DemiBold
          elide: Text.ElideRight
          color: Config.surfaceTextColor
        }
        W.MTag { mono: true; text: String(packList.count) }
      }
      Rectangle { Layout.fillWidth: true; height: 1; color: Config.outlineVariantColor }

      ListView {
        id: packList
        Layout.fillHeight: true
        Layout.fillWidth: true
        clip: true
        spacing: 6
        model: pane.activeList ? enabledPackModel : availablePackModel
        ScrollBar.vertical: W.CommonScrollBar {}

        Text {
          anchors.centerIn: parent
          width: parent.width - 16
          wrapMode: Text.Wrap
          horizontalAlignment: Text.AlignHCenter
          visible: packList.count === 0
          text: header.query.trim() ? "未找到匹配的资源包" : pane.activeList ? "尚未启用资源包"
                : ResourcePacks.android && root.fullEnabledList.length === root.missingPacks.length
                  ? "未读到资源包。请检查 files/resource_pak 下的解压目录，或直接导入文件夹。"
                  : "暂无可用资源包"
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(13)
        }

        delegate: Rectangle {
          id: packRow
          readonly property string packName: model.name
          width: packList.width - 8
          height: Math.max(64, Config.touchUi ? Config.touchHeight + 16 : 64)
          radius: 10
          color: Config.surface2Color

          MouseArea {
            anchors.fill: parent
            visible: !pane.activeList
            onClicked: root.enablePack(packRow.packName)
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 8

            Rectangle {
              implicitWidth: 44
              implicitHeight: 44
              radius: 6
              color: Config.primaryContainerColor
              W.UiIcon {
                anchors.centerIn: parent
                visible: icon.status !== Image.Ready
                name: "image"
                iconColor: Config.primaryColor
                size: 22
              }
              Image {
                id: icon
                anchors.fill: parent
                source: ResourcePacks.urlFor(packRow.packName) + "/icon.png"
                fillMode: Image.PreserveAspectFit
                asynchronous: true
              }
            }

            Text {
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              text: root.missingPacks.includes(packRow.packName) ? packRow.packName + "（未读到）" : packRow.packName
              textFormat: Text.PlainText
              color: Config.surfaceTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(13)
              font.weight: Font.DemiBold
              maximumLineCount: 2
              wrapMode: Text.Wrap
              elide: Text.ElideRight
            }
            W.MIconButton {
              visible: pane.activeList
              iconName: "arrowUp"
              enabled: pane.activeList && model.priority > 1
              Accessible.name: "上移"
              onClicked: root.moveEnabledUp(packRow.packName)
              onPressAndHold: root.moveEnabledToTop(packRow.packName)
            }
            W.MIconButton {
              visible: pane.activeList
              iconName: "arrowDown"
              enabled: pane.activeList && !model.last
              Accessible.name: "下移"
              onClicked: root.moveEnabledDown(packRow.packName)
              onPressAndHold: root.moveEnabledToBottom(packRow.packName)
            }
            W.MButton {
              size: "sm"
              variant: pane.activeList ? "ghost" : "tonal"
              iconName: pane.activeList ? "close" : "plus"
              text: pane.activeList ? "停用" : "启用"
              onClicked: pane.activeList ? root.disablePack(packRow.packName) : root.enablePack(packRow.packName)
            }
          }
        }
      }
    }
  }
}
