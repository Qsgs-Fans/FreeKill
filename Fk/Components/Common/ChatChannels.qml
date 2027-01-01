// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import Fk
import Fk.Widgets as W

Rectangle {
  id: root
  required property string localLabel
  property bool globalSelected: false
  property bool localUnread: false
  visible: GlobalChat.available
  implicitWidth: Config.touchUi ? 154 : 126
  implicitHeight: Config.touchUi ? Config.touchHeight : 34
  radius: 10
  color: Config.surface2Color
  border.color: Config.outlineVariantColor
  onVisibleChanged: if (!GlobalChat.available) globalSelected = false

  RowLayout {
    anchors.fill: parent
    anchors.margins: 3
    spacing: 2
    Repeater {
      model: [root.localLabel, "全服"]
      W.MButton {
        required property int index
        required property string modelData
        readonly property bool selected: root.globalSelected === (index === 1)
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        horizontalPadding: 3
        size: "sm"
        text: modelData
        variant: selected ? "tonal" : "ghost"
        showDot: !selected && (index === 1 ? GlobalChat.unread : root.localUnread)
        onClicked: root.globalSelected = index === 1
      }
    }
  }
}
