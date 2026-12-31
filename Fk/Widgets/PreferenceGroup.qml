// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import Fk

ColumnLayout {
  id: root

  property string title
  property string subTitle
  property Component suffixComponent: null

  spacing: 6

  Item {
    id: titleItem
    visible: root.title !== ""
    Layout.fillWidth: true
    Layout.preferredHeight: root.subTitle !== "" ? 38 : 24
    Layout.topMargin: 2

    ColumnLayout {
      anchors.fill: parent
      spacing: 2

      SectionEyebrow {
        Layout.fillWidth: true
        text: root.title
      }

      Text {
        text: root.subTitle
        visible: root.subTitle !== ""
        color: Config.surfaceFaintTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(12)
        Layout.fillWidth: true
        Layout.leftMargin: 11
        elide: Text.ElideRight
      }
    }
  }

  onChildrenChanged: {
    for (let i = 0; i < children.length; i++) {
      if (children[i].Layout !== undefined) {
        children[i].Layout.fillWidth = true;
      }
    }
  }
}
