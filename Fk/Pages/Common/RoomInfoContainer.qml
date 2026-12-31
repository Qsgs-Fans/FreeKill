// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W
import LunarLtk

Item {
  id: root

  property bool viewFalse: false
  property Item scrollBarParent: parent
  property bool showScrollBar: true
  property var settings: []
  property var deckPackages: []
  property real contentScale: 1
  property real itemHeightScale: contentScale
  property int columnCount: width >= 860 ? 3 : (width >= 500 ? 2 : 1)
  property color switchBackgroundColor: Config.footerSurfaceColor
  property color switchBorderColor: "transparent"
  property int footerHeight: Math.round(42 * itemHeightScale)

  signal generalPoolRequested()
  signal cardPoolRequested()

  Component.onCompleted: setDataList()

  function getSettingKey(prop, mainKey) {
    const data = Lua.client.settings;
    const value = data?.[mainKey]?.[prop['_settingsKey']];
    const key = prop.title;
    if (typeof value === "boolean") {
      const tr = Lua.hasTranslate("#" + key);
      const trNeg = Lua.hasTranslate("#!" + key);
      if (tr) {
        return value ? [tr, ""] : (trNeg ? [trNeg, ""] : [Lua.tr(prop.title), Lua.tr(value)]);
      }
    }
    return [Lua.tr(prop.title), Lua.tr(value)];
  }

  function setDataList() {
    let _settings = [];
    const data = Lua.client.settings;
    if (!data) {
      settings = [];
      deckPackages = [];
      return;
    }
    let cardpack = Ltk.getAllCardPack();
    cardpack = cardpack.filter(p => !(data.disabledPack || []).includes(p));
    const gameMode = data.gameMode;
    const boardgameSettingsData = Lua.getUIDataOfSettings(gameMode, data, true);
    const gameSettingsData = Lua.getUIDataOfSettings(gameMode, data, false);

    _settings.push([Lua.tr("GameMode"), Lua.tr(gameMode), "text"]);
    _settings.push([Lua.tr("ResponseTime"), (Config.roomTimeout + 1).toString(), "num"]);
    for (const group of boardgameSettingsData) {
      for (const prop of group['_children']) {
        _settings.push(getSettingKey(prop, "_game"));
      }
    }
    for (const group of gameSettingsData) {
      for (const prop of group['_children']) {
        _settings.push(getSettingKey(prop, "_mode"));
      }
    }
    const isLtkBoardgame = Lua.fn(`function(mode)
      local bg = Fk:getBoardGame(mode)
      return bg ~= nil and bg.name == "lunarltk"
    end`)(gameMode);
    if (isLtkBoardgame) {
      _settings.push([Lua.tr("General Pool"), "1", "generals"]);
      _settings.push([Lua.tr("Card Ban Info"), "1", "cards"]);
      deckPackages = cardpack.map(e => Lua.tr(e));
    } else {
      deckPackages = [];
    }
    settings = _settings;
  }

  Flickable {
    id: infoContainer
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: footerDivider.top
    anchors.leftMargin: 16
    anchors.rightMargin: 12
    anchors.topMargin: 4
    anchors.bottomMargin: 6
    flickableDirection: Flickable.VerticalFlick
    contentWidth: width - 4
    contentHeight: contentCol.implicitHeight + 8
    clip: true
    ScrollBar.vertical: W.CommonScrollBar { policy: root.showScrollBar ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }

    ColumnLayout {
      id: contentCol
      width: infoContainer.width - 4
      spacing: 0

      GridLayout {
        id: roominfo
        Layout.fillWidth: true
        columns: root.columnCount
        columnSpacing: 20
        rowSpacing: 0

        Repeater {
          model: root.settings

          Item {
            id: kvRow
            required property var modelData
            readonly property string kind: modelData[2] || ""
            readonly property bool cardPool: kind === "cards"
            readonly property bool generalPool: kind === "generals"
            readonly property bool pool: cardPool || generalPool
            readonly property string rawVal: typeof modelData[1] === "string" ? modelData[1] : String(modelData[1] ?? "")
            readonly property string displayVal: rawVal === "true" ? Lua.tr("True")
                                               : (rawVal === "false" ? Lua.tr("False") : rawVal)
            readonly property bool isNumeric: /^-?\d+(\.\d+)?$/.test(displayVal)

            visible: {
              if (root.viewFalse) return true;
              return rawVal !== "false" && rawVal !== "否";
            }

            clip: true
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.minimumWidth: 0
            Layout.preferredHeight: Math.max(Math.round(32 * root.itemHeightScale),
                                             titleText.implicitHeight + Math.round(10 * root.itemHeightScale),
                                             pool ? viewButton.implicitHeight + Math.round(8 * root.itemHeightScale)
                                                  : valText.implicitHeight + Math.round(10 * root.itemHeightScale))

            RowLayout {
              anchors.fill: parent
              spacing: 8

              Text {
                id: titleText
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: kvRow.modelData[0]
                color: Config.surfaceVarTextColor
                font.family: Config.fontBody
                font.pixelSize: Math.round(13 * root.contentScale)
                elide: Text.ElideRight
              }

              Text {
                id: valText
                visible: !kvRow.pool && kvRow.displayVal !== ""
                Layout.minimumWidth: 0
                Layout.maximumWidth: Math.max(0, kvRow.width * 0.56)
                horizontalAlignment: Text.AlignRight
                text: kvRow.displayVal
                color: Config.surfaceTextColor
                font.family: kvRow.isNumeric ? Config.fontMono : Config.fontBody
                font.pixelSize: Math.round(13 * root.contentScale)
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
              }

              W.MButton {
                id: viewButton
                visible: kvRow.pool
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                Layout.minimumWidth: 0
                Layout.maximumWidth: Math.max(0, kvRow.width * 0.45)
                Layout.preferredWidth: Math.min(implicitWidth, Math.max(0, kvRow.width * 0.45))
                size: root.contentScale >= 1.5 ? "md" : "xs"
                variant: "outline-gold"
                text: "查看"
                onClicked: kvRow.cardPool ? root.cardPoolRequested() : root.generalPoolRequested()
              }
            }

            Rectangle {
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.bottom: parent.bottom
              height: 1
              color: Config.outlineVariantColor
            }
          }
        }
      }

      // Deck packages tag cloud (.kv.stack)
      ColumnLayout {
        visible: root.deckPackages.length > 0
        Layout.fillWidth: true
        Layout.topMargin: 8
        spacing: 6

        RowLayout {
          Layout.fillWidth: true
          Text {
            text: Lua.tr("CardPackages")
            color: Config.surfaceVarTextColor
            font.family: Config.fontBody
            font.pixelSize: Math.round(13 * root.contentScale)
          }
          Item { Layout.fillWidth: true }
          Text {
            text: root.deckPackages.length + " 个拓展包"
            color: Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: Math.round(11 * root.contentScale)
          }
        }

        Rectangle {
          Layout.fillWidth: true
          implicitHeight: deckFlow.implicitHeight + 14
          radius: 10
          color: Config.surface2Color

          Flow {
            id: deckFlow
            x: 7
            y: 7
            width: parent.width - 14
            spacing: Math.round(4 * root.contentScale)

            Repeater {
              model: root.deckPackages
              delegate: Rectangle {
                required property string modelData
                height: Math.round(20 * root.itemHeightScale)
                width: pkgTagTxt.implicitWidth + Math.round(12 * root.contentScale)
                radius: Math.round(5 * root.contentScale)
                color: Config.surfaceColor
                border.width: 1
                border.color: Config.outlineVariantColor

                Text {
                  id: pkgTagTxt
                  anchors.centerIn: parent
                  text: parent.modelData
                  color: Config.surfaceVarTextColor
                  font.family: Config.fontBody
                  font.pixelSize: Math.round(11 * root.contentScale)
                }
              }
            }
          }
        }
      }
    }
  }

  Rectangle {
    id: footerDivider
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: filterBar.top
    height: 1
    color: Config.outlineVariantColor
  }

  Rectangle {
    id: filterBar
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: root.footerHeight
    color: root.switchBackgroundColor

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 16
      anchors.rightMargin: 14
      spacing: 8

      Text {
        Layout.fillWidth: true
        text: "查看为「否」的项"
        color: Config.surfaceVarTextColor
        font.family: Config.fontBody
        font.pixelSize: Math.round(12 * root.contentScale)
        elide: Text.ElideRight
      }

      W.MSwitch {
        checked: root.viewFalse
        onToggled: root.viewFalse = checked
      }
    }

    W.TapHandler {
      onTapped: root.viewFalse = !root.viewFalse
    }
  }
}
