// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Components.Common
import Fk.Widgets as W

Item {
  id: root

  ListModel { id: generals }
  property int pastNDays: -1
  property var generalFilter: []
  property bool mergeMode: false
  property bool mergeRole: true

  readonly property var filteredGenerals: {
    const q = genSearch.text.trim().toLowerCase();
    const out = [];
    for (let i = 0; i < generals.count; i++) {
      const g = generals.get(i).general;
      if (!q || Lua.tr(g).toLowerCase().includes(q) || g.toLowerCase().includes(q)) {
        out.push(g);
      }
    }
    return out;
  }

  function toggleGeneral(g) {
    const next = generalFilter.slice();
    const idx = next.indexOf(g);
    if (idx >= 0) next.splice(idx, 1);
    else next.push(g);
    generalFilter = next;
    query();
  }

  function query() {
    const addr = ClientInstance.peerAddress().replace(/'/g, "''");
    let sql = `SELECT general, mode, role,
      COUNT(CASE result WHEN 1 THEN 1 END) AS win,
      COUNT(CASE result WHEN 2 THEN 1 END) AS lose,
      COUNT(CASE result WHEN 3 THEN 1 END) AS draw,
      COUNT() AS total,
      ROUND(COUNT(CASE result WHEN 1 THEN 1 END) * 1.0 / COUNT() * 100, 1) AS winRate
      FROM myGameData WHERE pid = ${Self.id} AND server_addr = '${addr}'`;

    if (generalFilter.length !== 0) {
      sql += " AND (" + generalFilter.map(e => `general = '${e.replace(/'/g, "''")}'`).join(" OR ") + ")";
    }

    const groups = [];
    if (!mergeMode) groups.push("mode");
    if (!mergeMode && !mergeRole) groups.push("role");
    if (generalFilter.length > 0) groups.push("general");
    if (groups.length > 0) {
      sql += " GROUP BY " + groups.join(", ");
    }
    sql += " ORDER BY total DESC, id DESC;";

    model.clear();
    const result = Cpp.sqlquery(sql);
    result.forEach(e => {
      if (parseInt(e.total) > 0) model.append(e);
    });
  }

  RowLayout {
    anchors.fill: parent
    spacing: 12

    // Left Statistics Table Card
    Rectangle {
      Layout.fillWidth: true
      Layout.fillHeight: true
      radius: 12
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor
      clip: true

      ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Sticky Table Header
        Rectangle {
          Layout.fillWidth: true
          Layout.preferredHeight: 76
          color: Config.surface2Color

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 8

            Text {
              Layout.preferredWidth: 112
              text: Lua.tr("Game Mode")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: 12
              font.weight: Font.DemiBold
            }

            Text {
              Layout.fillWidth: true
              text: Lua.tr("General")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: 12
              font.weight: Font.DemiBold
            }

            Text {
              Layout.preferredWidth: 60
              text: Lua.tr("role")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: 12
              font.weight: Font.DemiBold
            }

            Text {
              Layout.preferredWidth: 42
              horizontalAlignment: Text.AlignRight
              text: "胜"
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: 12
              font.weight: Font.DemiBold
            }

            Text {
              Layout.preferredWidth: 42
              horizontalAlignment: Text.AlignRight
              text: "负"
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: 12
              font.weight: Font.DemiBold
            }

            Text {
              Layout.preferredWidth: 46
              horizontalAlignment: Text.AlignRight
              text: Lua.tr("Total")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: 12
              font.weight: Font.DemiBold
            }

            Text {
              Layout.preferredWidth: 114
              horizontalAlignment: Text.AlignRight
              text: Lua.tr("Win Rate")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: 12
              font.weight: Font.DemiBold
            }
          }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Config.outlineVariantColor
        }

        ListView {
          id: resultList
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          ScrollBar.vertical: W.CommonScrollBar {}
          model: ListModel { id: model }

          Text {
            anchors.centerIn: parent
            visible: model.count === 0
            text: "暂无符合筛选条件的统计数据"
            color: Config.surfaceFaintTextColor
            font.family: Config.fontBody
            font.pixelSize: 13
          }

          delegate: Item {
            id: statRow
            required property string general
            required property string mode
            required property string role
            required property string win
            required property string lose
            required property string draw
            required property string total
            required property string winRate

            width: resultList.width
            height: 80

            readonly property real rateNum: parseFloat(winRate) || 0

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 14
              anchors.rightMargin: 14
              spacing: 8

              Text {
                Layout.preferredWidth: 112
                text: root.mergeMode ? "全部模式" : Lua.tr(statRow.mode)
                color: Config.surfaceTextColor
                font.family: Config.fontBody
                font.pixelSize: 13
                font.weight: Font.Medium
                elide: Text.ElideRight
              }

              RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Avatar {
                  visible: root.generalFilter.length > 0
                  Layout.preferredWidth: 52
                  Layout.preferredHeight: 52
                  general: root.generalFilter.length > 0 ? statRow.general : "diaochan"
                }

                Text {
                  Layout.fillWidth: true
                  text: root.generalFilter.length === 0 ? "全部武将" : Lua.tr(statRow.general)
                  color: root.generalFilter.length === 0 ? Config.surfaceFaintTextColor : Config.primaryColor
                  font.family: Config.fontBody
                  font.pixelSize: 13
                  font.weight: root.generalFilter.length === 0 ? Font.Normal : Font.DemiBold
                  elide: Text.ElideRight
                }
              }

              Text {
                Layout.preferredWidth: 60
                text: (root.mergeMode || root.mergeRole) ? "—" : Lua.tr(statRow.role)
                color: Config.surfaceVarTextColor
                font.family: Config.fontBody
                font.pixelSize: 13
                elide: Text.ElideRight
              }

              Text {
                Layout.preferredWidth: 42
                horizontalAlignment: Text.AlignRight
                text: statRow.win
                color: Config.successColor
                font.family: Config.fontMono
                font.pixelSize: 13
                font.weight: Font.DemiBold
              }

              Text {
                Layout.preferredWidth: 42
                horizontalAlignment: Text.AlignRight
                text: statRow.lose
                color: Config.surfaceVarTextColor
                font.family: Config.fontMono
                font.pixelSize: 13
              }

              Text {
                Layout.preferredWidth: 46
                horizontalAlignment: Text.AlignRight
                text: statRow.total
                color: Config.surfaceTextColor
                font.family: Config.fontMono
                font.pixelSize: 13
                font.weight: Font.DemiBold
              }

              RowLayout {
                Layout.preferredWidth: 114
                spacing: 6

                Rectangle {
                  Layout.fillWidth: true
                  height: 8
                  radius: 4
                  color: Qt.alpha(Config.surfaceTextColor, 0.10)

                  Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, statRow.rateNum / 100))
                    height: parent.height
                    radius: 4
                    color: Config.primaryColor
                  }
                }

                Text {
                  Layout.preferredWidth: 46
                  horizontalAlignment: Text.AlignRight
                  text: statRow.winRate + "%"
                  color: Config.primaryColor
                  font.family: Config.fontMono
                  font.pixelSize: 12
                  font.weight: Font.DemiBold
                }
              }
            }

            Rectangle {
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.bottom: parent.bottom
              anchors.leftMargin: 14
              anchors.rightMargin: 14
              height: 1
              color: Config.outlineVariantColor
            }
          }
        }
      }
    }

    // Right 276px Filter & Grouping Card
    Rectangle {
      id: operatePanel
      Layout.preferredWidth: 276
      Layout.fillHeight: true
      radius: 12
      color: Config.surfaceColor
      border.width: 1
      border.color: Config.outlineVariantColor

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        W.SectionEyebrow {
          Layout.fillWidth: true
          Layout.preferredHeight: Math.round(implicitHeight * 2)
          text: "分组维度"
        }

        RowLayout {
          Layout.fillWidth: true
          Layout.preferredHeight: Math.round(implicitHeight * 2)
          Text {
            Layout.fillWidth: true
            text: Lua.tr("Merge Modes")
            color: Config.surfaceTextColor
            font.family: Config.fontBody
            font.pixelSize: 13
          }
          W.MSwitch {
            checked: root.mergeMode
            onToggled: {
              root.mergeMode = checked;
              root.query();
            }
          }
        }

        RowLayout {
          Layout.fillWidth: true
          Layout.preferredHeight: Math.round(implicitHeight * 2)
          enabled: !root.mergeMode
          Text {
            Layout.fillWidth: true
            text: Lua.tr("Merge Roles")
            color: parent.enabled ? Config.surfaceTextColor : Config.disabledTextColor
            font.family: Config.fontBody
            font.pixelSize: 13
          }
          W.MSwitch {
            checked: root.mergeRole
            onToggled: {
              root.mergeRole = checked;
              root.query();
            }
          }
        }

        W.SectionEyebrow {
          Layout.fillWidth: true
          Layout.preferredHeight: Math.round(implicitHeight * 2)
          text: "筛选出战武将"
          trailingText: root.generalFilter.length > 0 ? ("已选 " + root.generalFilter.length) : "全部"
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: 6

          W.MTextField {
            id: genSearch
            small: true
            leadingIcon: "search"
            clearable: true
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(implicitHeight * 2)
            placeholderText: "搜索已玩武将"
          }

          W.MButton {
            visible: root.generalFilter.length > 0
            size: "xs"
            Layout.preferredHeight: Math.round(implicitHeight * 2)
            text: "清空"
            onClicked: {
              root.generalFilter = [];
              root.query();
            }
          }
        }

        ListView {
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          spacing: 4
          model: root.filteredGenerals
          ScrollBar.vertical: W.CommonScrollBar {}

          delegate: Rectangle {
            id: genChip
            required property string modelData
            width: ListView.view.width - 6
            height: 60
            radius: 7
            readonly property bool checked: root.generalFilter.includes(modelData)
            color: checked ? Config.primaryContainerColor
                 : (gHover.hovered ? Config.surface2Color : "transparent")

            HoverHandler { id: gHover }
            W.TapHandler { onTapped: root.toggleGeneral(genChip.modelData) }

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 8
              anchors.rightMargin: 8
              spacing: 8

              Rectangle {
                width: 15
                height: 15
                radius: 4
                color: genChip.checked ? Config.primaryColor : Config.surfaceColor
                border.width: 1
                border.color: genChip.checked ? Config.primaryColor : Config.outlineColor

                W.UiIcon {
                  visible: genChip.checked
                  anchors.centerIn: parent
                  name: "check"
                  size: 10
                  strokeWidth: 2.6
                  iconColor: Config.primaryTextColor
                }
              }

              Text {
                Layout.fillWidth: true
                text: {
                  const prefix = genChip.modelData.split("__")[0];
                  let n = Lua.tr(genChip.modelData);
                  if (prefix !== genChip.modelData) n += " (" + Lua.tr(prefix) + ")";
                  return n;
                }
                color: genChip.checked ? Config.primaryContainerTextColor : Config.surfaceTextColor
                font.family: Config.fontBody
                font.pixelSize: 12
                font.weight: genChip.checked ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
              }
            }
          }
        }
      }
    }
  }

  Component.onCompleted: {
    const addr = ClientInstance.peerAddress().replace(/'/g, "''");
    Cpp.sqlquery(`SELECT general FROM myGameData WHERE pid = ${Self.id} AND
      server_addr = '${addr}' GROUP BY general ORDER BY id;`)
      .forEach(e => {
        if (e.general) generals.append({ general: e.general });
      });
    query();
  }
}
