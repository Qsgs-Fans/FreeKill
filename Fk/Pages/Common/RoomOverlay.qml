import QtQuick
import QtQuick.Controls

import Fk
import Fk.Widgets as W

W.PageBase {
  id: root

  required property var gameContent
  // 窗口改变时实时重算菜单和房间画面，只有开合本身参与动画。
  readonly property real inset: Math.min(16, width * 0.015)
  readonly property real railWidth: Math.max(166, Math.round(width * 0.172))
  readonly property real slotWidth: width - railWidth - 2 * inset - 14
  readonly property real gameScale: Math.max(0, Math.min(slotWidth / Math.max(1, width),
                                                       1 - 116 / Math.max(1, height)))
  readonly property real sceneWidth: width * gameScale
  readonly property real sceneLeft: inset + (slotWidth - sceneWidth) / 2
  readonly property real sceneTop: height * (1 - gameScale) / 2
  property bool overlayOpened: false
  property real menuProgress: overlayOpened ? 1 : 0
  Behavior on menuProgress { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

  Rectangle {
    id: gameContentRect
    // color: "#60ED1E1E"
    color: "transparent"
    visible: root.overlayOpened
    width: root.gameContent.width
    height: root.gameContent.height
    x: root.gameContent.x
    y: root.gameContent.y
    scale: root.gameContent.scale

    W.TapHandler {
      onTapped: root.closeOverlay();
    }
  }

  Button {
    id: menuButton
    visible: !("menuButton" in (root.gameContent?.item ?? {})) && !root.overlayOpened
    anchors.top: parent.top
    anchors.topMargin: 12
    anchors.right: parent.right
    anchors.rightMargin: 12
    text: Lua.tr("Menu")
    onClicked: root.toggleOverlay();
  }

  Shortcut {
    sequence: "Escape"
    onActivated: root.toggleOverlay();
  }

  Connections {
    target: root.gameContent?.item
    // WARNING实在压制不住，忍着吧
    // enabled: "menuButtonClicked" in (root.gameContent?.item ?? {})
    function onMenuButtonClicked() {
      root.toggleOverlay();
    }
  }

  function toggleOverlay() {
    if (root.overlayOpened){
      root.closeOverlay();
    } else {
      root.openOverlay();
    }
  }

  function openOverlay() {
    root.overlayOpened = true;
  }

  function closeOverlay() {
    root.overlayOpened = false;
  }
}
