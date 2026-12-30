// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

// https://gist.github.com/jonmcclung/bae669101d17b103e94790341301c129
// modified some code
ListView {
  function show(text, duration, maxNum) { // 显示 maxNum + 1 条
    if (maxNum !== undefined && model.count > maxNum) {
      model.remove(maxNum, model.count - maxNum);
    }
    if (duration === undefined) {
      duration = 3000;
    }
    model.insert(0, {text: text, duration: duration, listmodel: listmodel});
  }

  id: root
  property bool classicStyle: false
  readonly property real toastScale: Math.max(0.8, Math.min(2.4,
      width / 1200, (parent ? parent.height : height) / 540))
  clip: true

  z: Infinity
  spacing: Math.round(5 * toastScale)
  verticalLayoutDirection: ListView.BottomToTop

  interactive: false

  displaced: Transition {
    NumberAnimation {
      properties: "y"
      easing.type: Easing.InOutQuad
    }
  }

  delegate: Toast {
    classicStyle: root.classicStyle
    unit: root.toastScale
    availableWidth: root.width
    required property string text
    required property real duration
    required property int index
    required property var listmodel

    onFinished: {
      if (index >= 0 && index < listmodel.count) listmodel.remove(index);
    }

    Component.onCompleted: {
      show(text, duration);
    }
  }

  model: ListModel {id: listmodel}
}
