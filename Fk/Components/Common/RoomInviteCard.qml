// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Fk
import Fk.Widgets as W

Item {
  id: invite
  required property var card
  readonly property string reason: GlobalChat.disabledReason(card)
  readonly property bool narrow: width < 262
  readonly property bool touch: Qt.platform.os === "android" || Qt.platform.os === "ios"
  implicitHeight: 70 + (narrow ? 98 : (touch ? 70 : 62))
  implicitWidth: 320

  component LabelText: Text {
    font.family: Config.fontBody
    font.pixelSize: 14
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
    color: Config.surfaceTextColor
    elide: Text.ElideRight
  }

  Rectangle {
    anchors.fill: parent
    radius: 12
    color: Config.darkMode ? "#27384d" : "#f5f9ff"
    border.color: Config.darkMode ? "#47617d" : "#bfd2e8"
  }
  Image {
    width: parent.width
    height: 70
    sourceSize: Qt.size(640, 140)
    source: "data:image/svg+xml;utf8," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="320" height="70" viewBox="0 0 320 70" preserveAspectRatio="none">
      <defs>
       <linearGradient id="sky"><stop stop-color="#112c50"/><stop offset=".49" stop-color="#254f79"/><stop offset="1" stop-color="#62a8c2"/></linearGradient>
       <linearGradient id="mist" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#b7ebff" stop-opacity="0"/><stop offset="1" stop-color="#f1e4ba" stop-opacity=".58"/></linearGradient>
      </defs>
      <path d="M0 70V12Q0 0 12 0H308Q320 0 320 12V70Z" fill="url(#sky)"/>
      <path d="M65 70 Q210 8 320 12V70Z" fill="url(#mist)"/>
      <path fill="#fff1c6" d="M258 7A16 16 0 1 0 271 31Q249 32 258 7Z"/>
      <g fill="#ffedc5"><path d="M225 12l.8 3.2 3.2.8-3.2.8-.8 3.2-.8-3.2-3.2-.8 3.2-.8Z M295 10l.7 2.3 2.3.7-2.3.7-.7 2.3-.7-2.3-2.3-.7 2.3-.7Z"/><circle cx="188" cy="19" r=".8"/><circle cx="238" cy="26" r=".8"/><circle cx="201" cy="9" r=".8"/><circle cx="280" cy="7" r=".7"/><circle cx="312" cy="21" r=".9"/></g>
      <path fill="#5b869f" d="M120 70 168 53 182 54 210 39 216 42 226 39 241 46 262 40 283 41 313 29 320 31V70Z"/>
      <path fill="#436988" d="M98 70 150 56 173 60 199 49 226 57 245 47 256 50 273 45 287 49 320 33V70Z"/>
      <path fill="#284e72" d="M126 70 163 59 180 62 197 58 213 61 235 54 255 60 270 55 282 57 310 48 320 50V70Z"/>
      <g fill="#142f4b">
       <path d="M202 70 249 61 259 62 272 55 281 55 294 51 303 54 320 47V70Z"/>
       <path d="M282 57V42H285V56H291V42H294V55H297V42H300V55ZM290 32V21L292 22V32Z"/>
       <path d="M273 35Q283 35 291 25Q299 35 309 35L306 38H276Z M270 41Q284 42 291 33Q299 42 312 41L308 45H274Z"/>
       <path d="M194 33Q199 32 202 35Q205 31 210 31Q204 33 202 38Q199 34 194 33M211 26Q215 26 217 28Q220 25 224 25Q219 26 217 30Q214 27 211 26"/>
      </g>
      <defs><linearGradient id="shade"><stop stop-color="#102d4e" stop-opacity="0"/><stop offset=".49" stop-color="#102d4e" stop-opacity=".65"/><stop offset=".80" stop-color="#102d4e" stop-opacity="0"/></linearGradient></defs>
      <path d="M0 70V12Q0 0 12 0H308Q320 0 320 12V70Z" fill="url(#shade)"/>
     </svg>`)
  }
  Row {
    x: 14
    y: 9
    spacing: 6
    W.UiIcon { name: "send"; size: 16; iconColor: "#cde7ff"; anchors.verticalCenter: parent.verticalCenter }
    LabelText { text: "房间邀请"; color: "#e2efff"; font.pixelSize: 13; font.weight: Font.Medium }
    LabelText { text: "#" + invite.card.inviteId; color: "#c9def3"; font.pixelSize: 13 }
  }
  LabelText {
    x: 14
    y: 31
    width: parent.width - (invite.narrow ? 48 : 86)
    height: 31
    text: invite.card.inviteName
    color: "white"
    font.bold: true
    font.pixelSize: 19
  }
  GridLayout {
    x: 13
    y: 70
    width: parent.width - 25
    height: parent.height - y
    columns: invite.narrow ? 1 : 2
    columnSpacing: 12
    rowSpacing: 0

    ColumnLayout {
      Layout.fillWidth: true
      Layout.minimumWidth: 0
      spacing: 6
      RowLayout {
        Layout.fillWidth: true
        spacing: 5
        LabelText {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: Lua.tr(invite.card.inviteMode)
          font.weight: Font.DemiBold
        }
        W.UiIcon { name: "users"; size: 15; iconColor: Config.surfaceVarTextColor }
        LabelText {
          text: invite.card.inviteCount + " / " + invite.card.inviteCapacity
          color: Config.surfaceVarTextColor
          font.weight: Font.Medium
        }
      }
      RowLayout {
        Layout.fillWidth: true
        spacing: 3
        Repeater {
          model: Math.min(24, invite.card.inviteCapacity)
          Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 5
            radius: 2.5
            color: index < invite.card.inviteCount ? Config.primaryColor
                     : (Config.darkMode ? "#4a5c73" : "#d2dbe6")
          }
        }
      }
    }
    AbstractButton {
      id: join
      objectName: "joinGlobalRoom"
      Layout.fillWidth: invite.narrow
      Layout.preferredWidth: 110
      Layout.preferredHeight: invite.touch ? 44 : 38
      enabled: invite.reason === ""
      text: invite.reason || "一键进入"
      onClicked: GlobalChat.joinInvite(invite.card)
      background: Rectangle {
        radius: 9
        color: !join.enabled ? (Config.darkMode ? "#3a495c" : "#e0e5ec")
               : join.down ? Qt.darker(Config.primaryColor, 1.15) : Config.primaryColor
      }
      contentItem: Item {
        Row {
          anchors.centerIn: parent
          spacing: 5
          W.UiIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: join.enabled ? "arrowRight" : "lock"
            size: 16
            iconColor: action.color
          }
          LabelText {
            id: action
            text: join.text
            color: join.enabled ? Config.primaryTextColor : (Config.darkMode ? "#b5c2d3" : "#626e7c")
            font.pixelSize: 15
            font.weight: Font.DemiBold
          }
        }
      }
    }
  }
}
