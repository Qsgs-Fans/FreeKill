import QtQuick
import Qt5Compat.GraphicalEffects

import Fk
import Fk.Components.Common
import Fk.Components.GameCommon as Game
import Fk.Widgets as W
import LunarLtk
import LunarLtk.Components.Photo

// 这个是简化版Photo，用于神鲁肃之类的选人框

Game.BasicItem {
  id: root
  width: 131
  height: 174

  property int playerid: 0
  property string avatar: ""
  property string screenName: ""

  property string general: ""
  property string deputyGeneral: ""
  property string kingdom: "qun"
  property int seatNumber: 1
  property var skinSource: ({})
  property var deputySkinSource: ({})
  property alias changeSkinTimer: cooldownTimer
  property bool enableChangeSkin: false

  property bool dead: false
  property bool surrendered: false

  property alias photoMask: photoMask
  property alias skinIcon: skinIcon

  state: "normal"

  Image {
    id: back
    source: SkinBank.getPhotoBack(root.kingdom)
    scale: 0.75
    anchors.centerIn: parent
  }

  Text {
    id: generalName
    x: 5
    y: 21
    font.family: Config.libianName
    font.pixelSize: 16
    opacity: 0.9
    horizontalAlignment: Text.AlignHCenter
    lineHeight: 14
    lineHeightMode: Text.FixedHeight
    color: "white"
    width: 18
    wrapMode: Text.WrapAnywhere
    text: Lua.tr(root.general)
  }

  Item {
    // 由于直接使用photoMask宽高会导致内容物真的以该分辨率进行重渲染导致糊图，所以这里要额外增加渲染分辨率，直接翻倍
    width: photoMask.width * 2
    height: photoMask.height * 2
    visible: false
    id: generalImgItem

    Image {
      id: generalImage
      width: deputyGeneral ? parent.width / 2 : parent.width
      Behavior on width { NumberAnimation { duration: 100 } }
      height: parent.height
      smooth: true
      fillMode: Image.PreserveAspectCrop
      source: {
        if (general === "") {
          return "";
        }
        if (deputyGeneral) {
          return SkinBank.getGeneralExtraPic(general, "dual/")
          ?? SkinBank.getGeneralPicture(general);
        } else {
          return SkinBank.getGeneralPicture(general)
        }
      }

      onSourceChanged: {
        root.refreshSkins()
      }
    }

    SkinMedia {
      id: skin
      general: root.general
      skinName: root.skinSource.name
      width: generalImage.width
      Behavior on width { NumberAnimation { duration: 100 } }
      height: parent.height
      hasDeputy: !!root.deputyGeneral
      enabledShown: true
      visible: !Config.banChangeSkin
    }

    Image {
      id: deputyGeneralImage
      anchors.left: generalImage.right
      width: parent.width / 2
      height: parent.height
      smooth: true
      fillMode: Image.PreserveAspectCrop
      source: {
        const general = deputyGeneral;
        if (deputyGeneral != "") {
          return SkinBank.getGeneralExtraPic(general, "dual/")
          ?? SkinBank.getGeneralPicture(general);
        } else {
          return "";
        }
      }

      onSourceChanged: {
        root.refreshSkins()
      }
    }

    SkinMedia {
      id: deputySkin
      general: root.deputyGeneral
      skinName: root.deputySkinSource.name
      anchors.left: generalImage.right
      width: parent.width / 2
      height: parent.height
      hasDeputy: !!deputyGeneral
      enabledShown: true
      visible: !Config.banChangeSkin
    }
  }

  Rectangle {
    id: photoMask
    x: 31 * 0.75
    y: 5 * 0.75
    width: 103
    height: 166
    radius: 6
    visible: false
  }

  OpacityMask {
    id: photoMaskEffect
    anchors.fill: photoMask
    source: generalImgItem
    maskSource: photoMask
  }

  // 局内骨骼皮肤直接绘制在可见的离屏 layer 上。
  // 原 SkinMedia 藏在两层隐藏的 OpacityMask 中，静态图/视频可被回读，QSGRenderNode 却不会出图。
  // 这里仅接管骨骼分支，静态与视频仍走上面的原路径，避免影响原本正常的换肤。
  readonly property string mainSkinName: (root.skinSource && root.skinSource.name) || ""
  readonly property string deputySkinName: (root.deputySkinSource && root.deputySkinSource.name) || ""
  readonly property bool mainSkeletonActive: !Config.banChangeSkin && !!root.general
    && Ltk.isSkeletonSkin(root.general, root.mainSkinName)
  readonly property bool deputySkeletonActive: !Config.banChangeSkin && !!root.deputyGeneral
    && Ltk.isSkeletonSkin(root.deputyGeneral, root.deputySkinName)
  readonly property real skeletonOversample: Qt.platform.os === "android" ? 1.5 : 2.0

  Item {
    id: skeletonPortrait
    x: photoMask.x
    y: photoMask.y
    width: photoMask.width
    height: photoMask.height
    visible: root.mainSkeletonActive || root.deputySkeletonActive
    clip: true

    SkinArea {
      id: mainSkeletonPortrait
      x: 0
      y: 0
      width: root.deputyGeneral ? parent.width / 2 : parent.width
      height: parent.height
      visible: root.mainSkeletonActive
      general: root.general
      skinName: root.mainSkeletonActive ? root.mainSkinName : ""
      hasDeputy: root.deputyGeneral !== ""
      enabledShown: true
      layer.enabled: true
      layer.smooth: true
      layer.textureSize: Qt.size(
        Math.max(1, Math.round(width * root.skeletonOversample)),
        Math.max(1, Math.round(height * root.skeletonOversample))
      )
    }

    SkinArea {
      id: deputySkeletonPortrait
      x: parent.width / 2
      y: 0
      width: parent.width / 2
      height: parent.height
      visible: root.deputySkeletonActive
      general: root.deputyGeneral
      skinName: root.deputySkeletonActive ? root.deputySkinName : ""
      hasDeputy: true
      enabledShown: true
      layer.enabled: true
      layer.smooth: true
      layer.textureSize: Qt.size(
        Math.max(1, Math.round(width * root.skeletonOversample)),
        Math.max(1, Math.round(height * root.skeletonOversample))
      )
    }
  }

  Image {
    id: deputySplit
    source: SkinBank.photoDir + "deputy-split"
    opacity: root.deputyGeneral ? 1 : 0
    height: photoMask.height
    width: photoMask.width
    anchors.centerIn: photoMask
  }

  Text {
    id: deputyGeneralName
    anchors.horizontalCenter: deputySplit.horizontalCenter
    y: 21
    font.family: Config.libianName
    font.pixelSize: 16
    opacity: 0.9
    horizontalAlignment: Text.AlignHCenter
    lineHeight: 14
    lineHeightMode: Text.FixedHeight
    color: "white"
    width: 18
    wrapMode: Text.WrapAnywhere
    text: Lua.tr(root.deputyGeneral)
    style: Text.Outline
  }

  Colorize {
    anchors.fill: photoMaskEffect
    source: photoMaskEffect
    saturation: 0
    opacity: (root.dead || root.surrendered) ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 300 } }
  }

  Behavior on x {
    NumberAnimation { duration: 600; easing.type: Easing.InOutQuad }
  }

  Behavior on y {
    NumberAnimation { duration: 600; easing.type: Easing.InOutQuad }
  }

  GlowText {
    id: playerName
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.top
    anchors.topMargin: 2
    width: parent.width

    font.pixelSize: 12
    text: {
      let ret = screenName;
      if (Config.blockedUsers?.includes(screenName))
        ret = Lua.tr("<Blocked> ") + ret;
      return ret;
    }
    visible: !Config.hideScreenName
    elide: root.playerid === Cpp.self.id ? Text.ElideNone : Text.ElideMiddle
    horizontalAlignment: Qt.AlignHCenter
    glow.radius: 6
  }

  Game.ChatBubble {
    id: chat
    width: parent.width
    z: 9
  }

  MetroButton {
    id: skinIcon
    width: 40
    height: 22
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.rightMargin: 10
    anchors.topMargin: 100
    text: Lua.tr("Change Skin")
    textFont.pixelSize: 12
    visible: false

    onClicked: {
      roomScene.showInfoPopup(Qt.createComponent("LunarLtk.Pages.InfoPopups", "SkinsDetail"), {
        skins: Ltk.getSkinNamesByGeneral(root.general),
        deputy_skins: Ltk.getSkinNamesByGeneral(root.deputyGeneral),
        orig_general: root.general,
        orig_deputy: root.deputyGeneral,
      });
    }

    HoverHandler {
      cursorShape: Qt.PointingHandCursor
    }

    Timer {
      id: cooldownTimer
      interval: 5000
      running: false
    }
  }

  // HoverHandler {
  //   id: hover
  //   onHoveredChanged: {
  //     if (hovered && root.enableChangeSkin && (roomScene.dataModel?.dashboardId === root.playerid) && !Config.observing && !cooldownTimer.running && (Ltk.getSkinNamesByGeneral(root.general).length > 0 || Ltk.getSkinNamesByGeneral(root.deputyGeneral).length > 0) || Cpp.quickStartMode) {
  //       skinIcon.visible = true;
  //     } else {
  //       skinIcon.visible = false;
  //     }
  //   }
  // }

  function refreshSkins() {
    if (root.playerid === roomScene.dataModel?.dashboardId && !Config.observing && !Config.banChangeSkin) {
      let command = "changeskin,";
      const source = root.getConfigSkin(root.general);
      command = command + source + ","
      const deputySource = root.getConfigSkin(root.deputyGeneral);
      command = command + deputySource

      Cpp.notifyServer("PushRequest", command)
    }
  }

  function playSkinAction(action, generalName) {
    if (Config.banChangeSkin) return false;
    let played = false;
    // 局内骨骼由可见的 skeletonPortrait 绘制；skin/deputySkin 是藏在 OpacityMask 里的旧层，
    // 动作必须发给实际显示的那一层，否则骨骼会一直待机。
    const mainTarget = root.mainSkeletonActive ? mainSkeletonPortrait : skin;
    if (!generalName || generalName === skin.general) played = mainTarget.playAction(action) || played;
    const deputyTarget = root.deputySkeletonActive ? deputySkeletonPortrait : deputySkin;
    if (root.deputyGeneral && (!generalName || generalName === deputySkin.general))
      played = deputyTarget.playAction(action) || played;
    return played;
  }

  function chat(msg) {
    chat.text = msg;
    chat.visible = true;
    chat.show();

  }
  function getConfigSkin(general) {
    const enabledSkins = Config.enabledSkins ?? {}
    if (enabledSkins[general] !== undefined) {
      return enabledSkins[general]
    }
    return ""
  }
}
