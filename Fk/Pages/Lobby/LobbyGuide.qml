// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import QtQuick.Shapes
import Fk
import Fk.Widgets as W

Basic.Popup {
  id: guide
  required property var topics
  required property Item wallpaper
  property int topicIndex: -1
  property int stepIndex: 0
  property bool notes: true
  property var preview: null
  readonly property var route: {
    const result = [];
    topics.forEach((topic, i) => {
      if (topicIndex < 0 || topicIndex === i)
        topic.steps.forEach(step => result.push({ topic, step }));
    });
    return result;
  }
  readonly property var current: notes ? null : route[stepIndex]
  readonly property bool last: stepIndex === route.length - 1
  readonly property real unit: Config.winScale || 1

  parent: Overlay.overlay
  width: parent ? parent.width : 0
  height: parent ? parent.height : 0
  padding: 0
  z: 500
  modal: true
  dim: false
  focus: true
  closePolicy: Popup.CloseOnEscape
  background: Item {}

  function showNotes() {
    closePreview();
    notes = true;
    open();
  }

  function startAll() { start(-1); }

  function start(index) {
    stepIndex = 0;
    topicIndex = index;
    notes = false;
    open();
    moveTo(0);
  }

  function closePreview() {
    if (preview) preview.close();
    preview = null;
  }

  function moveTo(index) {
    closePreview();
    stepIndex = index;
    // 只预览本地面板，点击由引导接管，不提交筛选、聊天或建房操作。
    preview = current.step.preview ?? null;
    if (preview) preview.open();
    stage.forceActiveFocus();
    stage.locate();
  }

  function advance() {
    if (!last) moveTo(stepIndex + 1);
    else if (topicIndex >= 0) showNotes();
    else close();
  }

  onOpened: Qt.callLater(stage.locate)
  onAboutToHide: closePreview()

  component Paper: Item {
    Rectangle {
      anchors.fill: parent
      color: Qt.alpha(Config.surfaceColor, 0.92)
      radius: 18
      border.color: Config.outlineVariantColor
    }
  }

  component Heading: Text {
    color: Config.surfaceTextColor
    font.family: Config.fontBody
    font.pixelSize: Config.uiFontSize(16)
    font.weight: Font.Bold
  }

  component Body: Text {
    color: Config.surfaceVarTextColor
    font.family: Config.fontBody
    font.pixelSize: Config.uiFontSize(13)
    wrapMode: Text.Wrap
  }

  contentItem: Item {
    Item {
      id: stage
      transformOrigin: Item.TopLeft
      scale: guide.unit
      width: parent.width / scale
      height: parent.height / scale
      readonly property color shade: "#aa0a101b"
      property rect hole: Qt.rect(0, 0, 0, 0)
      readonly property Item target: guide.current?.step.target ?? null

      // mapToItem 同时处理顶栏的独立缩放和弹窗的物理像素坐标。
      function locate() {
        if (!guide.visible || guide.notes) return;
        const item = guide.preview ? guide.preview.contentItem : target;
        if (!item || !item.width || !item.height) return;
        if (guide.preview && !guide.preview.opened) return;
        let rect;
        if (guide.current.step.roomCard) {
          // 取当前可见的一张卡，避开已经滚出屏幕的首行和格子间距。
          const card = item.itemAt(item.cellWidth / 2, item.contentY + item.cellHeight - 10);
          rect = card ? card.mapToItem(stage, card.cardOffsetX ?? 0, card.cardOffsetY ?? 0,
                                       card.cardWidth ?? card.width, card.cardHeight ?? card.height)
                      : item.mapToItem(stage, 0, 0, item.cellWidth, item.cellHeight);
        } else {
          rect = item.mapToItem(stage, 0, 0, item.width, item.height);
        }
        // 高亮边缘对齐窗口像素。
        const snap = v => Math.round(v * scale) / scale;
        const left = snap(Math.max(5, rect.x - 5));
        const top = snap(Math.max(5, rect.y - 5));
        const right = snap(Math.min(width - 5, rect.x + rect.width + 5));
        const bottom = snap(Math.min(height - 5, rect.y + rect.height + 5));
        hole = Qt.rect(left, top, Math.max(0, right - left), Math.max(0, bottom - top));
      }
      onScaleChanged: Qt.callLater(locate)
      onWidthChanged: Qt.callLater(locate)
      onHeightChanged: Qt.callLater(locate)
      onTargetChanged: Qt.callLater(locate)
      Connections {
        target: stage.target
        function onXChanged() { Qt.callLater(stage.locate); }
        function onYChanged() { Qt.callLater(stage.locate); }
        function onWidthChanged() { Qt.callLater(stage.locate); }
        function onHeightChanged() { Qt.callLater(stage.locate); }
      }
      Connections {
        target: guide.preview
        function onOpened() { stage.locate(); stage.forceActiveFocus(); }
      }
      Keys.onEscapePressed: guide.close()
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onWheel: wheel => wheel.accepted = true
      }

      readonly property bool moving: !!guide.preview && !guide.preview.opened
      Rectangle { anchors.fill: parent; color: stage.shade; visible: guide.notes || stage.moving }
      Item {
        anchors.fill: parent
        visible: !guide.notes && !stage.moving
        // 用一个镂空路径绘制遮罩，避免拼接半透明矩形时的重叠细线。
        Shape {
          anchors.fill: parent
          ShapePath {
            fillColor: stage.shade
            fillRule: ShapePath.OddEvenFill
            strokeWidth: -1
            startX: 0
            startY: 0
            PathLine { x: stage.width; y: 0 }
            PathLine { x: stage.width; y: stage.height }
            PathLine { x: 0; y: stage.height }
            PathLine { x: 0; y: 0 }
            PathMove { x: spot.x; y: spot.y }
            PathLine { x: spot.x + spot.width; y: spot.y }
            PathLine { x: spot.x + spot.width; y: spot.y + spot.height }
            PathLine { x: spot.x; y: spot.y + spot.height }
            PathLine { x: spot.x; y: spot.y }
          }
        }
        Rectangle {
          id: spot
          x: stage.hole.x
          y: stage.hole.y
          width: stage.hole.width
          height: stage.hole.height
          radius: 10
          color: "transparent"
          border.color: "white"
          border.width: 2
          Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: 13
            color: "transparent"
            border.color: Config.primaryColor
            border.width: 3
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: guide.advance()
          }
        }
      }

      Paper {
        id: notebook
        visible: guide.notes
        anchors.centerIn: parent
        width: Math.min(parent.width - 64, 940)
        height: Math.min(parent.height - 36, entries.implicitHeight + header.height + 48)
        RowLayout {
          id: header
          x: 22
          y: 16
          width: parent.width - 44
          spacing: 12
          W.UiIcon { name: "book"; size: 24; iconColor: Config.primaryColor }
          Heading { text: "新手引导" }
          Body { text: "功能笔记"; Layout.fillWidth: true }
          W.MButton {
            text: "完整引导"
            variant: "gold"
            iconName: "play"
            onClicked: guide.startAll()
          }
          W.MIconButton {
            iconName: "close"
            Accessible.name: "关闭"
            onClicked: guide.close()
          }
        }
        Flickable {
          anchors.top: header.bottom
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.margins: 18
          anchors.topMargin: 14
          contentWidth: width
          contentHeight: entries.implicitHeight
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          GridLayout {
            id: entries
            width: parent.width
            columns: width >= 730 ? 2 : 1
            rowSpacing: 12
            columnSpacing: 12
            uniformCellWidths: true
            Repeater {
              model: guide.topics
              delegate: Rectangle {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: Math.max(108, copy.implicitHeight + 30)
                color: Qt.alpha(Config.surfaceColor, 0.54)
                border.color: Config.outlineVariantColor
                radius: 12
                RowLayout {
                  anchors.fill: parent
                  anchors.margins: 16
                  spacing: 12
                  Rectangle {
                    implicitWidth: 40
                    implicitHeight: 40
                    radius: 12
                    color: Config.primaryContainerColor
                    W.UiIcon {
                      name: modelData.icon
                      anchors.centerIn: parent
                      iconColor: Config.primaryContainerTextColor
                      size: 21
                    }
                  }
                  ColumnLayout {
                    id: copy
                    Layout.fillWidth: true
                    spacing: 5
                    Heading { text: modelData.title }
                    Body { Layout.fillWidth: true; text: modelData.note }
                  }
                  W.MButton {
                    text: "引导"
                    variant: "tonal"
                    onClicked: guide.start(index)
                  }
                }
              }
            }
          }
        }
      }

      Paper {
        id: tip
        visible: !guide.notes && !stage.moving
        width: Math.min(416, stage.width - 32)
        height: content.implicitHeight + 36
        readonly property real below: stage.hole.y + stage.hole.height + 18
        readonly property bool beside: !!guide.preview ||
            (stage.hole.y < height + 32 && below + height > stage.height - 14)
        x: {
          const centered = stage.hole.x + (stage.hole.width - width) / 2;
          const side = stage.hole.x > stage.width / 2 ? stage.hole.x - width - 24
                                                      : stage.hole.x + stage.hole.width + 24;
          return Math.max(16, Math.min(stage.width - width - 16, beside ? side : centered));
        }
        y: beside ? (stage.height - height) / 2 :
            (stage.hole.y >= height + 32 ? stage.hole.y - height - 18 : below)
        ColumnLayout {
          id: content
          x: 20
          y: 18
          width: parent.width - 40
          spacing: 12
          RowLayout {
            Layout.fillWidth: true
            spacing: 10
            W.UiIcon { name: guide.current?.topic.icon ?? "book"; size: 21; iconColor: Config.primaryColor }
            Heading { Layout.fillWidth: true; text: guide.current?.topic.title ?? "" }
            Body {
              text: (guide.stepIndex + 1) + " / " + guide.route.length
              color: Config.primaryColor
              font.weight: Font.DemiBold
            }
          }
          Rectangle {
            Layout.fillWidth: true
            implicitHeight: 4
            radius: 2
            color: Config.outlineVariantColor
            Rectangle {
              radius: 2
              height: parent.height
              width: parent.width * (guide.stepIndex + 1) / Math.max(1, guide.route.length)
              color: Config.primaryColor
            }
          }
          Body { Layout.fillWidth: true; text: guide.current?.step.text ?? "" }
          RowLayout {
            Layout.fillWidth: true
            W.MButton {
              text: "上一步"
              variant: "ghost"
              visible: guide.stepIndex > 0
              onClicked: guide.moveTo(guide.stepIndex - 1)
            }
            Item { Layout.fillWidth: true }
            W.MButton {
              text: guide.last ? "完成" : "下一步"
              iconName: guide.last ? "check" : "arrowRight"
              variant: "gold"
              onClicked: guide.advance()
            }
          }
        }
      }

      W.MButton {
        id: leave
        visible: !guide.notes
        x: 16
        y: 14
        text: "退出引导"
        iconName: "close"
        onClicked: guide.close()
      }
    }
  }
}
