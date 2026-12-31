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
  anchors.fill: parent

  signal finished(var data)

  property var selectedKingdoms: []
  property var selectedMaxHps: []
  property var selectedHps: []
  property var selectedGenders: []
  property var selectedEnabledStates: []
  property var selectedSkinStates: []

  property var allKingdoms: []
  property var allMaxHps: []
  property var allHps: []
  property var allEnabledStates: []
  readonly property var allGenders: ["male", "female", "bigender", "agender"]
  readonly property var allSkinStates: [Lua.tr("Available"), Lua.tr("Unavailable")]

  function toggleInArray(arr, val) {
    const next = arr.slice();
    const idx = next.indexOf(val);
    if (idx >= 0) next.splice(idx, 1);
    else next.push(val);
    return next;
  }

  component ExpandFilterGroup: ColumnLayout {
    id: grp
    property string title: ""
    property var options: []
    property var selectedList: []
    property bool translateOption: false
    property bool expanded: selectedList.length > 0

    signal toggledOption(string optDisplay)

    Layout.fillWidth: true
    spacing: 6

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 36
      radius: 8
      color: grpHover.hovered ? Config.surface2Color : "transparent"

      HoverHandler { id: grpHover }
      W.TapHandler { onTapped: grp.expanded = !grp.expanded }

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 8

        Rectangle {
          width: 16
          height: 16
          radius: 4
          color: grp.selectedList.length > 0 ? Config.primaryColor : Config.surfaceColor
          border.width: 1
          border.color: grp.selectedList.length > 0 ? Config.primaryColor : Config.outlineColor

          W.UiIcon {
            visible: grp.selectedList.length > 0
            anchors.centerIn: parent
            name: grp.selectedList.length === grp.options.length ? "check" : "minus"
            size: 11
            strokeWidth: 2.6
            iconColor: Config.primaryTextColor
          }
        }

        Text {
          text: grp.title
          color: Config.surfaceTextColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(13)
          font.weight: Font.Medium
        }

        W.MTag {
          visible: grp.selectedList.length > 0
          tone: "gold"
          mono: true
          text: String(grp.selectedList.length)
        }

        Item { Layout.fillWidth: true }

        W.UiIcon {
          name: grp.expanded ? "minus" : "plus"
          size: 14
          iconColor: Config.surfaceFaintTextColor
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

    Flow {
      visible: grp.expanded
      Layout.fillWidth: true
      Layout.leftMargin: 8
      Layout.bottomMargin: 6
      spacing: 6

      Repeater {
        model: grp.options
        delegate: W.MChip {
          required property var modelData
          readonly property string displayVal: grp.translateOption ? Lua.tr(String(modelData)) : String(modelData)
          text: displayVal
          checked: grp.selectedList.includes(displayVal)
          onClicked: grp.toggledOption(displayVal)
        }
      }
    }
  }

  ColumnLayout {
    anchors.fill: parent
    spacing: 0

    Flickable {
      id: bodyFlick
      Layout.fillWidth: true
      Layout.fillHeight: true
      contentWidth: width
      contentHeight: bodyCol.implicitHeight + 24
      clip: true
      ScrollBar.vertical: W.CommonScrollBar {}

      ColumnLayout {
        id: bodyCol
        x: 18
        y: 12
        width: bodyFlick.width - 36
        spacing: 14

        // Top 2x2 Grid: Name / Title / Headnote / Endnote
        GridLayout {
          Layout.fillWidth: true
          columns: 2
          columnSpacing: 10
          rowSpacing: 8

          ColumnLayout {
            Layout.fillWidth: true; spacing: 3
            Text { text: Lua.tr("Name"); color: Config.surfaceVarTextColor; font.family: Config.fontBody; font.pixelSize: Config.uiFontSize(12) }
            W.MTextField { id: name; small: true; Layout.fillWidth: true; maximumLength: 64; clearable: true; placeholderText: "如：曹操" }
          }

          ColumnLayout {
            Layout.fillWidth: true; spacing: 3
            Text { text: Lua.tr("Title"); color: Config.surfaceVarTextColor; font.family: Config.fontBody; font.pixelSize: Config.uiFontSize(12) }
            W.MTextField { id: title; small: true; Layout.fillWidth: true; maximumLength: 64; clearable: true; placeholderText: "如：魏武帝" }
          }

          ColumnLayout {
            Layout.fillWidth: true; spacing: 3
            Text { text: Lua.tr("Headnote"); color: Config.surfaceVarTextColor; font.family: Config.fontBody; font.pixelSize: Config.uiFontSize(12) }
            W.MTextField { id: headnote; small: true; Layout.fillWidth: true; maximumLength: 64; clearable: true; placeholderText: "顶注关键字" }
          }

          ColumnLayout {
            Layout.fillWidth: true; spacing: 3
            Text { text: Lua.tr("Endnote"); color: Config.surfaceVarTextColor; font.family: Config.fontBody; font.pixelSize: Config.uiFontSize(12) }
            W.MTextField { id: endnote; small: true; Layout.fillWidth: true; maximumLength: 64; clearable: true; placeholderText: "尾注关键字" }
          }
        }

        // Expandable Attribute Chips
        ColumnLayout {
          Layout.fillWidth: true
          spacing: 2

          ExpandFilterGroup {
            title: Lua.tr("Kingdom")
            options: root.allKingdoms
            translateOption: true
            selectedList: root.selectedKingdoms
            onToggledOption: opt => root.selectedKingdoms = root.toggleInArray(root.selectedKingdoms, opt)
          }

          ExpandFilterGroup {
            title: Lua.tr("MaxHp")
            options: root.allMaxHps
            selectedList: root.selectedMaxHps
            onToggledOption: opt => root.selectedMaxHps = root.toggleInArray(root.selectedMaxHps, opt)
          }

          ExpandFilterGroup {
            title: Lua.tr("Hp")
            options: root.allHps
            selectedList: root.selectedHps
            onToggledOption: opt => root.selectedHps = root.toggleInArray(root.selectedHps, opt)
          }

          ExpandFilterGroup {
            title: Lua.tr("Gender")
            options: root.allGenders
            translateOption: true
            selectedList: root.selectedGenders
            onToggledOption: opt => root.selectedGenders = root.toggleInArray(root.selectedGenders, opt)
          }

          ExpandFilterGroup {
            title: Lua.tr("Enabled Status")
            options: root.allEnabledStates
            selectedList: root.selectedEnabledStates
            onToggledOption: opt => root.selectedEnabledStates = root.toggleInArray(root.selectedEnabledStates, opt)
          }

          ExpandFilterGroup {
            title: Lua.tr("Skin Status")
            options: root.allSkinStates
            selectedList: root.selectedSkinStates
            onToggledOption: opt => root.selectedSkinStates = root.toggleInArray(root.selectedSkinStates, opt)
          }
        }

        // Bottom 3x2 Grid: Skill & Credits
        GridLayout {
          Layout.fillWidth: true
          columns: 2
          columnSpacing: 10
          rowSpacing: 8

          ColumnLayout {
            Layout.fillWidth: true; spacing: 3
            Text { text: Lua.tr("Skill Name"); color: Config.surfaceVarTextColor; font.family: Config.fontBody; font.pixelSize: Config.uiFontSize(12) }
            W.MTextField { id: skillName; small: true; Layout.fillWidth: true; maximumLength: 64; clearable: true; placeholderText: "按技能名搜索" }
          }

          ColumnLayout {
            Layout.fillWidth: true; spacing: 3
            Text { text: Lua.tr("Skill Description"); color: Config.surfaceVarTextColor; font.family: Config.fontBody; font.pixelSize: Config.uiFontSize(12) }
            W.MTextField { id: skillDesc; small: true; Layout.fillWidth: true; maximumLength: 64; clearable: true; placeholderText: "按描述关键字搜索" }
          }

          ColumnLayout {
            Layout.fillWidth: true; spacing: 3
            Text { text: Lua.tr("Designer"); color: Config.surfaceVarTextColor; font.family: Config.fontBody; font.pixelSize: Config.uiFontSize(12) }
            W.MTextField { id: designer; small: true; Layout.fillWidth: true; maximumLength: 64; clearable: true }
          }

          ColumnLayout {
            Layout.fillWidth: true; spacing: 3
            Text { text: Lua.tr("Voice Actor"); color: Config.surfaceVarTextColor; font.family: Config.fontBody; font.pixelSize: Config.uiFontSize(12) }
            W.MTextField { id: voiceActor; small: true; Layout.fillWidth: true; maximumLength: 64; clearable: true }
          }

          ColumnLayout {
            Layout.fillWidth: true; spacing: 3
            Text { text: Lua.tr("Illustrator"); color: Config.surfaceVarTextColor; font.family: Config.fontBody; font.pixelSize: Config.uiFontSize(12) }
            W.MTextField { id: illustrator; small: true; Layout.fillWidth: true; maximumLength: 64; clearable: true }
          }

          ColumnLayout {
            Layout.fillWidth: true; spacing: 3
            Text { text: Lua.tr("Audio Text"); color: Config.surfaceVarTextColor; font.family: Config.fontBody; font.pixelSize: Config.uiFontSize(12) }
            W.MTextField { id: audioText; small: true; Layout.fillWidth: true; maximumLength: 64; clearable: true }
          }
        }
      }
    }

    Rectangle {
      Layout.fillWidth: true
      height: 1
      color: Config.outlineVariantColor
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 58
      color: Config.footerSurfaceColor

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        spacing: 8

        Item { Layout.fillWidth: true }

        W.MButton {
          implicitWidth: 88
          text: Lua.tr("Clear")
          onClicked: root.finished(false)
        }

        W.MButton {
          variant: "gold"
          implicitWidth: 96
          text: Lua.tr("OK")
          onClicked: root.finished(root.output())
        }
      }
    }
  }

  function output() {
    return {
      name: name.text,
      title: title.text,
      headnote: headnote.text,
      endnote: endnote.text,
      kingdoms: selectedKingdoms.slice(),
      maxHps: selectedMaxHps.slice(),
      hps: selectedHps.slice(),
      genders: selectedGenders.slice(),
      enabledStates: selectedEnabledStates.slice(),
      skinStates: selectedSkinStates.slice(),
      skillName: skillName.text,
      skillDesc: skillDesc.text,
      designer: designer.text,
      voiceActor: voiceActor.text,
      illustrator: illustrator.text,
      audioText: audioText.text,
    };
  }

  Component.onCompleted: {
    const properties = Ltk.getAllProperties();
    allKingdoms = properties.kingdoms || [];
    allMaxHps = properties.maxHps || [];
    allHps = properties.hps || [];
    allEnabledStates = properties.enabledStates || [];
  }
}
