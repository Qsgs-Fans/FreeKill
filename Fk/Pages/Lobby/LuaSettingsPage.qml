// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

import Fk
import Fk.Widgets as W

Item {
  id: root

  property string configName
  property var dynamicChildObject: []
  required property var config
  property bool isBoardgame: false
  property string gameModeName
  property bool needcopy: false
  property bool updatingData: false
  property bool hasOptions: false

  signal settingsUpdated()

  W.PreferencePage {
    id: prefPage
    anchors.fill: parent
    groupWidth: width - 44

    RowLayout {
      id: headerRow
      Layout.fillWidth: true
      Layout.topMargin: 6
      spacing: 10

      Text {
        text: root.isBoardgame ? "游戏设置" : "模式设置"
        color: Config.surfaceTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(18)
        font.weight: Font.Bold
      }
      Text {
        text: root.isBoardgame ? "选将、手气卡与通用规则" : ("当前模式专属规则 · " + Lua.tr(root.gameModeName))
        color: Config.surfaceFaintTextColor
        font.family: Config.fontBody
        font.pixelSize: Config.uiFontSize(12)
        Layout.alignment: Qt.AlignBottom
        Layout.bottomMargin: 2
      }
      Item { Layout.fillWidth: true }
    }
  }

  ColumnLayout {
    anchors.centerIn: root
    visible: root.dynamicChildObject.length === 0
    spacing: 10

    Rectangle {
      Layout.alignment: Qt.AlignHCenter
      width: 48
      height: 48
      radius: 24
      color: Config.surface2Color
      border.width: 1
      border.color: Config.outlineVariantColor

      W.UiIcon {
        anchors.centerIn: parent
        name: root.isBoardgame ? "settings" : "flag"
        size: 20
        iconColor: Config.surfaceFaintTextColor
      }
    }

    Text {
      Layout.alignment: Qt.AlignHCenter
      text: "没有可配置项"
      font.family: Config.fontBody
      font.pixelSize: Config.uiFontSize(15)
      font.weight: Font.DemiBold
      color: Config.surfaceVarTextColor
    }

    Text {
      Layout.alignment: Qt.AlignHCenter
      text: "当前所选模式无需调整此分类参数"
      font.family: Config.fontBody
      font.pixelSize: Config.uiFontSize(12)
      color: Config.surfaceFaintTextColor
    }
  }

  function buildComponent(data, parent) {
    const component = Lua.createComponent(data._qml);
    if (component.status != Component.Ready) return;

    const propDict = {};
    for (const k in data) {
      if (!k.startsWith("_")) {
        propDict[k] = data[k];
      }
    }

    if (propDict["subTitle"]) {
      propDict["subTitle"] = Lua.tr(propDict["subTitle"]);
    }

    if (propDict["title"]) {
      if (!propDict["subTitle"]) {
        const subTitle = "help: " + propDict["title"];
        if (Lua.tr(subTitle) != subTitle) {
          propDict["subTitle"] = Lua.tr(subTitle);
        }
      }
      propDict["title"] = Lua.tr(propDict["title"]);
    }

    const settingsKey = data["_settingsKey"];
    const obj = component.createObject(parent, propDict);
    if (obj.value !== null && obj.value !== undefined) {
      const cfg = root.config[root.isBoardgame ? "_game" : "_mode"];
      if (cfg[settingsKey]) {
        obj.value = cfg[settingsKey];
      } else {
        cfg[settingsKey] = obj.value;
      }
    }
    obj.valueChanged?.connect(() => {
      if (!settingsKey) return;
      const cfg = root.config[root.isBoardgame ? "_game" : "_mode"];
      cfg[settingsKey] = obj.value;
      if (root.needcopy && !root.updatingData) {
        root.settingsUpdated();
      }
      Db.saveModeSettings(root.configName, cfg);
    });

    for (const v of data._children) {
      buildComponent(v, obj);
    }

    return obj;
  }

  // 非当前页的控件会继承父项的隐藏状态，按设置数据判断是否可编辑。
  // Qt/Lua 返回的列表可能是 QVariantList（Array.isArray 为 false），统一按 length 遍历。
  function hasEditableOptions(data) {
    if (!data || !data.length) return false;
    for (let i = 0; i < data.length; i++) {
      const group = data[i];
      if (!group || group.visible === false || group.enabled === false) continue;
      const children = group._children;
      if (children && children.length > 0) {
        for (let j = 0; j < children.length; j++) {
          const option = children[j];
          if (option && option.visible !== false && option.enabled !== false) return true;
        }
      } else if (group._settingsKey) {
        return true;
      }
    }
    return false;
  }

  function loadSettingsUI(data) {
    const newChildren = [];
    const cfg = root.config[root.isBoardgame ? "_game" : "_mode"];
    const newConf = Object.keys(cfg).length === 0;

    for (const dat of data) {
      newChildren.push(buildComponent(dat, prefPage.layout));
    }

    for (const v of dynamicChildObject) {
      v.destroy();
    }
    dynamicChildObject = newChildren;
    hasOptions = hasEditableOptions(data);

    if (newConf) {
      Db.saveModeSettings(root.configName, cfg);
    }
  }

  function updateSettingsUI() {
    if (!root.gameModeName) return;
    updatingData = true;
    const getUIData = Lua.fn("GetUIDataOfSettings");
    const settingsData = getUIData(root.gameModeName, root.config, root.isBoardgame) ?? [];
    hasOptions = hasEditableOptions(settingsData);
    const assignDataToObject = (data, obj) => {
      const propDict = {};
      for (const k in data) {
        if (!k.startsWith("_")) {
          propDict[k] = data[k];
        }
      }
      if (propDict["subTitle"]) {
        propDict["subTitle"] = Lua.tr(propDict["subTitle"]);
      }
      if (propDict["title"]) {
        if (!propDict["subTitle"]) {
          const subTitle = "help: " + propDict["title"];
          if (Lua.tr(subTitle) != subTitle) {
            propDict["subTitle"] = Lua.tr(subTitle);
          }
        }
        propDict["title"] = Lua.tr(propDict["title"]);
      }
      for (const k in propDict) {
        obj[k] = propDict[k];
      }
    };
    for (let i = 0; i < settingsData.length; i++) {
      const dat = settingsData[i];
      const obj = dynamicChildObject[i];
      if (!obj) continue;
      assignDataToObject(dat, obj);
      for (let j = 0; j < dat["_children"].length; j++) {
        assignDataToObject(dat["_children"][j], obj.children[j + 1]);
      }
    }
    updatingData = false;
  }
}
