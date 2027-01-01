// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

Item {
  id: root

  width: GridView.view ? (GridView.view.cellWidth - 8) : 210
  height: GridView.view ? GridView.view.cellHeight - 8 : (Config.touchUi ? 118 : 98)

  property real contentScale: 1
  property color cardColor: Config.surfaceColor
  required property int roomId
  required property string roomName
  required property string gameMode
  required property int playerNum
  required property int capacity
  required property bool hasPassword
  required property bool outdated
  required property var timer

  property bool askingPassword: false
  property bool pendingObserve: false
  property bool suppressTip: false

  readonly property bool isFull: playerNum >= capacity
  readonly property real pct: Math.min(1.0, Math.max(0.0, playerNum / Math.max(1, capacity)))

  function submitJoin(observeOnly) {
    if (outdated || timer.running) return;
    suppressTip = true;
    if (hasPassword && !askingPassword) {
      pendingObserve = observeOnly;
      askingPassword = true;
      Qt.callLater(() => passwordEdit.forceActiveFocus());
      return;
    }
    const pw = hasPassword ? passwordEdit.text : "";
    timer.start();
    if (observeOnly) {
      observeRoomOnly(roomId, pw);
    } else {
      enterRoom(roomId, playerNum, capacity, pw);
    }
    askingPassword = false;
  }

  Rectangle {
    id: card
    transformOrigin: Item.TopLeft
    scale: root.contentScale
    width: root.width / scale
    height: root.height / scale
    radius: 10
    clip: true
    color: root.outdated ? Qt.alpha(Config.surface2Color, 0.88) : root.cardColor
    border.width: 1
    border.color: cardHover.hovered && !root.outdated ? Config.primaryColor : Config.outlineVariantColor
    y: cardHover.hovered && !root.outdated ? -1 : 0

    Behavior on y { NumberAnimation { duration: 110 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }

    HoverHandler {
      id: cardHover
      onHoveredChanged: if (!hovered) root.suppressTip = false
    }

    W.TapHandler {
      onTapped: {
        if (root.outdated || root.timer.running) return;
        if (!root.askingPassword) {
          root.submitJoin(root.isFull);
        }
      }
    }

    ColumnLayout {
      anchors.fill: parent
      anchors.leftMargin: 10
      anchors.rightMargin: 9
      anchors.topMargin: 8
      anchors.bottomMargin: 10
      spacing: 5

      // Row 1: Mode + #id + lock + capacity
      RowLayout {
        Layout.fillWidth: true
        spacing: 5

        Text {
          text: Lua.tr(root.gameMode)
          color: root.outdated ? Config.surfaceFaintTextColor : Config.primaryColor
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(Config.touchUi ? 14 : 12)
          font.weight: Font.DemiBold
          font.strikeout: root.outdated
          elide: Text.ElideRight
          Layout.maximumWidth: Math.max(54, card.width - 96)
        }

        Text {
          text: "#" + root.roomId
          color: Config.surfaceFaintTextColor
          font.family: Config.fontMono
          font.pixelSize: Config.uiFontSize(Config.touchUi ? 14 : 12)
        }

        W.UiIcon {
          visible: root.hasPassword
          name: "lock"
          size: 11
          iconColor: Config.surfaceFaintTextColor
        }

        Item { Layout.fillWidth: true }

        RowLayout {
          spacing: 1
          Text {
            text: String(root.playerNum)
            color: root.isFull ? Config.errorColor : Config.surfaceTextColor
            font.family: Config.fontMono
            font.pixelSize: Config.uiFontSize(Config.touchUi ? 14 : 12)
            font.weight: Font.DemiBold
          }
          Text {
            text: "/" + root.capacity
            color: Config.surfaceFaintTextColor
            font.family: Config.fontMono
            font.pixelSize: Config.uiFontSize(Config.touchUi ? 14 : 12)
          }
        }
      }

      // Row 2: 房间名独占一行
      Text {
        Layout.fillWidth: true
        text: root.roomName
        textFormat: Text.PlainText
        color: root.outdated ? Config.surfaceFaintTextColor : Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(Config.touchUi ? 15 : 13)
        font.weight: Font.DemiBold
        elide: Text.ElideRight
        ToolTip {
          visible: root.visible && cardHover.hovered && parent.truncated &&
                   !root.suppressTip && !root.timer.running && !enterArea.containsMouse && !obsArea.containsMouse
          text: root.roomName
          delay: 400
          exit: Transition {}
        }
      }

      // Row 3: 密码输入框 + 进入 + 旁观
      RowLayout {
        Layout.fillWidth: true
        spacing: 6

        // 紧凑密码输入框（填满左侧至进入按钮前的全部空间，并开启裁剪避免溢出）
        Rectangle {
          visible: root.askingPassword
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          Layout.preferredHeight: Config.touchUi ? 44 : 26
          radius: 6
          clip: true
          color: passwordEdit.activeFocus
               ? Qt.tint(Config.surfaceColor, Qt.alpha(Config.primaryColor, Config.darkMode ? 0.12 : 0.06))
               : Qt.alpha(Config.surface2Color, Config.darkMode ? 0.92 : 0.85)
          border.width: passwordEdit.activeFocus ? 1.5 : 1
          border.color: passwordEdit.activeFocus ? Config.primaryColor : Qt.alpha(Config.outlineColor, 0.75)

          Behavior on border.color { ColorAnimation { duration: 120 } }
          Behavior on color { ColorAnimation { duration: 120 } }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 7
            anchors.rightMargin: 7
            spacing: 5

            W.UiIcon {
              name: "lock"
              size: Config.touchUi ? 13 : 11
              iconColor: passwordEdit.activeFocus ? Config.primaryColor : Config.surfaceFaintTextColor
            }

            Item {
              Layout.fillWidth: true
              Layout.fillHeight: true
              clip: true

              Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: passwordEdit.text.length === 0
                text: "房间密码"
                color: Config.surfaceFaintTextColor
                font.family: Config.fontBody
                font.pixelSize: Config.uiFontSize(Config.touchUi ? 14 : 12)
                elide: Text.ElideRight
              }

              TextInput {
                id: passwordEdit
                anchors.fill: parent
                verticalAlignment: TextInput.AlignVCenter
                selectByMouse: true
                font.family: Config.fontBody
                font.pixelSize: Config.uiFontSize(Config.touchUi ? 14 : 12)
                color: Config.surfaceTextColor
                selectionColor: Config.primaryContainerColor
                selectedTextColor: Config.surfaceTextColor
                echoMode: TextInput.Password
                passwordCharacter: "•"
                onAccepted: root.submitJoin(root.pendingObserve)
                Keys.onEscapePressed: {
                  root.askingPassword = false;
                  passwordEdit.clear();
                }
              }
            }
          }

          MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            propagateComposedEvents: true
            onPressed: (mouse) => {
              passwordEdit.forceActiveFocus();
              mouse.accepted = false;
            }
          }
        }

        Item {
          visible: !root.askingPassword
          Layout.fillWidth: true
        }

        // Enter button（输入密码时始终显示且可点击，直接验证当前输入框密码）
        Rectangle {
          Layout.fillWidth: false
          Layout.preferredHeight: Config.touchUi ? 44 : 24
          Layout.preferredWidth: enterLbl.implicitWidth + (Config.touchUi ? 28 : 14)
          Layout.minimumWidth: Layout.preferredWidth
          radius: 5
          readonly property bool canEnter: !root.outdated && !root.timer.running && (root.askingPassword || !root.isFull)
          color: !canEnter ? Config.disabledBgColor
               : (enterArea.containsMouse ? Config.accentSoftColor : "transparent")
          border.width: 1
          border.color: !canEnter ? "transparent"
                      : (enterArea.containsMouse ? Config.primaryColor : Config.accentLineColor)

          Text {
            id: enterLbl
            anchors.centerIn: parent
            text: Lua.tr("Enter")
            color: parent.canEnter ? Config.primaryColor : Config.disabledTextColor
            font.family: Config.fontBody
            font.pixelSize: Config.uiFontSize(Config.touchUi ? 14 : 12)
            font.weight: Font.Medium
          }

          MouseArea {
            id: enterArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: parent.canEnter
            onClicked: root.submitJoin(false)
          }
        }

        // Observe action
        Text {
          Layout.fillWidth: false
          Layout.preferredWidth: implicitWidth + (Config.touchUi ? 26 : 4)
          Layout.minimumWidth: Layout.preferredWidth
          Layout.preferredHeight: Config.touchUi ? 44 : 24
          verticalAlignment: Text.AlignVCenter
          horizontalAlignment: Text.AlignHCenter
          readonly property bool canObs: !root.outdated && !root.timer.running
          text: Lua.tr("Observe")
          color: !canObs ? Config.disabledTextColor
               : (obsArea.containsMouse ? Config.primaryHoverColor : Config.primaryColor)
          font.family: Config.fontBody
          font.pixelSize: Config.uiFontSize(Config.touchUi ? 14 : 12)
          font.weight: Font.Medium

          MouseArea {
            id: obsArea
            anchors.fill: parent
            anchors.margins: Config.touchUi ? 0 : -3
            hoverEnabled: true
            enabled: parent.canObs
            onClicked: root.submitJoin(true)
          }
        }
      }
    }

    // Keep the capacity track inside the card's rounded corners.
    Rectangle {
      id: capacityTrack
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.leftMargin: card.radius
      anchors.rightMargin: card.radius
      anchors.bottomMargin: 4
      height: 3
      radius: height / 2
      color: Config.darkMode ? "#505050" : "#E0E0E0"

      Rectangle {
        width: capacityTrack.width * root.pct
        height: capacityTrack.height
        radius: capacityTrack.radius
        color: Config.primaryColor
      }
    }
  }
}
