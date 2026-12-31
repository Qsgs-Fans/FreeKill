// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import Fk

ActionRow {
  id: root

  implicitHeight: 42

  contentItem: Item {
    RowLayout {
      anchors.centerIn: parent
      spacing: 6

      Text {
        color: root.enabled ? Config.primaryColor : Config.disabledTextColor
        text: root.title
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(14)
        font.weight: Font.DemiBold
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
      }
    }
  }
}
