// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import Fk

Popup {
  id: root

  property alias item: loader.item
  property alias source: loader.source
  property alias sourceComponent: loader.sourceComponent

  clip: true
  modal: true
  padding: 0

  Overlay.modal: Rectangle {
    color: Config.scrimColor
  }

  background: Rectangle {
    color: Config.surfaceColor
    radius: 16
    border.color: Config.outlineVariantColor
    border.width: 1
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      hoverEnabled: true
      onWheel: wheel => wheel.accepted = true
    }
  }

  Loader {
    id: loader
    anchors.centerIn: parent
    width: parent.width / Config.winScale
    height: parent.height / Config.winScale
    scale: Config.winScale
    clip: true
    onLoaded: {
      if (item === null) return;
      item.finish?.connect(() => {
        root.close();
      });
    }
  }

  onClosed: {
    if (loader.item === null) return;
    loader.active = false;
    loader.active = true;
  }
}
