// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Flickable {
  id: root

  property real groupWidth: width - 28
  property alias layout: layout
  property alias spacing: layout.spacing
  default property alias children: layout.children
  property bool scrollBarVisible: true

  flickableDirection: Flickable.VerticalFlick
  clip: true
  contentHeight: layout.height + 24
  contentWidth: width

  ColumnLayout {
    id: layout
    y: 10
    width: Math.max(120, Math.min(root.groupWidth, root.width - 20))
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 14

    onChildrenChanged: {
      for (var i = 0; i < children.length; i++) {
        if (children[i].Layout !== undefined) {
          children[i].Layout.fillWidth = true;
        }
      }
    }
  }

  ScrollBar.vertical: CommonScrollBar {
    visible: root.scrollBarVisible
  }
}
