// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Fk

Item {
  id: root
  anchors.fill: parent
  property point start: Qt.point(0, 0)
  property point end: Qt.point(0, 0)
  property alias running: pointToAnimation.running

  signal finished()

  Image {
    id: egg
    source: SkinBank.pixAnimDir + "/flower/egg"
    property real flight: 0
    x: start.x + (end.x - start.x) * flight - width / 2
    y: start.y + (end.y - start.y) * flight - height / 2
    scale: 0.7
    rotation: Math.atan(Math.abs(end.y - start.y) / Math.abs(end.x - start.x))
      / Math.PI * 180 + 90 * (end.x > start.x ? 1 : -1)
  }

  Image {
    id: whip
    x: end.x - width / 2
    y: end.y - height / 2
    property int idx: 1
    opacity: 0
    scale: 0.7
    source: SkinBank.pixAnimDir + "/flower/egg" + idx
  }

  Image {
    id: star
    property point offset: Qt.point(-25, -35)
    x: end.x + offset.x
    y: end.y + offset.y
    opacity: 0
    source: SkinBank.pixAnimDir + "/flower/star"
    scale: 0.7
  }

  SequentialAnimation {
    id: pointToAnimation
    running: false
    ScriptAction {
      script: Backend.playSound("./audio/system/fly" +
                                (Math.floor(Math.random() * 2) + 1));
    }

    ParallelAnimation {
      PropertyAnimation {
        target: egg
        property: "scale"
        to: 0.5
        duration: 360
      }

      NumberAnimation {
        target: egg
        property: "flight"
        from: 0
        to: 1
        duration: 360
      }

      SequentialAnimation {
        PauseAnimation { duration: 300 }
        PropertyAnimation {
          target: egg
          property: "opacity"
          to: 0
          duration: 60
        }
      }
    }

    ScriptAction {
      script: Backend.playSound("./audio/system/flower" +
                                (Math.floor(Math.random() * 2) + 1));
    }

    ParallelAnimation {
      SequentialAnimation {
        SequentialAnimation {
          PauseAnimation { duration: 180 }
          ScriptAction { script: whip.idx++; }
          loops: 2
        }

        SequentialAnimation {
          PropertyAnimation {
            target: star
            property: "opacity"
            to: 1
            duration: 100
          }

          PauseAnimation { duration: 100 }

          PropertyAnimation {
            target: star
            property: "opacity"
            to: 0
            duration: 100
          }

          ScriptAction {
            script: star.offset = Qt.point(-10, -20)
          }
        }

        SequentialAnimation {
          PropertyAnimation {
            target: star
            property: "opacity"
            to: 1
            duration: 100
          }

          PauseAnimation { duration: 100 }

          PropertyAnimation {
            target: star
            property: "opacity"
            to: 0
            duration: 100
          }
        }
      }

      SequentialAnimation {
        PropertyAnimation {
          target: whip
          property: "opacity"
          to: 1
          duration: 100
        }

        PauseAnimation { duration: 1100 }

        PropertyAnimation {
          target: whip
          property: "opacity"
          to: 0
          duration: 100
        }
      }
    }

    onStopped: {
      root.visible = false;
      root.finished();
    }
  }
}
