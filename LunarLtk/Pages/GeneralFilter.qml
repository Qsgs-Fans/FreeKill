// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import LunarLtk

Flickable {
  id: root
  height: parent.height - 32
  width: parent.width - 32
  x: 8
  y: 8
  //anchors.fill: parent
  //anchors.margins: 8
  clip: true
  contentWidth: layout.width
  contentHeight: layout.height
  ScrollBar.vertical: ScrollBar {}
  // ScrollBar.horizontal: ScrollBar {}

  signal finished(var data)

  ColumnLayout {
    id: layout
    anchors.top: parent.top

    Item { Layout.fillHeight: true }

    // extension, package, kingdom, subkingdom, hp,
    // maxHp, mainMaxHpAdjustedValue, deputyMaxHpAdjustedValue,
    // gender, shield, hidden, skill, companions

    //GridLayout {
    //columns: 2

    GridLayout {
      columns: 4

      // name
      RowLayout {
        anchors.rightMargin: 8
        spacing: 8
        Text {
          color: Config.inkColor
          text: Lua.tr("Name")
          font.bold: true
          font.pixelSize: Config.uiFontSize(14)
        }
        TextField {
          id: name
          maximumLength: 64
          font.pixelSize: Config.uiFontSize(18)
          Layout.rightMargin: 16
          Layout.fillWidth: true
          text: Config.preferredFilter.name
        }
      }

      // title
      RowLayout {
        anchors.rightMargin: 8
        spacing: 8
        Text {
          color: Config.inkColor
          text: Lua.tr("Title")
          font.bold: true
          font.pixelSize: Config.uiFontSize(14)
        }
        TextField {
          id: title
          maximumLength: 64
          font.pixelSize: Config.uiFontSize(18)
          Layout.rightMargin: 16
          Layout.fillWidth: true
          text: Config.preferredFilter.id
        }
      }

      // headnote
      RowLayout {
        anchors.rightMargin: 8
        spacing: 8
        Text {
          color: Config.inkColor
          text: Lua.tr("Headnote")
          font.bold: true
          font.pixelSize: Config.uiFontSize(14)
        }
        TextField {
          id: headnote
          maximumLength: 64
          font.pixelSize: Config.uiFontSize(18)
          Layout.rightMargin: 16
          Layout.fillWidth: true
          text: Config.preferredFilter.id
        }
      }

      // endnote
      RowLayout {
        anchors.rightMargin: 8
        spacing: 8
        Text {
          color: Config.inkColor
          text: Lua.tr("Endnote")
          font.bold: true
          font.pixelSize: Config.uiFontSize(14)
        }
        TextField {
          id: endnote
          maximumLength: 64
          font.pixelSize: Config.uiFontSize(18)
          Layout.rightMargin: 16
          Layout.fillWidth: true
          text: Config.preferredFilter.id
        }
      }
    }

    // kingdom
    Column {
      id: kingdomColumn
      property bool kingdomShown: false
      ButtonGroup {
        id: childKingdom
        exclusive: false
        checkState: parentKingdomBox.checkState
      }

      RowLayout {
        spacing: 8
        height: kingdomColumn.kingdomShown ? 32 : 36
        CheckBox {
          id: parentKingdomBox
          text: Lua.tr("Kingdom")
          font.bold: true
          checkState: childKingdom.checkState
          Layout.minimumWidth: 100
        }
        ToolButton {
          text: (kingdomColumn.kingdomShown ? "➖" : "➕")
          onClicked: {
            kingdomColumn.kingdomShown = !kingdomColumn.kingdomShown
          }
          background: Rectangle {
            color: Config.selectedColor
            implicitWidth: 20
            implicitHeight: 20

            visible: parent.down || parent.checked || parent.highlighted || parent.visualFocus
              || (parent.enabled && parent.hovered)
          }
        }
      }

      GridLayout {
        columns: 10
        height: parent.kingdomShown ? kingdomStates.contentHeight : 0
        visible: parent.kingdomShown

        Repeater {
          id: kingdomStates

          CheckBox {
            text: Lua.tr(modelData)
            leftPadding: indicator.width
            ButtonGroup.group: childKingdom
          }
        }
      }
    }

    // maxHp
    Column {
      id: maxHpColumn
      property bool maxHpShown: false
      ButtonGroup {
        id: childMaxHp
        exclusive: false
        checkState: parentMaxHpBox.checkState
      }

      RowLayout {
        spacing: 8
        height: maxHpColumn.maxHpShown ? 32 : 36
        CheckBox {
          id: parentMaxHpBox
          text: Lua.tr("MaxHp")
          font.bold: true
          checkState: childMaxHp.checkState
          Layout.minimumWidth: 100
        }
        ToolButton {
          text: (maxHpColumn.maxHpShown ? "➖" : "➕")
          onClicked: {
            maxHpColumn.maxHpShown = !maxHpColumn.maxHpShown
          }
          background: Rectangle {
            color: Config.selectedColor
            implicitWidth: 20
            implicitHeight: 20

            visible: parent.down || parent.checked || parent.highlighted || parent.visualFocus
              || (parent.enabled && parent.hovered)
          }
        }
      }

      GridLayout {
        columns: 10
        height: parent.maxHpShown ? maxHpStates.contentHeigh : 0
        visible: parent.maxHpShown

        Repeater {
          id: maxHpStates

          CheckBox {
            text: modelData
            leftPadding: indicator.width
            ButtonGroup.group: childMaxHp
          }
        }
      }
    }

    // hp
    Column {
      id: hpColumn
      property bool hpShown: false
      ButtonGroup {
        id: childHp
        exclusive: false
        checkState: parentHpBox.checkState
      }

      RowLayout {
        spacing: 8
        height: hpColumn.hpShown ? 32 : 36
        CheckBox {
          id: parentHpBox
          text: Lua.tr("Hp")
          font.bold: true
          checkState: childHp.checkState
          Layout.minimumWidth: 100
        }
        ToolButton {
          text: (hpColumn.hpShown ? "➖" : "➕")
          onClicked: {
            hpColumn.hpShown = !hpColumn.hpShown
          }
          background: Rectangle {
            color: Config.selectedColor
            implicitWidth: 20
            implicitHeight: 20

            visible: parent.down || parent.checked || parent.highlighted || parent.visualFocus
              || (parent.enabled && parent.hovered)
          }
        }
      }

      GridLayout {
        columns: 10
        height: parent.hpShown ? hpStates.contentHeigh : 0
        visible: parent.hpShown

        Repeater {
          id: hpStates

          CheckBox {
            text: modelData
            leftPadding: indicator.width
            ButtonGroup.group: childHp
          }
        }
      }
    }

    // gender
    Column {
      id: genderColumn
      property bool genderShown: false
      ButtonGroup {
        id: childGender
        exclusive: false
        checkState: parentGenderBox.checkState
      }

      RowLayout {
        spacing: 8
        height: genderColumn.genderShown ? 32 : 36
        CheckBox {
          id: parentGenderBox
          text: Lua.tr("Gender")
          font.bold: true
          checkState: childGender.checkState
          Layout.minimumWidth: 100
        }
        ToolButton {
          text: (genderColumn.genderShown ? "➖" : "➕")
          onClicked: {
            genderColumn.genderShown = !genderColumn.genderShown
          }
          background: Rectangle {
            color: Config.selectedColor
            implicitWidth: 20
            implicitHeight: 20

            visible: parent.down || parent.checked || parent.highlighted || parent.visualFocus
              || (parent.enabled && parent.hovered)
          }
        }
      }

      GridLayout {
        columns: 6
        height: parent.genderShown ? gendersStates.contentHeigh : 0
        visible: parent.genderShown

        Repeater {
          id: gendersStates
          model: ["male", "female", "bigender", "agender"]

          CheckBox {
            text: Lua.tr(modelData)
            leftPadding: indicator.width
            ButtonGroup.group: childGender
          }
        }
      }
    }

    // enabledStatus
    Column {
      id: enabledColumn
      property bool enabledShown: false
      ButtonGroup {
        id: childEnabled
        exclusive: false
        checkState: parentEnabledBox.checkState
      }

      RowLayout {
        spacing: 8
        height: enabledColumn.enabledShown ? 32 : 36
        CheckBox {
          id: parentEnabledBox
          text: Lua.tr("Enabled Status")
          font.bold: true
          checkState: childEnabled.checkState
          Layout.minimumWidth: 100
        }
        ToolButton {
          text: (enabledColumn.enabledShown ? "➖" : "➕")
          onClicked: {
            enabledColumn.enabledShown = !enabledColumn.enabledShown
          }
          background: Rectangle {
            color: Config.selectedColor
            implicitWidth: 20
            implicitHeight: 20

            visible: parent.down || parent.checked || parent.highlighted || parent.visualFocus
              || (parent.enabled && parent.hovered)
          }
        }
      }

      GridLayout {
        columns: 6
        height: parent.enabledShown ? enabledStates.contentHeigh : 0
        visible: parent.enabledShown

        Repeater {
          id: enabledStates

          CheckBox {
            text: modelData
            leftPadding: indicator.width
            ButtonGroup.group: childEnabled
          }
        }
      }
    }

    // skinStatus
    Column {
      id: skinColumn
      property bool skinShown: false
      ButtonGroup {
        id: childSkin
        exclusive: false
        checkState: parentSkinBox.checkState
      }

      RowLayout {
        spacing: 8
        height: skinColumn.skinShown ? 32 : 36
        CheckBox {
          id: parentSkinBox
          text: Lua.tr("Skin Status")
          font.bold: true
          checkState: childSkin.checkState
          Layout.minimumWidth: 100
        }
        ToolButton {
          text: (skinColumn.skinShown ? "➖" : "➕")
          onClicked: {
            skinColumn.skinShown = !skinColumn.skinShown
          }
          background: Rectangle {
            color: Config.selectedColor
            implicitWidth: 20
            implicitHeight: 20

            visible: parent.down || parent.checked || parent.highlighted || parent.visualFocus
              || (parent.enabled && parent.hovered)
          }
        }
      }

      GridLayout {
        columns: 6
        height: parent.skinShown ? skinStates.contentHeigh : 0
        visible: parent.skinShown

        Repeater {
          id: skinStates

          CheckBox {
            text: modelData
            leftPadding: indicator.width
            ButtonGroup.group: childSkin
          }
        }
      }
    }

    GridLayout {
      anchors.topMargin: 8
      columns: 2

      // skillName
      RowLayout {
        anchors.rightMargin: 8
        spacing: 16
        Text {
          color: Config.inkColor
          text: Lua.tr("Skill Name")
          font.bold: true
          font.pixelSize: Config.uiFontSize(14)
        }
        TextField {
          id: skillName
          maximumLength: 64
          font.pixelSize: Config.uiFontSize(18)
          Layout.rightMargin: 16
          Layout.fillWidth: true
          text: Config.preferredFilter.name
        }
      }

      // skillDesc
      RowLayout {
        anchors.rightMargin: 8
        spacing: 16
        Text {
          color: Config.inkColor
          text: Lua.tr("Skill Description")
          font.bold: true
          font.pixelSize: Config.uiFontSize(14)
        }
        TextField {
          id: skillDesc
          maximumLength: 64
          font.pixelSize: Config.uiFontSize(18)
          Layout.rightMargin: 16
          Layout.fillWidth: true
          text: Config.preferredFilter.id
        }
      }
    }
    // information
    GridLayout {
      columns: 4

      // designer
      RowLayout {
        anchors.rightMargin: 8
        spacing: 8
        Text {
          color: Config.inkColor
          text: Lua.tr("Designer")
          font.bold: true
          font.pixelSize: Config.uiFontSize(14)
        }
        TextField {
          id: designer
          maximumLength: 64
          font.pixelSize: Config.uiFontSize(18)
          Layout.rightMargin: 16
          Layout.fillWidth: true
          text: Config.preferredFilter.name
        }
      }

      // voice actor
      RowLayout {
        anchors.rightMargin: 8
        spacing: 8
        Text {
          color: Config.inkColor
          text: Lua.tr("Voice Actor")
          font.bold: true
          font.pixelSize: Config.uiFontSize(14)
        }
        TextField {
          id: voiceActor
          maximumLength: 64
          font.pixelSize: Config.uiFontSize(18)
          Layout.rightMargin: 16
          Layout.fillWidth: true
          text: Config.preferredFilter.name
        }
      }

      // illustrator
      RowLayout {
        anchors.rightMargin: 8
        spacing: 8
        Text {
          color: Config.inkColor
          text: Lua.tr("Illustrator")
          font.bold: true
          font.pixelSize: Config.uiFontSize(14)
        }
        TextField {
          id: illustrator
          maximumLength: 64
          font.pixelSize: Config.uiFontSize(18)
          Layout.rightMargin: 16
          Layout.fillWidth: true
          text: Config.preferredFilter.name
        }
      }

      // audioText
      RowLayout {
        anchors.rightMargin: 8
        spacing: 8
        Text {
          color: Config.inkColor
          text: Lua.tr("Audio Text")
          font.bold: true
          font.pixelSize: Config.uiFontSize(14)
        }
        TextField {
          id: audioText
          maximumLength: 64
          font.pixelSize: Config.uiFontSize(18)
          Layout.rightMargin: 16
          Layout.fillWidth: true
          text: Config.preferredFilter.id
        }
      }
    }

    RowLayout {
      Layout.alignment: Qt.AlignRight
      anchors.rightMargin: 8
      // spacing: 64
      // Layout.fillWidth: true

      Button {
        text: Lua.tr("Clear")
        onClicked: {
          root.finished(false);
        }
      }

      Button {
        text: Lua.tr("OK")
        onClicked: {
          root.finished(output());
        }
      }
    }

    Component.onCompleted: {
      const properties = Ltk.getAllProperties();
      kingdomStates.model = properties.kingdoms;
      maxHpStates.model = properties.maxHps;
      hpStates.model = properties.hps;
      //shieldStates.model = properties.shields;
      enabledStates.model = properties.enabledStates;
      skinStates.model = [Lua.tr("Available"), Lua.tr("Unavailable")];
    }
  }

  function getCheck(box, states) {
    let ret = [];
    if (box.checkState === Qt.PartiallyChecked) {
      for (let index = 0; index < states.count; index++) {
        var tCheckBox = states.itemAt(index)
        if (tCheckBox.checked) {ret.push(tCheckBox.text)}
      }
    }
    return ret;
  }

  function output() {
    let f = {};
    // name
    f.name = name.text;
    // title
    f.title = title.text;
    // headnote
    f.headnote = headnote.text;
    // endnote
    f.endnote = endnote.text;
    // kingdom
    f.kingdoms = getCheck(parentKingdomBox, kingdomStates);
    // maxHp
    f.maxHps = getCheck(parentMaxHpBox, maxHpStates);
    // hp
    f.hps = getCheck(parentHpBox, hpStates);
    // shield
    // f.shield = getCheck(parentShieldBox, shieldStates);
    // gender
    f.genders = getCheck(parentGenderBox, gendersStates);
    // enabledStatus
    f.enabledStates = getCheck(parentEnabledBox, enabledStates);
    // skinStatus
    f.skinStates = getCheck(parentSkinBox, skinStates);
    // skillName
    f.skillName = skillName.text;
    // skillDesc
    f.skillDesc = skillDesc.text;
    // designer
    f.designer = designer.text;
    // voiceActor
    f.voiceActor = voiceActor.text;
    // illustrator
    f.illustrator = illustrator.text;
    // audioText
    f.audioText = audioText.text;
    return f;
  }
}
