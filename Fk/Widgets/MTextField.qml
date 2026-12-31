// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls.Basic as Basic
import Fk

Basic.TextField {
  id: root

  property bool small: false
  property string leadingIcon: ""
  property bool clearable: false
  property bool searchable: false
  property bool mono: false

  signal searchTriggered()
  signal cleared()

  readonly property bool showClearBtn: clearable && text.length > 0 && enabled

  implicitHeight: Config.touchUi ? Config.touchHeight : (small ? 32 : 36)
  implicitWidth: 200
  leftPadding: leadingIcon !== "" ? (small ? 30 : 34) : (small ? 10 : 12)
  rightPadding: Config.touchUi ? (searchable ? searchBtn.width + 5 : 6) + (showClearBtn ? clearBtn.width + 4 : 6)
                : searchable
                ? (showClearBtn ? (small ? 56 : 62) : (small ? 32 : 36))
                : (showClearBtn ? 28 : (small ? 10 : 12))
  topPadding: 0
  bottomPadding: 0
  verticalAlignment: TextInput.AlignVCenter
  selectByMouse: true
  EnterKey.type: searchable ? Qt.EnterKeySearch : Qt.EnterKeyDefault

  color: enabled ? Config.surfaceTextColor : Config.disabledTextColor
  placeholderTextColor: Config.surfaceFaintTextColor
  selectionColor: Config.primaryContainerColor
  selectedTextColor: Config.primaryContainerTextColor

  font.family: mono ? Config.fontMono : Config.fontBody
  font.pixelSize: Config.uiFontSize(small ? 12.5 : 13)

  UiIcon {
    visible: root.leadingIcon !== ""
    anchors.left: parent.left
    anchors.leftMargin: root.small ? 9 : 11
    anchors.verticalCenter: parent.verticalCenter
    name: root.leadingIcon
    size: root.small ? 14 : 15
    iconColor: root.activeFocus ? Config.primaryColor : Config.surfaceFaintTextColor
  }

  MIconButton {
    id: clearBtn
    visible: root.showClearBtn
    focusPolicy: Qt.NoFocus
    implicitWidth: Config.touchUi ? 40 : root.searchable ? (root.small ? 24 : 26) : (root.small ? 28 : 34)
    implicitHeight: Config.touchUi ? Math.min(root.height, 44) : implicitWidth
    anchors.right: root.searchable ? searchBtn.left : parent.right
    anchors.rightMargin: root.searchable ? 2 : 3
    anchors.verticalCenter: parent.verticalCenter
    small: true
    iconName: "close"
    iconSize: Config.touchUi ? 18 : 13
    onClicked: {
      root.clear();
      root.textEdited();
      root.cleared();
    }
  }

  MIconButton {
    id: searchBtn
    visible: root.searchable
    enabled: root.enabled
    focusPolicy: Qt.NoFocus
    implicitWidth: Config.touchUi ? 40 : root.small ? 26 : 30
    implicitHeight: Config.touchUi ? Math.min(root.height, 44) : implicitWidth
    anchors.right: parent.right
    anchors.rightMargin: 3
    anchors.verticalCenter: parent.verticalCenter
    small: true
    active: root.text.trim().length > 0 || root.preeditText.trim().length > 0
    iconName: "search"
    iconSize: Config.touchUi ? 19 : root.small ? 14 : 15
    onClicked: {
      Qt.inputMethod.commit();
      if (root.text.trim().length > 0) {
        root.searchTriggered();
      } else {
        root.forceActiveFocus();
        Qt.inputMethod.show();
      }
    }
  }

  background: Rectangle {
    radius: root.small ? 7 : 8
    color: root.enabled ? Config.surfaceColor : Config.disabledBgColor
    border.width: root.activeFocus ? 1.5 : 1
    border.color: root.activeFocus ? Config.primaryColor : Config.outlineColor

    Rectangle {
      visible: root.activeFocus
      anchors.fill: parent
      anchors.margins: -2
      z: -1
      radius: (root.small ? 7 : 8) + 2
      color: "transparent"
      border.width: 2
      border.color: Qt.alpha(Config.primaryColor, 0.16)
    }
  }
}
