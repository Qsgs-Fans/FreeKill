// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

W.PageBase {
  id: root

  Rectangle { anchors.fill: parent; z: -10; color: Config.panelColor }

  property var fullPackageList: []

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: 16
    spacing: 12

    RowLayout {
      Layout.fillWidth: true
      spacing: 12
      PackageHeader {
        id: header
        title: qsTr("Package Manager")
        placeholder: "搜索扩展包"
        onQueryChanged: root.filterPackageList()
        onBackRequested: App.quitPage()
      }
      W.MButton {
        id: actions
        variant: "ghost"
        iconName: "more"
        text: "批量操作"
        onClicked: menu.open()

        Popup {
          id: menu
          x: actions.width - width
          y: actions.height + 4
          padding: 6
          modal: true
          background: Rectangle {
            radius: 12
            color: Config.surfaceColor
            border.color: Config.outlineVariantColor
          }
          contentItem: ColumnLayout {
            spacing: 2
            W.MButton {
              Layout.fillWidth: true
              variant: "ghost"
              iconName: "check"
              text: qsTr("Enable All")
              onClicked: { menu.close(); root.setListedEnabled(true); }
            }
            W.MButton {
              Layout.fillWidth: true
              variant: "ghost"
              iconName: "ban"
              text: qsTr("Disable All")
              onClicked: { menu.close(); root.setListedEnabled(false); }
            }
            W.MButton {
              Layout.fillWidth: true
              variant: "ghost"
              iconName: "refresh"
              text: qsTr("Upgrade All")
              onClicked: {
                menu.close();
                for (let i = 0; i < packageModel.count; ++i)
                  root.upgradePackByName(packageModel.get(i).pkgName);
              }
            }
          }
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.fillHeight: true
      radius: 14
      color: Config.surfaceColor
      border.color: Config.outlineVariantColor

      ListView {
        id: packageList
        anchors.fill: parent
        anchors.margins: 10
        clip: true
        model: ListModel { id: packageModel }
        ScrollBar.vertical: W.CommonScrollBar {}

        Text {
          visible: packageList.count === 0
          anchors.centerIn: parent
          text: header.query.trim() ? "未找到匹配的扩展包" : "尚未安装扩展包"
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(13)
          color: Config.surfaceFaintTextColor
        }

        delegate: Rectangle {
          id: packRow
          required property string pkgName
          required property string pkgURL
          required property string pkgVersion
          required property string pkgEnabled
          readonly property bool active: pkgEnabled === "1"
          width: packageList.width - 8
          height: Math.max(68, 24 + details.implicitHeight)
          radius: 10
          color: hover.hovered ? Config.surface2Color : "transparent"
          HoverHandler { id: hover }

          Rectangle {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 24
            height: 1
            color: Config.outlineVariantColor
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 12

            Rectangle {
              implicitWidth: 38
              implicitHeight: 38
              color: packRow.active ? Config.primaryContainerColor : Config.surface2Color
              radius: 10
              W.UiIcon {
                anchors.centerIn: parent
                name: "box"
                size: 20
                iconColor: packRow.active ? Config.primaryColor : Config.surfaceFaintTextColor
              }
            }

            ColumnLayout {
              id: details
              clip: true
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              spacing: 4
              RowLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 10
                Text {
                  Layout.fillWidth: true
                  Layout.minimumWidth: 0
                  text: packRow.pkgName
                  textFormat: Text.PlainText
                  font.family: Config.fontBody
                  font.pixelSize: Config.uiFontSize(15)
                  font.weight: Font.DemiBold
                  color: packRow.active ? Config.surfaceTextColor : Config.surfaceVarTextColor
                  wrapMode: Text.WrapAnywhere
                }
                W.MTag {
                  visible: packRow.pkgVersion !== ""
                  Layout.alignment: Qt.AlignTop
                  text: packRow.pkgVersion
                  mono: true
                  tone: "mute"
                }
              }
              Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: packRow.pkgURL
                textFormat: Text.PlainText
                font.family: Config.fontBody
                font.pixelSize: Config.uiFontSize(12)
                color: Config.surfaceFaintTextColor
                elide: Text.ElideMiddle
              }
              TapHandler {
                enabled: packRow.pkgURL !== ""
                onTapped: {
                  Backend.copyToClipboard(packRow.pkgURL);
                  App.showToast(qsTr("Copied %1.").arg(packRow.pkgURL));
                }
              }
            }

            W.MButton {
              size: "sm"
              variant: packRow.active ? "ghost" : "tonal"
              iconName: packRow.active ? "ban" : "check"
              text: packRow.active ? qsTr("Disable") : qsTr("Enable")
              onClicked: root.setPackEnabled(packRow.pkgName, !packRow.active)
            }
            W.MButton {
              size: "sm"
              variant: "ghost"
              iconName: "refresh"
              text: qsTr("Upgrade")
              onClicked: root.upgradePackByName(packRow.pkgName)
            }
            W.MButton {
              size: "sm"
              variant: "danger"
              iconName: "trash"
              text: qsTr("Remove")
              onClicked: {
                Pacman.removePack(packRow.pkgName);
                root.removeFromFullList(packRow.pkgName);
              }
            }
          }
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: 12
      W.MTextField {
        id: urlEdit
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        clearable: true
        placeholderText: "粘贴扩展包仓库地址，多个地址用空格分隔"
      }
      W.MButton {
        variant: "gold"
        iconName: "download"
        text: qsTr("Install From URL")
        enabled: root.parseUrls(urlEdit.text).length > 0
        onClicked: {
          const urls = root.parseUrls(urlEdit.text);
          if (urls.length === 0) return;
          const summary = urls.map(u => ({ name: root.nameFromUrl(u), url: u, hash: "" }));
          urlEdit.clear();
          App.enterNewPage(Qt.createComponent("Fk.Pages.Common", "PackageDownload"), { pendingSummary: summary });
        }
      }
    }
  }

  function setPackEnabled(name, enabled) {
    if (enabled) Pacman.enablePack(name);
    else Pacman.disablePack(name);
    syncPackStatus(name, enabled ? "1" : "0");
  }

  function setListedEnabled(enabled) {
    for (let i = 0; i < packageModel.count; ++i) {
      const row = packageModel.get(i);
      if ((row.pkgEnabled === "1") !== enabled)
        setPackEnabled(row.pkgName, enabled);
    }
  }

  // 按空格、逗号、分号、换行符分隔链接并去重
  function parseUrls(text) {
    return text.split(/[\s,;]+/).map(s => s.trim()).filter(s => s.length > 0);
  }

  function nameFromUrl(url) {
    let u = url;
    while (u.length > 0 && u.charAt(u.length - 1) === "/") {
      u = u.substring(0, u.length - 1);
    }
    let last = u.substring(u.lastIndexOf("/") + 1);
    if (last.length > 4 && last.substring(last.length - 4) === ".git") {
      last = last.substring(0, last.length - 4);
    }
    return last;
  }

  function updatePackageList() {
    packageModel.clear();
    const data = JSON.parse(Pacman.listPackages());
    fullPackageList = data;
    filterPackageList();
  }

  function filterPackageList() {
    packageModel.clear();
    const keyword = header.query.trim().toLowerCase();
    const list = keyword === "" ? fullPackageList : fullPackageList.filter(e => {
      return e.name.toLowerCase().includes(keyword);
    });
    list.forEach(e => packageModel.append({
      pkgName: e.name,
      pkgURL: e.url,
      pkgVersion: (e.hash || "").substring(0, 8),
      pkgEnabled: String(e.enabled)
    }));
  }

  // 同步单个包的启用状态：
  //   ① 改 fullPackageList 中的 enabled（作为数据源，后续 filter/search 要用）
  //   ② 在 packageModel 中按 pkgName 找对应行，setProperty 单独改一行的 pkgEnabled
  //   → 不再 clear()+append() 重建整个 ListModel，避免 ListView.contentY 归零跳回顶部
  function syncPackStatus(name, enabled) {
    // step1: fullPackageList 同步
    for (let i = 0; i < fullPackageList.length; i++) {
      if (fullPackageList[i].name === name) {
        fullPackageList[i].enabled = enabled;
        break;
      }
    }
    // step2: packageModel 局部更新（只改当前显示在列表里的这一行）
    for (let i = 0; i < packageModel.count; i++) {
      if (packageModel.get(i).pkgName === name) {
        packageModel.setProperty(i, "pkgEnabled", enabled);
        break;
      }
    }
  }

  // 从 fullPackageList 移除 + packageModel.remove 单条删除
  function removeFromFullList(name) {
    // step1: fullPackageList 移除
    for (let i = 0; i < fullPackageList.length; i++) {
      if (fullPackageList[i].name === name) {
        fullPackageList.splice(i, 1);
        break;
      }
    }
    // step2: packageModel.remove 删除当前显示的这一行，其余 delegate 不销毁
    // contentY 不会被重置为 0
    for (let i = 0; i < packageModel.count; i++) {
      if (packageModel.get(i).pkgName === name) {
        packageModel.remove(i);
        break;
      }
    }
  }

  // 升级单个包：单条局部更新，不重建整个模型
  function upgradePackByName(name) {
    Pacman.upgradePack(name);
    const data = JSON.parse(Pacman.listPackages());
    const e = data.find(d => d.name === name);
    if (!e) return;

    // step1: fullPackageList 更新对应条目
    for (let i = 0; i < fullPackageList.length; i++) {
      if (fullPackageList[i].name === name) {
        fullPackageList[i] = e;
        break;
      }
    }

    // step2: packageModel 局部改 pkgVersion / pkgEnabled
    const newVersion = (e.hash && typeof e.hash === "string") ? e.hash.substring(0, 8) : (e.hash || "");
    for (let i = 0; i < packageModel.count; i++) {
      if (packageModel.get(i).pkgName === name) {
        packageModel.setProperty(i, "pkgVersion", newVersion);
        packageModel.setProperty(i, "pkgEnabled", String(e.enabled));
        break;
      }
    }
  }

  function downloadComplete() {
    const idx = packageList.currentIndex;
    updatePackageList();
    packageList.currentIndex = idx;
    App.setBusy(false);
  }

  function showTransferProgress(sender, data) {
    let msg = '';
    if (data.received_objects == data.total_objects) {
      msg = ("Resolving deltas %1/%2")
                     .arg(data.indexed_deltas)
                     .arg(data.total_deltas);
    } else if (data.total_objects > 0) {
      msg = ("Received %1/%2 objects (%3) in %4 KiB")
                     .arg(data.received_objects)
                     .arg(data.total_objects)
                     .arg(data.indexed_objects)
                     .arg(data.received_bytes / 1024);
    }
    console.log(msg);
  }

  Component.onCompleted: {
    updatePackageList();

    addCallback(Command.DownloadComplete, downloadComplete);
    addCallback(Command.PackageTransferProgress, showTransferProgress);
    addCallback("RefreshPackageList", updatePackageList);
  }
}
