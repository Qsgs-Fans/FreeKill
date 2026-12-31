// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import Fk
import Fk.Widgets as W
import LunarLtk
import LunarLtk.Components

W.PageBase {
  id: root

  objectName: "GeneralPoolOverview"
  property int generalCount: 0
  property int sameConvertedGeneralCount: 0
  property var allGenerals: []

  W.SceneCanvas {
    anchors.fill: parent
  }

  component AvatarCard: CompactGeneralCardItem {
    required property var modelData
    width: 64
    height: 64
    dataModel: Ltk.createGeneralCardModel(modelData)

    W.TapHandler {
      acceptedButtons: Qt.LeftButton | Qt.NoButton
      gesturePolicy: TapHandler.WithinBounds
      onTapped: {
        popLoader.item.general = parent.modelData;
        pop.open();
      }
    }
  }

  W.TopAppBar {
    id: topBar
    showBack: root.parent instanceof StackView
    title: "本房间可用将池"
    subtitle: {
      let ret = Lua.tr("%1 generals are enabled in this room").arg(root.generalCount);
      if (root.sameConvertedGeneralCount > 0) {
        ret += " " + Lua.tr("(%1 generals excepted same name)").arg(root.sameConvertedGeneralCount);
      }
      return ret;
    }
    onBackClicked: App.quitPage()

    RowLayout {
      spacing: 8
      Text {
        text: Lua.tr("Show general pool by packages")
        color: Config.surfaceVarTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(13)
      }
      W.MSwitch {
        id: showByPkg
        checked: true
      }
    }

    W.MButton {
      size: "sm"
      variant: "outline-gold"
      iconName: "copy"
      text: Lua.tr("Copy as ban scheme")
      enabled: !!Lua.client.settings
      onClicked: {
        const disabledGenerals = new Set(Lua.client.disabled_generals);
        const whitelistPacks = Lua.client.getSettings("generalWhitelistPacks");
        const disabledPack = Lua.client.disabled_packs ?? [];
        const allPack = Ltk.getAllGeneralPack();
        const scheme = {
          name: (new Date).toJSON(),
          banCardPkg: Ltk.getAllCardPack().filter(p => disabledPack.includes(p)),
          banPkg: {},
          normalPkg: {},
        };
        for (let pkname of allPack) {
          if (disabledPack.includes(pkname)) {
            scheme.banPkg[pkname] = [];
            continue;
          }
          const generals = Ltk.getGenerals(pkname);
          const banned = generals.filter(g => disabledGenerals.has(g));
          const whitelist = whitelistPacks == null ? banned.length > 0
            : whitelistPacks.includes?.(pkname) === true;
          if (whitelist) {
            scheme.banPkg[pkname] = generals.filter(g => !disabledGenerals.has(g));
          } else if (banned.length > 0) {
            scheme.normalPkg[pkname] = banned;
          }
        }
        Backend.copyToClipboard(JSON.stringify(scheme));
        App.showToast(Lua.tr("Export Success"));
      }
    }
  }

  RowLayout {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: topBar.bottom
    anchors.bottom: parent.bottom
    anchors.margins: 12
    spacing: 12

    // Left Favorite Generals Card
    Rectangle {
      id: favorite
      Layout.preferredWidth: 156
      Layout.fillHeight: true
      radius: 12
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 6

        W.SectionEyebrow {
          Layout.fillWidth: true
          text: Lua.tr("Favorite Generals")
        }

        GridView {
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          cellWidth: 68
          cellHeight: 68
          model: Config.favoriteGenerals
          ScrollBar.vertical: W.CommonScrollBar {}

          delegate: AvatarCard {
            Rectangle {
              anchors.fill: parent
              radius: 4
              color: "black"
              opacity: 0.58
              visible: !root.allGenerals.includes(parent.modelData)
            }
          }
        }
      }
    }

    // Right Pool Area
    Rectangle {
      Layout.fillWidth: true
      Layout.fillHeight: true
      radius: 12
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor
      clip: true

      ListView {
        id: listView
        anchors.fill: parent
        anchors.margins: 12
        clip: true
        spacing: 12
        visible: showByPkg.checked
        interactive: showByPkg.checked
        ScrollBar.vertical: W.CommonScrollBar {}
        model: ListModel { id: pkgModel }

        delegate: ColumnLayout {
          id: sbqt
          required property var model
          width: listView.width - 8
          spacing: 6

          W.SectionEyebrow {
            Layout.fillWidth: true
            text: Lua.tr(sbqt.model.pkname)
          }

          Flow {
            Layout.fillWidth: true
            spacing: 4
            Repeater {
              model: JSON.parse(sbqt.model.generals)
              delegate: AvatarCard {}
            }
          }
        }
      }

      GridView {
        anchors.fill: parent
        anchors.margins: 12
        clip: true
        visible: !showByPkg.checked
        interactive: !showByPkg.checked
        cellWidth: 68
        cellHeight: 68
        model: root.allGenerals
        ScrollBar.vertical: W.CommonScrollBar {}
        delegate: AvatarCard {}
      }
    }
  }

  Popup {
    id: pop
    width: Math.min(Config.winWidth * 0.96, 810 * Config.winScale)
    height: Math.min(Config.winHeight * 0.94, 424 * Config.winScale)
    anchors.centerIn: parent
    modal: true
    clip: false
    Overlay.modal: Rectangle { color: Config.scrimColor }
    padding: 0
    background: Item {}

    Loader {
      id: popLoader
      width: 810
      height: 424
      anchors.centerIn: parent
      scale: Math.min(parent.width / 810, parent.height / 424)
      source: "GeneralDetailPage.qml"
      onLoaded: {
        item.onChangeGeneralDetailInside.connect(function(to_general) {
          popLoader.item.general = to_general;
        });
      }
    }
  }

  Component.onCompleted: {
    const pool = Ltk.getRoomGeneralPool();
    const allGenerals = [];
    for (const pack of pool.packs) {
      pkgModel.append({ pkname: pack.name, generals: JSON.stringify(pack.generals) });
      allGenerals.push(...pack.generals);
    }
    root.generalCount = allGenerals.length;
    root.sameConvertedGeneralCount = pool.unique;
    root.allGenerals = allGenerals;
  }
}
