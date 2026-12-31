// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import Fk

Popup {
  id: root

  property Item item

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
  }

  contentItem: Item {
    Item {
      id: container
      width: parent.width / Config.winScale
      height: parent.height / Config.winScale
      scale: Config.winScale
      transformOrigin: Item.TopLeft
      clip: true
    }
  }

  onClosed: {
    if (item) {
      item.destroy();
      item = null;
    }
  }

  function setSourceComponent(component, prop) {
    if (item) {
      item.destroy();
      item = null;
    }
    item = component.createObject(container, prop);
    item.finish?.connect(close);
  }
}
