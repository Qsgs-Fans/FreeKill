// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import Fk
import Fk.Widgets as W

RowLayout {
  id: header
  property alias title: heading.text
  property alias placeholder: search.placeholderText
  property alias query: search.text
  signal backRequested()

  Layout.fillWidth: true
  Layout.preferredHeight: Config.touchUi ? Config.touchHeight + 12 : 50
  spacing: 12

  W.MIconButton {
    iconName: "arrowLeft"
    onClicked: header.backRequested()
  }

  Text {
    id: heading
    Layout.fillWidth: true
    Layout.minimumWidth: 0
    elide: Text.ElideRight
    font.family: Config.fontBody
    font.pixelSize: Config.uiFontSize(18)
    font.weight: Font.Bold
    color: Config.surfaceTextColor
  }

  W.MTextField {
    id: search
    Layout.preferredWidth: Math.min(340, header.width * 0.4)
    leadingIcon: "search"
    clearable: true
  }
}
