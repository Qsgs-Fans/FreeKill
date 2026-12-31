import QtQuick

import Fk
import Fk.Components.GameCommon
import LunarLtk.Components.Photo

BasicItem {
  id: root
  width: childrenRect.width
  height: childrenRect.height

  property string general: ""
  property string skinName: ""
  property alias text: skinName.text
  readonly property real oversample: Qt.platform.os === "android" ? 1.5 : 2.0

  // 皮肤选择框与武将皮肤一览使用离屏 layer 直接绘制，保证骨骼预览可见；
  // 局内 PhotoBase 仍使用原有 SkinMedia，不在展示组件里混用两条路径。
  SkinArea {
    id: skinImg
    general: root.general
    skinName: root.skinName
    anchors.centerIn: border
    width: 114
    height: 164
    layer.enabled: true
    layer.smooth: true
    layer.textureSize: Qt.size(
      Math.max(1, Math.round(width * root.oversample)),
      Math.max(1, Math.round(height * root.oversample))
    )
  }

  Rectangle {
    id: border
    width: 120
    height: 170
    color: "transparent"
    border.width: 3
    border.color: "black"
  }

  Text {
    id: skinName
    text: ""
    font.pixelSize: 15
    font.family: "LiSu"
    font.bold: true
    anchors.bottom: skinImg.top
    anchors.horizontalCenter: skinImg.horizontalCenter
    color: "white"
    style: Text.Outline
  }

  Image {
    id: chosen
    visible: root.selected
    source: Cpp.path + "/image/card/chosen.png"
    anchors.centerIn: skinImg
    scale: 1.25
  }

  HoverHandler {
    id: hover
    enabled: root.selectable
    cursorShape: Qt.PointingHandCursor
  }

}
