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
    Layout.preferredWidth: 510
    elide: Text.ElideRight
    font.family: Config.fontBody
    font.pixelSize: Config.uiFontSize(18)
    font.weight: Font.Bold
    color: Config.surfaceTextColor
  }

  W.MTextField {
    id: search
    // 用布局权重分配剩余宽度，避免搜索框尺寸反过来改变顶栏宽度。
    Layout.fillWidth: true
    Layout.minimumWidth: 100
    Layout.preferredWidth: 340
    Layout.maximumWidth: 340
    leadingIcon: "search"
    clearable: true
  }
}
