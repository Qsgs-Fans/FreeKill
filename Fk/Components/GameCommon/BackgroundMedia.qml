// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtMultimedia

Item {
  id: root
  property string source
  property string fallbackSource
  readonly property string path: source.split(/[?#]/)[0].toLowerCase()
  readonly property bool video: /\.(mp4|m4v|webm|mov|mkv|avi|3gp|mpg|ogv|flv|ts)$/.test(path)
  readonly property bool running: visible && Qt.application.state !== Qt.ApplicationHidden
                                  && Qt.application.state !== Qt.ApplicationSuspended
  signal failed()
  clip: true

  Image {
    anchors.fill: parent
    z: 1
    fillMode: Image.PreserveAspectCrop
    source: visible ? root.fallbackSource : ""
    visible: !media.item || !media.item.ready
  }

  Loader {
    id: media
    anchors.fill: parent
    active: root.visible && root.source !== "" && root.source !== root.fallbackSource
            && (!root.video || root.running)
    sourceComponent: root.video ? movie : root.path.endsWith(".gif") ? animation : picture
  }

  Component {
    id: picture
    Image {
      readonly property bool ready: status === Image.Ready
      asynchronous: true
      sourceSize: Qt.size(2560, 2560)
      cache: false
      fillMode: Image.PreserveAspectCrop
      source: root.source
      onStatusChanged: if (status === Image.Error) root.failed()
    }
  }

  Component {
    id: animation
    AnimatedImage {
      readonly property bool ready: status === Image.Ready
      cache: false
      playing: root.running
      paused: !root.running
      fillMode: Image.PreserveAspectCrop
      source: root.source
      onStatusChanged: if (status === Image.Error) root.failed()
    }
  }

  Component {
    id: movie
    VideoOutput {
      id: output
      readonly property bool ready: player.hasVideo && player.error === MediaPlayer.NoError
      fillMode: VideoOutput.PreserveAspectCrop
      MediaPlayer {
        id: player
        source: root.source
        videoOutput: output
        loops: MediaPlayer.Infinite

        function ensurePlay() {
          if (root.running && source.toString() !== "" && playbackState !== MediaPlayer.PlayingState) {
            play();
          }
        }

        Component.onCompleted: ensurePlay()
        Component.onDestruction: {
          stop();
          source = "";
        }
        onSourceChanged: ensurePlay()
        onHasVideoChanged: if (hasVideo) ensurePlay()
        onMediaStatusChanged: {
          if (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia) {
            ensurePlay();
          } else if (mediaStatus === MediaPlayer.InvalidMedia) {
            root.failed();
          }
        }
        onErrorOccurred: root.failed()
      }
    }
  }
}
