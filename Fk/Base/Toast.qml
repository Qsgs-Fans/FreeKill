// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Fk
import Fk.Widgets as W

Rectangle {
  id: root
  // 旧扩展按 message.width 反推 Toast 宽度，默认保留该用法。
  property bool classicStyle: true
  property real unit: 1
  property real availableWidth: 1200
  readonly property real paddingWidth: Math.round(51 * unit)
  width: classicStyle ? message.implicitWidth + Math.round(40 * unit)
       : Math.max(paddingWidth + 1, Math.min(availableWidth * 0.88,
           560 * unit, Math.ceil(message.implicitWidth) + paddingWidth))
  height: classicStyle ? message.implicitHeight + Math.round(20 * unit)
        : Math.max(Math.round(38 * unit), message.implicitHeight + Math.round(16 * unit))
  radius: classicStyle ? Math.round(16 * unit) : Math.round(8 * unit)

  readonly property real defaultTime: classicStyle ? 3000 : 2800
  property real time: defaultTime
  readonly property real fadeTime: classicStyle ? 300 : 200
  property alias message: message

  color: classicStyle ? "white" : Config.inverseSurfaceColor
  border.width: classicStyle ? 0 : 1
  border.color: Qt.alpha("#FFFFFF", 0.12)
  anchors.horizontalCenter: parent != null ? parent.horizontalCenter : undefined
  opacity: 0

  signal finished()

  function show(text, duration) {
    message.text = text;
    time = Math.max(duration || defaultTime, 2 * fadeTime + (classicStyle ? 0 : 400));
    animation.restart();
  }

  W.UiIcon {
    id: checkIcon
    visible: !root.classicStyle
    name: "check"
    size: Math.round(15 * root.unit)
    strokeWidth: 2.2
    iconColor: Config.darkMode ? Config.themeRow[1] : "#F3CC81"
    anchors.left: parent.left
    anchors.leftMargin: Math.round(14 * root.unit)
    anchors.verticalCenter: parent.verticalCenter
  }

  Text {
    id: message
    width: root.classicStyle ? implicitWidth : (root.width - root.paddingWidth)
    x: root.classicStyle ? (root.width - width) / 2
     : (checkIcon.x + checkIcon.width + Math.round(8 * root.unit))
    font.pixelSize: Math.round((root.classicStyle ? 12 : 15) * root.unit)
    horizontalAlignment: root.classicStyle ? Text.AlignHCenter : Text.AlignLeft
    wrapMode: root.classicStyle ? Text.NoWrap : Text.Wrap
    maximumLineCount: root.classicStyle ? 2147483647 : 3
    elide: root.classicStyle ? Text.ElideNone : Text.ElideRight
    color: root.classicStyle ? "#000000" : Config.inverseOnSurfaceColor
    font.family: root.classicStyle ? Qt.application.font.family : Config.fontBody
    font.weight: root.classicStyle ? Font.Normal : Font.Medium
    anchors.verticalCenter: parent.verticalCenter
  }

  SequentialAnimation {
    id: animation
    running: false

    ParallelAnimation {
      NumberAnimation {
        target: root
        property: "opacity"
        from: 0
        to: root.classicStyle ? 0.9 : 0.96
        duration: root.fadeTime
        easing.type: root.classicStyle ? Easing.Linear : Easing.OutCubic
      }
    }

    PauseAnimation {
      duration: Math.max(300, root.time - 2 * root.fadeTime)
    }

    NumberAnimation {
      target: root
      property: "opacity"
      to: 0
      duration: root.fadeTime
      easing.type: Easing.InQuad
    }

    onRunningChanged: {
      if (!running) root.finished();
    }
  }
}
