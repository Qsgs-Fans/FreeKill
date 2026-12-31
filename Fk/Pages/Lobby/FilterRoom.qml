// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

Item {
  id: root
  anchors.fill: parent

  signal finished()
  signal finish()

  property var selectedModes: []
  property int fullState: 2        // 0: Full, 1: Not Full, 2: Any
  property int passwordState: 2    // 0: Has Password, 1: No Password, 2: Any

  readonly property int activeConditionCount: {
    let n = 0;
    if (nameField.text.trim() !== "") n++;
    if (idField.text.trim() !== "") n++;
    n += selectedModes.length;
    if (fullState !== 2) n++;
    if (passwordState !== 2) n++;
    return n;
  }

  function loadFromConfig() {
    const f = Config.preferredFilter || { name: "", id: "", modes: [], full: 2, hasPassword: 2 };
    nameField.text = f.name || "";
    idField.text = f.id || "";
    selectedModes = Array.isArray(f.modes) ? f.modes.slice() : [];
    fullState = (f.full === 0 || f.full === 1) ? f.full : 2;
    passwordState = (f.hasPassword === 0 || f.hasPassword === 1) ? f.hasPassword : 2;
  }

  function toggleMode(modeName) {
    const next = selectedModes.slice();
    const idx = next.indexOf(modeName);
    if (idx >= 0) next.splice(idx, 1);
    else next.push(modeName);
    selectedModes = next;
  }

  function clearFilters() {
    Config.preferredFilter = {
      name: "",
      id: "",
      modes: [],
      full: 2,
      hasPassword: 2,
    };
    Config.preferredFilterChanged();
    loadFromConfig();
    if (typeof opTimer !== "undefined" && opTimer) opTimer.start();
    ClientInstance.notifyServer("RefreshRoomList", "");
    root.finished();
    root.finish();
  }

  function applyFilters() {
    const f = Config.preferredFilter;
    f.name = nameField.text.trim();
    f.id = idField.text.trim();
    f.modes = selectedModes.slice();
    f.full = fullState;
    f.hasPassword = passwordState;
    Config.preferredFilterChanged();
    Config.saveConf();

    if (typeof roomModel !== "undefined" && roomModel) {
      for (let i = roomModel.count - 1; i >= 0; i--) {
        const r = roomModel.get(i);
        if ((f.name !== "" && !r.roomName.includes(f.name))
          || (f.id !== "" && !r.roomId.toString().includes(f.id))
          || (f.modes.length > 0 && !f.modes.includes(Lua.tr(r.gameMode)))
          || (f.full !== 2 && (f.full === 0 ? r.playerNum < r.capacity : r.playerNum >= r.capacity))
          || (f.hasPassword !== 2 && (f.hasPassword === 0 ? !r.hasPassword : r.hasPassword))
        ) {
          roomModel.remove(i);
        }
      }
    }
    root.finished();
    root.finish();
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
        spacing: 16

        GridLayout {
          Layout.fillWidth: true
          columns: 2
          columnSpacing: 10
          rowSpacing: 6

          ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            Text {
              text: Lua.tr("Room Name")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              font.weight: Font.Medium
            }
            W.MTextField {
              id: nameField
              Layout.fillWidth: true
              maximumLength: 64
              clearable: true
              placeholderText: "输入关键字"
              onAccepted: root.applyFilters()
            }
          }

          ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            Text {
              text: Lua.tr("Room ID")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(12)
              font.weight: Font.Medium
            }
            W.MTextField {
              id: idField
              Layout.fillWidth: true
              mono: true
              maximumLength: 32
              clearable: true
              placeholderText: "例如 148"
              onAccepted: root.applyFilters()
            }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 10

          W.SectionEyebrow {
            Layout.fillWidth: true
            text: Lua.tr("Game Mode")
            trailingText: root.selectedModes.length > 0
                        ? ("已选 " + root.selectedModes.length + " 项") : "不限模式"
          }

          GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: 6
            rowSpacing: 6

            Repeater {
              model: ListModel { id: gameModeList }
              delegate: W.MChip {
                required property string name
                required property int colSpan
                Layout.fillWidth: true
                Layout.columnSpan: colSpan
                Layout.preferredWidth: colSpan
                Layout.preferredHeight: Math.round(implicitHeight * 2)
                Layout.minimumWidth: 0
                text: name
                checked: root.selectedModes.includes(name)
                onClicked: root.toggleMode(name)
              }
            }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 10

          W.SectionEyebrow {
            Layout.fillWidth: true
            text: "房间状态"
          }

          Flow {
            Layout.fillWidth: true
            spacing: 6

            W.MChip {
              height: Math.round(implicitHeight * 2)
              iconName: "users"
              text: Lua.tr("Full")
              checked: root.fullState === 0
              onClicked: root.fullState = (root.fullState === 0 ? 2 : 0)
            }

            W.MChip {
              height: Math.round(implicitHeight * 2)
              iconName: "users"
              text: Lua.tr("Not Full")
              checked: root.fullState === 1
              onClicked: root.fullState = (root.fullState === 1 ? 2 : 1)
            }

            W.MChip {
              height: Math.round(implicitHeight * 2)
              iconName: "lock"
              text: Lua.tr("Has Password")
              checked: root.passwordState === 0
              onClicked: root.passwordState = (root.passwordState === 0 ? 2 : 0)
            }

            W.MChip {
              height: Math.round(implicitHeight * 2)
              iconName: "lock"
              text: Lua.tr("No Password")
              checked: root.passwordState === 1
              onClicked: root.passwordState = (root.passwordState === 1 ? 2 : 1)
            }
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

        RowLayout {
          spacing: 3
          Text {
            text: "已选"
            color: Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(12)
          }
          Text {
            text: String(root.activeConditionCount)
            color: Config.primaryColor
            font.family: Config.fontMono
            font.pixelSize: Config.uiFontSize(12)
            font.weight: Font.Bold
          }
          Text {
            text: "项条件"
            color: Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(12)
          }
        }

        Item { Layout.fillWidth: true }

        W.MButton {
          text: Lua.tr("Clear")
          onClicked: root.clearFilters()
        }

        W.MButton {
          variant: "gold"
          text: Lua.tr("OK")
          implicitWidth: 92
          onClicked: root.applyFilters()
        }
      }
    }
  }

  Component.onCompleted: {
    const mode_data = Lua.getGameModes().map((d, idx) => {
      const label = String(d.name ?? "");
      const charLen = Array.from(label).length;
      return {
        name: label,
        charLen: charLen,
        colSpan: charLen > 4 ? 2 : 1,
        origIdx: idx,
      };
    });
    mode_data.sort((a, b) => {
      if (a.charLen !== b.charLen) return a.charLen - b.charLen;
      return a.origIdx - b.origIdx;
    });
    mode_data.forEach(d => {
      gameModeList.append({
        name: d.name,
        colSpan: d.colSpan,
      });
    });
    loadFromConfig();
  }
}
