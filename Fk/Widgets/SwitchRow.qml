// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick

ActionRow {
  id: root

  property alias value: root.checked

  suffixComponent: MSwitch {
    checked: root.enabled ? root.checked : false
    onToggled: root.checked = root.enabled ? checked : false
  }

  onClicked: {
    if (root.enabled) root.checked = !root.checked;
  }

  onEnabledChanged: {
    if (!root.enabled) root.checked = false;
  }
}
