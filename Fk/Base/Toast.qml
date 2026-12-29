// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Fk

Rectangle {
  color: Config.surfaceColor
  function show(text, duration) {
    message.text = text;
    time = Math.max(duration, 2 * fadeTime);
    animation.start();
  }

  id: root
  property real unit: 1
  property real availableWidth: 1200
  readonly property real paddingWidth: Math.round(28 * unit)
  width: Math.max(paddingWidth + 1, Math.min(availableWidth * 0.88,
      560 * unit, Math.ceil(message.implicitWidth) + paddingWidth))
  height: Math.max(Math.round(38 * unit), message.implicitHeight + Math.round(16 * unit))
  radius: Math.round(8 * unit)

  readonly property real defaultTime: 3000
  property real time: defaultTime
  readonly property real fadeTime: 300
  property alias message: message

  anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
  opacity: 0
  signal finished()

  Text {
    id: message
    width: root.width - root.paddingWidth
    font.pixelSize: Math.round(15 * root.unit)
    wrapMode: Text.Wrap
    maximumLineCount: 3
    elide: Text.ElideRight
    color: Config.inkColor
    anchors.centerIn: parent
  }

  SequentialAnimation {
    id: animation
    running: false

    NumberAnimation {
      target: root
      property: "opacity"
      to: .9
      duration: root.fadeTime
    }

    PauseAnimation {
      duration: root.time - 2 * root.fadeTime
    }

    NumberAnimation {
      target: root
      property: "opacity"
      to: 0
      duration: root.fadeTime
    }

    onRunningChanged: {
      if (!running) {
        root.finished();
      }
    }
  }
}
