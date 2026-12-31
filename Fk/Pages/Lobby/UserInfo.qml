// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Fk
import Fk.Components.Common
import Fk.Components.WaitingRoom
import Fk.Widgets as W

Flickable {
  id: userInfo
  clip: true
  contentWidth: width
  contentHeight: contentCol.implicitHeight + 32
  ScrollBar.vertical: W.CommonScrollBar {}

  readonly property bool compactLayout: width < 560

  Component.onCompleted: {
    if (Config.titleServerSupported || Config.consoleStartRequested) {
      Config.requestTitleProfile();
    }
  }

  Timer {
    id: opTimer
    interval: 1000
  }

  ColumnLayout {
    id: contentCol
    x: 20
    y: 16
    width: userInfo.width - 40
    spacing: 14

    // ==================== Top Hero Profile Card ====================
    Rectangle {
      Layout.fillWidth: true
      implicitHeight: heroRow.implicitHeight + 28
      radius: 14
      color: Config.surface2Color
      border.width: 1
      border.color: Config.outlineVariantColor

      RowLayout {
        id: heroRow
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.topMargin: 14
        anchors.bottomMargin: 14
        spacing: 16

        // 60x60 Avatar
        Avatar {
          Layout.preferredWidth: 60
          Layout.preferredHeight: 60
          Layout.alignment: Qt.AlignVCenter
          general: avatarName.text !== "" ? avatarName.text : Self.avatar
        }

        // Center Identity + Inline Avatar Editor
        ColumnLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          Layout.alignment: Qt.AlignVCenter
          spacing: 10

          // Line 1: Username + UID + Equipped Title
          RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
              text: Config.hideScreenName ? "Player" : Self.screenName
              color: Config.surfaceTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(16)
              font.weight: Font.Bold
              textFormat: Text.PlainText
              elide: Text.ElideRight
              Layout.maximumWidth: 180
            }

            W.MTag {
              visible: Self.id > 0
              tone: "mute"
              mono: true
              text: "UID " + Self.id
            }

            TitleItem {
              visible: !Config.hideAllTitles && Config.myTitle !== ""
              title: Config.myTitle ? ("【" + Config.myTitle + "】") : ""
              style: Config.myTitleStyle
              Layout.preferredWidth: 104
              Layout.preferredHeight: 22
            }

            W.MTag {
              visible: Config.hideAllTitles || Config.myTitle === ""
              tone: "mute"
              text: Config.titleServerSupported
                  ? (Config.ownedTitles.length > 0 ? Lua.tr("(None)") : "暂无称号")
                  : "未启用称号"
            }

            Item { Layout.fillWidth: true }
          }

          // Line 2: Avatar Code Field + Update Avatar Button
          RowLayout {
            Layout.fillWidth: true
            spacing: 8

            W.MTextField {
              id: avatarName
              small: true
              maximumLength: 64
              text: Self.avatar
              Layout.fillWidth: true
              Layout.maximumWidth: 220
              placeholderText: "输入武将代码，如 caocao"
            }

            W.MButton {
              id: avatarUpdate
              size: "sm"
              variant: "outline-gold"
              iconName: "image"
              text: Lua.tr("Update Avatar")
              enabled: avatarName.text !== "" && !opTimer.running
              onClicked: {
                App.setBusy(true);
                opTimer.start();
                ClientInstance.notifyServer("UpdateAvatar", avatarName.text);
              }
            }

            Item { Layout.fillWidth: true }
          }
        }

        // Right Title Action Column
        ColumnLayout {
          Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
          spacing: 6

          Item {
            Layout.preferredWidth: Math.max(Config.touchUi ? 120 : 104, titleUpdate.implicitWidth)
            Layout.preferredHeight: Config.touchUi ? Config.touchHeight : 32

            W.MButton {
              id: titleUpdate
              anchors.fill: parent
              size: "sm"
              variant: "outline-gold"
              iconName: "crown"
              text: Config.titlePending ? "更新中…" : "更换称号"
              enabled: Config.titleServerSupported && !Config.titlePending
              onClicked: titleMenu.open()

              Rectangle {
                objectName: "titleMenuNewDot"
                visible: Config.hasNewTitles
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: -3
                width: 10
                height: 10
                radius: 5
                color: Config.errorColor
                border.width: 1.5
                border.color: Config.surfaceColor
              }
            }

            Menu {
              id: titleMenu
              x: titleUpdate.width - width
              y: titleUpdate.height + 4
              width: 220
              height: Math.min(implicitHeight, userInfo.height * 0.72)
              margins: 8
              contentItem: ListView {
                implicitHeight: contentHeight
                model: titleMenu.contentModel
                currentIndex: titleMenu.currentIndex
                clip: true
                ScrollBar.vertical: W.CommonScrollBar {}
              }
              padding: 4
              onClosed: Config.markTitlesSeen()

              background: Rectangle {
                radius: 10
                color: Config.surfaceColor
                border.width: 1
                border.color: Config.outlineVariantColor
              }

              MenuItem {
                id: noneItem
                height: 32
                contentItem: Text {
                  text: Lua.tr("(None)")
                  color: Config.myTitleId === "" ? Config.primaryColor : Config.surfaceTextColor
                  font.family: Config.fontBody
                  font.pixelSize: Config.uiFontSize(13)
                  font.weight: Config.myTitleId === "" ? Font.DemiBold : Font.Normal
                  verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                  radius: 6
                  color: noneItem.highlighted ? Config.surface2Color : "transparent"
                }
                onTriggered: Config.equipTitle("")
              }

              Repeater {
                model: Config.ownedTitles
                MenuItem {
                  id: tMenuItem
                  required property var modelData
                  height: 34
                  readonly property bool isEquipped: Config.myTitleId === modelData.id
                  readonly property bool isUnread: Config.isNewTitle(modelData.id)
                  contentItem: RowLayout {
                    spacing: 6
                    Text {
                      Layout.fillWidth: true
                      text: "【" + tMenuItem.modelData.title + "】"
                      color: tMenuItem.isEquipped ? Config.primaryContainerTextColor : Config.surfaceTextColor
                      font.family: Config.fontBody
                      font.pixelSize: Config.uiFontSize(13)
                      font.weight: tMenuItem.isEquipped ? Font.DemiBold : Font.Medium
                      elide: Text.ElideRight
                      verticalAlignment: Text.AlignVCenter
                    }
                    W.MTag {
                      visible: tMenuItem.isUnread
                      tone: "red"
                      text: "新"
                    }
                  }
                  background: Rectangle {
                    radius: 6
                    color: tMenuItem.isEquipped ? Config.primaryContainerColor
                         : (tMenuItem.highlighted ? Config.surface2Color : "transparent")
                  }
                  onTriggered: Config.equipTitle(tMenuItem.modelData.id)
                }
              }
            }
          }

          W.MButton {
            visible: Config.titleTestEdition
            Layout.alignment: Qt.AlignRight
            size: "xs"
            variant: "ghost"
            text: "样式预览"
            onClicked: {
              if (titlePreview.item) (titlePreview.item as Popup).open();
              else titlePreview.active = true;
            }
          }
        }
      }
    }

    Loader {
      id: titlePreview
      active: false
      source: Config.titleTestEdition ? Cpp.path + "/packages/player_titles_test/qml/TitlePreview.qml" : ""
      onLoaded: (item as Popup).open()
    }

    // ==================== Bottom Two-Column Bento Cards ====================
    GridLayout {
      Layout.fillWidth: true
      columns: userInfo.compactLayout ? 1 : 2
      columnSpacing: 14
      rowSpacing: 14

      // Left Card: Appearance & Theme
      Rectangle {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.fillHeight: true
        implicitHeight: themeCardCol.implicitHeight + 32
        radius: 14
        color: Config.surfaceColor
        border.width: 1
        border.color: Config.outlineVariantColor

        ColumnLayout {
          id: themeCardCol
          anchors.fill: parent
          anchors.margins: 16
          spacing: 14

          RowLayout {
            Layout.fillWidth: true
            spacing: 8

            W.UiIcon {
              name: "palette"
              size: 16
              iconColor: Config.primaryColor
            }

            Text {
              text: "外观与主题"
              color: Config.surfaceTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(14)
              font.weight: Font.Bold
            }

            Item { Layout.fillWidth: true }

            W.MTag {
              tone: "gold"
              text: Config.themeRow[0]
            }
          }

          // 5 Named Theme Color Swatch Cards
          RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
              model: Config.themeColors
              delegate: AbstractButton {
                id: swatch
                required property int index
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: Config.touchUi ? 72 : 64
                hoverEnabled: true
                checked: index === Config.themeIndex
                Accessible.name: modelData[0]
                Accessible.role: Accessible.RadioButton
                onClicked: Config.setAppearance(index, Config.darkMode)

                background: Rectangle {
                  radius: 10
                  color: swatch.checked ? Config.primaryContainerColor
                       : (swatch.hovered ? Config.surface2Color : Config.surfaceColor)
                  border.width: swatch.checked || swatch.visualFocus ? 1.5 : 1
                  border.color: swatch.checked || swatch.visualFocus ? Config.primaryColor : Config.outlineVariantColor
                  Behavior on color { ColorAnimation { duration: 110 } }
                }

                contentItem: ColumnLayout {
                  anchors.fill: parent
                  anchors.topMargin: 8
                  anchors.bottomMargin: 7
                  spacing: 5

                  Item {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24

                    Rectangle {
                      anchors.fill: parent
                      radius: 12
                      color: swatch.modelData[Config.darkMode ? 2 : 1]

                      W.UiIcon {
                        visible: swatch.checked
                        anchors.centerIn: parent
                        name: "check"
                        size: 12
                        strokeWidth: 2.6
                        iconColor: Config.darkMode ? swatch.modelData[5] : "#FFFFFF"
                      }
                    }
                  }

                  Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: swatch.modelData[0]
                    color: swatch.checked ? Config.primaryContainerTextColor : Config.surfaceVarTextColor
                    font.family: Config.fontBody
                    font.pixelSize: 12
                    font.weight: swatch.checked ? Font.DemiBold : Font.Medium
                  }
                }
              }
            }
          }

          Item { Layout.fillHeight: true }

          Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Config.outlineVariantColor
          }

          // Dark Mode Row
          RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
              text: "深色模式"
              color: Config.surfaceTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(13)
              font.weight: Font.Medium
            }

            Item { Layout.fillWidth: true }

            W.MSwitch {
              checked: Config.darkMode
              onToggled: Config.setAppearance(Config.themeIndex, checked)
            }
          }
        }
      }

      // Right Card: Account Security (Change Password)
      Rectangle {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.fillHeight: true
        implicitHeight: securityCardCol.implicitHeight + 32
        radius: 14
        color: Config.surfaceColor
        border.width: 1
        border.color: Config.outlineVariantColor

        ColumnLayout {
          id: securityCardCol
          anchors.fill: parent
          anchors.margins: 16
          spacing: 12

          RowLayout {
            Layout.fillWidth: true
            spacing: 8

            W.UiIcon {
              name: "shield"
              size: 16
              iconColor: Config.primaryColor
            }

            Text {
              text: "账号安全"
              color: Config.surfaceTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(14)
              font.weight: Font.Bold
            }

            Item { Layout.fillWidth: true }
          }

          RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
              Layout.preferredWidth: 64
              text: Lua.tr("Old Password")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(13)
              elide: Text.ElideRight
            }

            W.MTextField {
              id: oldPassword
              small: true
              echoMode: TextInput.Password
              passwordCharacter: "•"
              Layout.fillWidth: true
              placeholderText: "请输入当前密码"
            }
          }

          RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
              Layout.preferredWidth: 64
              text: Lua.tr("New Password")
              color: Config.surfaceVarTextColor
              font.family: Config.fontBody
              font.pixelSize: Config.uiFontSize(13)
              elide: Text.ElideRight
            }

            W.MTextField {
              id: newPassword
              small: true
              echoMode: TextInput.Password
              passwordCharacter: "•"
              Layout.fillWidth: true
              placeholderText: "输入新密码，留空则不修改"
            }
          }

          Item { Layout.fillHeight: true }

          RowLayout {
            Layout.fillWidth: true

            Item { Layout.fillWidth: true }

            W.MButton {
              id: passwordUpdate
              size: "sm"
              variant: "outline-gold"
              iconName: "shield"
              text: Lua.tr("Update Password")
              enabled: oldPassword.text !== "" && newPassword.text !== "" && !opTimer.running
              onClicked: {
                App.setBusy(true);
                opTimer.start();
                ClientInstance.notifyServer("UpdatePassword", [oldPassword.text, newPassword.text]);
              }
            }
          }
        }
      }
    }
  }
}
