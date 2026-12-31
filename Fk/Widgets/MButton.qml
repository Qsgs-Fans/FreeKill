// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Fk

AbstractButton {
  id: root

  // variant: "default" | "gold" | "tonal" | "outline-gold" | "ghost" | "danger"
  property string variant: "default"
  // size: "lg" | "md" | "sm" | "xs"
  property string size: "md"
  property string iconName: ""
  property int iconSize: Config.touchUi ? (size === "xs" ? 17 : 20) : size === "lg" ? 17 : (size === "xs" ? 13 : 15)
  property string badgeText: ""
  property string badgeTone: "mute"
  property string trailingHint: ""
  property bool showDot: false
  horizontalPadding: size === "lg" ? 20 : (size === "sm" ? 11 : (size === "xs" ? 9 : 14))

  hoverEnabled: true
  implicitHeight: Config.touchUi ? Config.touchHeight + (size === "lg" ? 4 : size === "xs" ? -4 : 0)
                                 : size === "lg" ? 42 : (size === "sm" ? 30 : (size === "xs" ? 26 : 34))
  implicitWidth: Math.max(implicitHeight, row.implicitWidth + horizontalPadding * 2)

  readonly property real cornerRadius: size === "lg" ? 10 : (size === "sm" ? 7 : (size === "xs" ? 6 : 8))
  readonly property real labelPixelSize: Config.touchUi ? (size === "xs" ? 13 : 15) : size === "lg" ? 14 : (size === "sm" ? 12.5 : (size === "xs" ? 12 : 13))

  readonly property color fgColor: {
    if (!root.enabled) return Config.disabledTextColor;
    if (variant === "gold" || variant === "filled") return Config.primaryTextColor;
    if (variant === "tonal") return Config.primaryContainerTextColor;
    if (variant === "outline-gold" || variant === "ghost") return Config.primaryColor;
    if (variant === "danger") return Config.errorColor;
    return Config.surfaceTextColor;
  }

  readonly property color icColor: {
    if (!root.enabled) return Config.disabledTextColor;
    if (variant === "gold" || variant === "filled") return Config.primaryTextColor;
    if (variant === "tonal" || variant === "outline-gold" || variant === "ghost") return Config.primaryColor;
    if (variant === "danger") return Config.errorColor;
    return Config.surfaceVarTextColor;
  }

  readonly property color bgFill: {
    if (!root.enabled) {
      return variant === "ghost" ? "transparent" : Config.disabledBgColor;
    }
    if (variant === "gold" || variant === "filled") {
      return root.down ? Config.primaryPressColor : (root.hovered ? Config.primaryHoverColor : Config.primaryColor);
    }
    if (variant === "tonal") {
      if (root.down) return Qt.darker(Config.primaryContainerColor, 1.09);
      if (root.hovered) return Qt.darker(Config.primaryContainerColor, 1.04);
      return Config.primaryContainerColor;
    }
    if (variant === "outline-gold" || variant === "ghost") {
      if (root.down) return Qt.alpha(Config.primaryColor, Config.darkMode ? 0.24 : 0.16);
      if (root.hovered) return Config.accentSoftColor;
      return "transparent";
    }
    if (variant === "danger") {
      if (root.down) return Qt.alpha(Config.errorColor, 0.15);
      if (root.hovered) return Qt.alpha(Config.errorColor, 0.08);
      return "transparent";
    }
    if (root.down) return Config.surface2Color;
    if (root.hovered) return Config.darkMode ? Qt.lighter(Config.surfaceColor, 1.08) : Qt.darker(Config.surfaceColor, 1.02);
    return Config.surfaceColor;
  }

  readonly property color strokeColor: {
    if (!root.enabled) return "transparent";
    if (variant === "gold" || variant === "filled") return root.bgFill;
    if (variant === "tonal" || variant === "ghost") return "transparent";
    if (variant === "outline-gold") return root.hovered ? Config.primaryColor : Config.accentLineColor;
    if (variant === "danger") return root.hovered ? Config.errorColor : Qt.alpha(Config.errorColor, 0.45);
    return root.hovered ? Qt.darker(Config.outlineColor, Config.darkMode ? 0.85 : 1.12) : Config.outlineColor;
  }

  contentItem: Item {
    RowLayout {
      id: row
      anchors.centerIn: parent
      width: Math.min(implicitWidth, Math.max(0, root.width - root.horizontalPadding * 2))
      spacing: root.size === "xs" ? 4 : 6

      UiIcon {
        visible: root.iconName !== ""
        name: root.iconName
        size: root.iconSize
        iconColor: root.icColor
        Layout.alignment: Qt.AlignVCenter
      }

      Text {
        visible: root.text !== ""
        text: root.text
        color: root.fgColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(root.labelPixelSize)
        font.weight: (root.variant === "gold" || root.variant === "filled" || root.variant === "tonal")
          ? Font.DemiBold : Font.Medium
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
      }

      Rectangle {
        visible: root.badgeText !== ""
        radius: 5
        implicitHeight: 18
        implicitWidth: badgeLbl.implicitWidth + 10
        color: root.badgeTone === "gold" ? Config.primaryContainerColor
             : (root.badgeTone === "red" ? Config.errorContainerColor : Qt.alpha(Config.surfaceTextColor, 0.07))
        Layout.alignment: Qt.AlignVCenter

        Text {
          id: badgeLbl
          anchors.centerIn: parent
          text: root.badgeText
          color: root.badgeTone === "gold" ? Config.primaryContainerTextColor
               : (root.badgeTone === "red" ? Config.errorContainerTextColor : Config.surfaceVarTextColor)
          font.family: Config.fontBody
          font.pixelSize: 11
          font.weight: Font.Medium
        }
      }

      Text {
        visible: root.trailingHint !== ""
        text: root.trailingHint
        color: (root.variant === "gold" || root.variant === "filled")
          ? Qt.alpha(Config.primaryTextColor, 0.80) : Config.surfaceFaintTextColor
        font.family: Config.fontMono
        font.pixelSize: 11
        Layout.alignment: Qt.AlignVCenter
      }
    }

    Rectangle {
      visible: root.showDot
      width: 7
      height: 7
      radius: 3.5
      color: Config.errorColor
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.topMargin: 3
      anchors.rightMargin: 3
    }
  }

  background: Rectangle {
    radius: root.cornerRadius
    color: root.bgFill
    border.width: 1
    border.color: root.visualFocus ? Config.primaryColor : root.strokeColor
    y: root.down && root.enabled ? 1 : 0

    Behavior on color {
      ColorAnimation { duration: 120 }
    }
  }
}
