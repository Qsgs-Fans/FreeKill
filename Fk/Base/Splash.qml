// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import Fk
import Fk.Widgets as W

Item {
  id: splash
  z: 100
  focus: true

  property bool loading: true
  property alias animationRunning: animation.running
  property bool clickable: false

  signal disappearing
  signal disappeared

  W.SceneCanvas {
    anchors.fill: parent
  }

  Timer {
    interval: 650
    repeat: false
    running: true
    onTriggered: splash.clickable = true
  }

  ColumnLayout {
    id: lockupCol
    anchors.centerIn: parent
    anchors.verticalCenterOffset: -14
    spacing: 18
    opacity: 0

    RowLayout {
      Layout.alignment: Qt.AlignHCenter
      spacing: 20

      Image {
        Layout.preferredWidth: 120
        Layout.preferredHeight: 120
        source: Cpp.path + "/image/icon.png"
        fillMode: Image.PreserveAspectFit
        mipmap: true
      }

      Text {
        text: "新月杀"
        color: Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: 54
        font.weight: Font.Bold
        font.letterSpacing: 4
      }
    }

    RowLayout {
      Layout.alignment: Qt.AlignHCenter
      spacing: 10

      Text {
        text: "自由"
        color: Config.primaryColor
        font.family: Config.fontBody
        font.pixelSize: 14
        font.weight: Font.Medium
        font.letterSpacing: 4
      }
      Text {
        text: "·"
        color: Config.surfaceFaintTextColor
        font.family: Config.fontBody
        font.pixelSize: 14
      }
      Text {
        text: "开放"
        color: Config.primaryColor
        font.family: Config.fontBody
        font.pixelSize: 14
        font.weight: Font.Medium
        font.letterSpacing: 4
      }
      Text {
        text: "·"
        color: Config.surfaceFaintTextColor
        font.family: Config.fontBody
        font.pixelSize: 14
      }
      Text {
        text: "可拓展"
        color: Config.primaryColor
        font.family: Config.fontBody
        font.pixelSize: 14
        font.weight: Font.Medium
        font.letterSpacing: 4
      }
    }
  }

  Text {
    id: pressHint
    text: qsTr("Press Any Key...")
    color: Config.surfaceFaintTextColor
    font.family: Config.fontBody
    font.pixelSize: 13
    font.letterSpacing: 1
    opacity: 0
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 52

    SequentialAnimation on opacity {
      id: breatheAni
      running: false
      loops: Animation.Infinite
      NumberAnimation { from: 0.38; to: 0.95; duration: 1200; easing.type: Easing.InOutSine }
      NumberAnimation { from: 0.95; to: 0.38; duration: 1200; easing.type: Easing.InOutSine }
    }
  }

  Text {
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    anchors.leftMargin: 20
    anchors.bottomMargin: 16
    text: "新月杀 v" + Cpp.version
    color: Config.surfaceFaintTextColor
    font.family: Config.fontBody
    font.pixelSize: 11
  }

  SequentialAnimation {
    id: animation
    running: true

    PauseAnimation { duration: 180 }

    NumberAnimation {
      target: lockupCol
      property: "opacity"
      from: 0
      to: 1
      duration: 460
      easing.type: Easing.OutCubic
    }

    ScriptAction { script: breatheAni.start() }
    PropertyAction { target: splash; property: "loading"; value: false }
  }

  SequentialAnimation {
    id: exitAnim
    running: false
    NumberAnimation {
      target: splash
      property: "opacity"
      to: 0
      duration: 360
      easing.type: Easing.InOutCubic
    }
    ScriptAction { script: splash.disappeared() }
  }

  MouseArea {
    acceptedButtons: Qt.AllButtons
    anchors.fill: parent
    onClicked: {
      if (splash.clickable) splash.disappear();
    }
  }

  Keys.onPressed: (event) => {
    if (splash.clickable) splash.disappear();
    event.accepted = true;
  }

  function disappear() {
    if (exitAnim.running) return;
    disappearing();
    exitAnim.start();
  }
}
