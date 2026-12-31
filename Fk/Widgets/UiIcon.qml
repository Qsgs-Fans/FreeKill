// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Fk

Item {
  id: root

  property string name: "dot"
  property int size: 16
  property real strokeWidth: 1.7
  property color iconColor: Config.surfaceTextColor

  implicitWidth: size
  implicitHeight: size
  width: size
  height: size

  readonly property var iconMap: ({
    moon: '<path d="M20.2 14.6A8.6 8.6 0 1 1 9.4 3.8a7 7 0 0 0 10.8 10.8z"/>',
    home: '<path d="M3.5 11L12 4l8.5 7v8.5a1 1 0 0 1-1 1h-4.8v-6H9.3v6H4.5a1 1 0 0 1-1-1z"/>',
    server: '<rect x="3" y="4" width="18" height="7" rx="2"/><rect x="3" y="13" width="18" height="7" rx="2"/><path d="M7 7.5h.01M7 16.5h.01"/>',
    users: '<circle cx="9" cy="8" r="3.2"/><path d="M3 20c0-3.3 2.7-5.6 6-5.6s6 2.3 6 5.6"/><path d="M16 4.8a3.2 3.2 0 0 1 0 6.4"/><path d="M18 14.7c2 .7 3 2.5 3 5.3"/>',
    user: '<circle cx="12" cy="8" r="3.6"/><path d="M4.5 20c0-4 3.4-6.4 7.5-6.4s7.5 2.4 7.5 6.4"/>',
    cards: '<rect x="3.5" y="6" width="11" height="14.5" rx="2"/><path d="M8.5 3.2h9a2 2 0 0 1 2 2V17"/>',
    book: '<path d="M4 5.2A2.2 2.2 0 0 1 6.2 3H20v15.5H6.2A2.2 2.2 0 0 0 4 20.7z"/><path d="M4 20.7A2.2 2.2 0 0 1 6.2 18.5H20V21H6.2A2.2 2.2 0 0 1 4 20.7z"/>',
    video: '<rect x="3" y="6" width="13" height="12" rx="2.5"/><path d="M16 10.2l5-3v9.6l-5-3z"/>',
    more: '<circle cx="7.5" cy="7.5" r="1.6" fill="currentColor" stroke="none"/><circle cx="16.5" cy="7.5" r="1.6" fill="currentColor" stroke="none"/><circle cx="7.5" cy="16.5" r="1.6" fill="currentColor" stroke="none"/><circle cx="16.5" cy="16.5" r="1.6" fill="currentColor" stroke="none"/>',
    dots: '<circle cx="6" cy="12" r="1.6" fill="currentColor" stroke="none"/><circle cx="12" cy="12" r="1.6" fill="currentColor" stroke="none"/><circle cx="18" cy="12" r="1.6" fill="currentColor" stroke="none"/>',
    settings: '<path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/><circle cx="12" cy="12" r="3"/>',
    filter: '<path d="M3.5 5h17l-6.6 8v5.6L10 20.6v-7.6z"/>',
    refresh: '<path d="M20.5 12a8.5 8.5 0 1 1-2.5-6"/><path d="M20.5 3.5V9H15"/>',
    plus: '<path d="M12 5v14M5 12h14"/>',
    minus: '<path d="M5 12h14"/>',
    close: '<path d="M6 6l12 12M18 6L6 18"/>',
    search: '<circle cx="11" cy="11" r="7"/><path d="M16.5 16.5L21 21"/>',
    lock: '<rect x="5" y="11" width="14" height="10" rx="2.2"/><path d="M8 11V7.5a4 4 0 0 1 8 0V11"/>',
    star: '<path d="M12 3.5l2.6 5.4 5.9.8-4.3 4.1 1 5.8-5.2-2.8-5.2 2.8 1-5.8L3.5 9.7l5.9-.8z"/>',
    starFill: '<path d="M12 3.5l2.6 5.4 5.9.8-4.3 4.1 1 5.8-5.2-2.8-5.2 2.8 1-5.8L3.5 9.7l5.9-.8z" fill="currentColor"/>',
    crown: '<path d="M3 8l4.2 4L12 5l4.8 7L21 8l-2 11H5z"/>',
    check: '<path d="M4.5 12.5l5 5L20 6.5"/>',
    chevDown: '<path d="M6 9l6 6 6-6"/>',
    chevUp: '<path d="M6 15l6-6 6 6"/>',
    chevRight: '<path d="M9 6l6 6-6 6"/>',
    chevLeft: '<path d="M15 6l-6 6 6 6"/>',
    arrowLeft: '<path d="M19 12H5M11 18l-6-6 6-6"/>',
    arrowRight: '<path d="M5 12h14M13 6l6 6-6 6"/>',
    arrowUp: '<path d="M12 19V5M6 11l6-6 6 6"/>',
    arrowDown: '<path d="M12 5v14M6 13l6 6 6-6"/>',
    ban: '<circle cx="12" cy="12" r="8.5"/><path d="M6 6l12 12"/>',
    shield: '<path d="M12 3l8 3v6c0 5-3.4 8-8 9-4.6-1-8-4-8-9V6z"/><path d="M8.5 12l2.5 2.5 4.5-5"/>',
    flag: '<path d="M5 21V4"/><path d="M5 5h12l-2.2 4L17 13H5"/>',
    info: '<circle cx="12" cy="12" r="8.5"/><path d="M12 11v6M12 7.6h.01"/>',
    edit: '<path d="M4 20h4L19 9l-4-4L4 16z"/><path d="M14 6l4 4"/>',
    download: '<path d="M12 4v11M7 11l5 5 5-5M5 20h14"/>',
    upload: '<path d="M12 20V9M7 13l5-5 5 5M5 4h14"/>',
    trash: '<path d="M4 7h16M9.5 7V4h5v3M6.5 7l1 13h9l1-13"/>',
    chat: '<path d="M4 5h16v11H9.5L4 20z"/>',
    clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
    trophy: '<path d="M7.5 4h9v4.5a4.5 4.5 0 0 1-9 0z"/><path d="M7.5 6H4v1.5A3 3 0 0 0 7 10.5"/><path d="M16.5 6H20v1.5A3 3 0 0 1 17 10.5"/><path d="M12 13v4M8 20h8"/>',
    volume: '<path d="M4 9.5v5h3.5L12 18V6L7.5 9.5z"/><path d="M15.5 9a4 4 0 0 1 0 6"/><path d="M18 6.5a7.5 7.5 0 0 1 0 11"/>',
    music: '<path d="M9 18V6l10-2v12"/><circle cx="6.5" cy="18" r="2.5"/><circle cx="16.5" cy="16" r="2.5"/>',
    image: '<rect x="3" y="5" width="18" height="14" rx="2.2"/><circle cx="8.3" cy="10" r="1.5"/><path d="M21 15.5l-5-5-8 8"/>',
    gamepad: '<rect x="2.5" y="7" width="19" height="10.5" rx="4.5"/><path d="M7 10.5v3M5.5 12h3"/><circle cx="15.5" cy="11" r="1" fill="currentColor" stroke="none"/><circle cx="17.8" cy="13.3" r="1" fill="currentColor" stroke="none"/>',
    wifi: '<path d="M4 9.5a12 12 0 0 1 16 0"/><path d="M7 13a7.5 7.5 0 0 1 10 0"/><circle cx="12" cy="17" r="1.2" fill="currentColor" stroke="none"/>',
    eye: '<path d="M2.5 12S6.5 5.5 12 5.5 21.5 12 21.5 12 17.5 18.5 12 18.5 2.5 12 2.5 12z"/><circle cx="12" cy="12" r="2.8"/>',
    list: '<path d="M8 6h12M8 12h12M8 18h12"/><path d="M4 6h.01M4 12h.01M4 18h.01"/>',
    layers: '<path d="M12 3l9 5-9 5-9-5z"/><path d="M3 13l9 5 9-5"/>',
    box: '<path d="M3.5 7.5L12 3l8.5 4.5v9L12 21l-8.5-4.5z"/><path d="M3.5 7.5L12 12l8.5-4.5M12 12v9"/>',
    palette: '<path d="M12 3.5a8.5 8.5 0 1 0 0 17c1.4 0 2-1 2-1.8 0-1.6 1.2-1.7 2.3-1.7h1.4c1.5 0 2.8-1.3 2.8-3.4C20.5 8 16.7 3.5 12 3.5z"/><circle cx="7.8" cy="11" r="1" fill="currentColor" stroke="none"/><circle cx="11" cy="7.6" r="1" fill="currentColor" stroke="none"/><circle cx="15" cy="8.8" r="1" fill="currentColor" stroke="none"/>',
    exit: '<path d="M10 4H5.5A1.5 1.5 0 0 0 4 5.5v13A1.5 1.5 0 0 0 5.5 20H10"/><path d="M15 8l4 4-4 4M19 12H9"/>',
    play: '<path d="M8 5.5l11 6.5-11 6.5z"/>',
    pause: '<rect x="6.5" y="5.5" width="3.5" height="13" rx="1"/><rect x="14" y="5.5" width="3.5" height="13" rx="1"/>',
    sliders: '<path d="M4 7h10M18 7h2M4 17h4M12 17h8"/><circle cx="16" cy="7" r="2"/><circle cx="10" cy="17" r="2"/>',
    target: '<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="3"/>',
    rotate: '<path d="M4 12a8 8 0 0 1 14-5.3L20 9"/><path d="M20 4v5h-5"/><path d="M20 12a8 8 0 0 1-14 5.3L4 15"/><path d="M4 20v-5h5"/>',
    dot: '<circle cx="12" cy="12" r="3" fill="currentColor" stroke="none"/>',
    spark: '<path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z"/>',
    wave: '<path d="M3 12c2-4 4-4 6 0s4 4 6 0 4-4 6 0"/>',
    cloud: '<path d="M7 18.5a4 4 0 0 1-.6-7.95A5.5 5.5 0 0 1 17.2 9.2 4 4 0 0 1 17.5 18.5z"/>',
    link: '<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1.2 1.2"/><path d="M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1.2-1.2"/>',
    smile: '<circle cx="12" cy="12" r="8.5"/><path d="M8.4 13.8a4 4 0 0 0 7.2 0"/><path d="M9 9.4h.01M15 9.4h.01"/>',
    send: '<path d="M21 3L10.4 13.6"/><path d="M21 3l-6.6 18-4-8-8-4z"/>',
    copy: '<rect x="9" y="9" width="11" height="11" rx="2"/><path d="M5 15H4.5A1.5 1.5 0 0 1 3 13.5v-9A1.5 1.5 0 0 1 4.5 3h9A1.5 1.5 0 0 1 15 4.5V5"/>',
    code: '<path d="M8.5 7l-5 5 5 5M15.5 7l5 5-5 5"/>',
    bookmark: '<path d="M6 4h12a1 1 0 0 1 1 1v15.5l-7-4-7 4V5a1 1 0 0 1 1-1z"/>',
    pin: '<path d="M9 4h6l-1 6 3 3v2H7v-2l3-3z"/><path d="M12 15v6"/>'
  })

  function cssColor(c) {
    const r = Math.round(c.r * 255);
    const g = Math.round(c.g * 255);
    const b = Math.round(c.b * 255);
    const a = Math.round(c.a * 1000) / 1000;
    return a >= 0.999 ? ("rgb(" + r + "," + g + "," + b + ")")
                      : ("rgba(" + r + "," + g + "," + b + "," + a + ")");
  }

  readonly property string svgUri: {
    const col = cssColor(root.iconColor);
    const body = (iconMap[root.name] || iconMap.dot).replace(/currentColor/g, col);
    const s = Math.max(12, root.size);
    const xml = '<svg xmlns="http://www.w3.org/2000/svg" width="' + s + '" height="' + s +
      '" viewBox="0 0 24 24" fill="none" stroke="' + col + '" stroke-width="' + root.strokeWidth +
      '" stroke-linecap="round" stroke-linejoin="round">' + body + '</svg>';
    return "data:image/svg+xml;utf8," + encodeURIComponent(xml);
  }

  Image {
    anchors.fill: parent
    source: root.svgUri
    sourceSize: Qt.size(Math.max(24, root.size * 2), Math.max(24, root.size * 2))
    fillMode: Image.PreserveAspectFit
    smooth: true
  }
}
