// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W
import LunarLtk

Flickable {
  id: root
  flickableDirection: Flickable.AutoFlickIfNeeded
  clip: true
  contentWidth: width
  contentHeight: layout.implicitHeight + 32
  ScrollBar.vertical: W.CommonScrollBar {}

  property int enabledPackCount: 0
  readonly property bool hasPacks: cpacklist.count > 0

  function refreshEnabledCount() {
    let n = 0;
    const banned = Config.curScheme.banCardPkg;
    for (let i = 0; i < cpacklist.count; i++) {
      if (!banned.includes(cpacklist.get(i).orig_name)) n++;
    }
    enabledPackCount = n;
  }

  function setPackEnabled(origName, enable) {
    const packs = Config.curScheme.banCardPkg;
    const idx = packs.indexOf(origName);
    if (enable && idx !== -1) packs.splice(idx, 1);
    if (!enable && idx === -1) packs.push(origName);
    Ltk.updatePackageEnable(origName, enable);
    Config.curSchemeChanged();
    refreshEnabledCount();
  }

  ColumnLayout {
    id: layout
    x: 22
    y: 16
    width: root.width - 44
    spacing: 14

    RowLayout {
      Layout.fillWidth: true
      spacing: 10

      Text {
        text: "扩展包设置"
        color: Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(18)
        font.weight: Font.Bold
      }
      Text {
        text: "选择本房间启用的卡牌拓展包"
        color: Config.surfaceFaintTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(12)
        Layout.alignment: Qt.AlignBottom
        Layout.bottomMargin: 2
      }
      Item { Layout.fillWidth: true }
    }

    // Notice banner pointing to Generals Overview for general packs
    Rectangle {
      Layout.fillWidth: true
      implicitHeight: noticeRow.implicitHeight + 18
      radius: 8
      color: Config.primaryContainerColor
      border.width: 1
      border.color: Config.accentLineColor

      RowLayout {
        id: noticeRow
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 8

        W.UiIcon {
          name: "info"
          size: 15
          iconColor: Config.primaryColor
        }

        Text {
          Layout.fillWidth: true
          text: Lua.tr("General Packages Help")
          color: Config.primaryContainerTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.Medium
          wrapMode: Text.WordWrap
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: 8

      W.SectionEyebrow {
        Layout.fillWidth: true
        text: Lua.tr("Card Packages")
      }

      W.MButton {
        size: "xs"
        text: Lua.tr("Select All")
        onClicked: {
          for (let i = 0; i < cpacklist.count; i++) {
            root.setPackEnabled(cpacklist.get(i).orig_name, true);
          }
        }
      }

      W.MButton {
        size: "xs"
        text: Lua.tr("Revert Selection")
        onClicked: {
          const banned = Config.curScheme.banCardPkg;
          for (let i = 0; i < cpacklist.count; i++) {
            const orig = cpacklist.get(i).orig_name;
            root.setPackEnabled(orig, banned.includes(orig));
          }
        }
      }

      RowLayout {
        spacing: 3
        Text {
          text: "已启用"
          color: Config.surfaceFaintTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(12)
        }
        Text {
          text: String(root.enabledPackCount)
          color: Config.primaryColor
          font.family: Config.fontMono
          font.pixelSize: Config.uiFontSize(12)
          font.weight: Font.DemiBold
        }
        Text {
          text: "/ " + cpacklist.count
          color: Config.surfaceFaintTextColor
          font.family: Config.fontMono
          font.pixelSize: Config.uiFontSize(12)
        }
      }
    }

    GridLayout {
      Layout.fillWidth: true
      columns: Math.max(2, Math.min(4, Math.floor(layout.width / 195)))
      columnSpacing: 8
      rowSpacing: 8

      Repeater {
        id: cpacks
        model: ListModel { id: cpacklist }

        delegate: Rectangle {
          id: packItem
          required property string name
          required property string orig_name
          readonly property bool checked: !Config.curScheme.banCardPkg.includes(orig_name)

          Layout.fillWidth: true
          Layout.preferredHeight: 36
          radius: 8
          color: checked ? Config.primaryContainerColor
               : (packHover.hovered ? Config.surface2Color : Config.surfaceColor)
          border.width: 1
          border.color: checked ? Config.accentLineColor : Config.outlineVariantColor

          HoverHandler { id: packHover }

          W.TapHandler {
            onTapped: root.setPackEnabled(packItem.orig_name, !packItem.checked)
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Rectangle {
              width: 16
              height: 16
              radius: 4
              color: packItem.checked ? Config.primaryColor : Config.surfaceColor
              border.width: 1
              border.color: packItem.checked ? Config.primaryColor : Config.outlineColor

              W.UiIcon {
                visible: packItem.checked
                anchors.centerIn: parent
                name: "check"
                size: 11
                strokeWidth: 2.6
                iconColor: Config.primaryTextColor
              }
            }

            Text {
              Layout.fillWidth: true
              text: packItem.name
              color: packItem.checked ? Config.primaryContainerTextColor : Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(13)
              font.weight: packItem.checked ? Font.DemiBold : Font.Medium
              elide: Text.ElideRight
            }
          }
        }
      }
    }
  }

  Connections {
    target: Config
    function onCurSchemeChanged() {
      root.refreshEnabledCount();
    }
  }

  Component.onCompleted: {
    const c = Ltk.getAllCardPack();
    for (const orig of c) {
      if (Config.serverHiddenPacks.includes(orig)) continue;
      cpacklist.append({
        name: Lua.tr(orig),
        orig_name: orig,
      });
    }
    refreshEnabledCount();
  }
}
