.pragma library

// Keep these conversions identical to LunarLtk/Components/Photo/SkinArea.qml.
function skeletonTransform(layer, width, height, renderScale) {
    return { x: width * layer.x, y: height * layer.y,
        scale: layer.scale * height / renderScale / 175,
        rotation: layer.rotation || 0 };
}
function newLayer(role) {
    return { role: role, skeleton: "", atlas: "", x: 0.5, y: 0.5,
        scale: 1, rotation: 0, normal: "DaiJi", shown: "", attack: "", skill: "", hurt: "", kill: "", visible: true };
}
function completeLayerOrder(order, count) {
    var existing = order.filter(function(index) { return index < count; });
    var added = [];
    for (var i = count - 1; i >= 0; --i) {
        if (existing.indexOf(i) === -1) added.push(i);
    }
    return added.concat(existing);
}
var animationKeys = ["normal", "shown", "attack", "skill", "hurt", "kill"];
function bodyLayers(layers) {
    var main = layers[1];
    return layers.map(function(layer) {
        if (layer.extraSide !== "body" || layer.independent) return layer;
        return Object.assign({}, layer, {x:main.x, y:main.y, scale:main.scale, rotation:main.rotation});
    });
}
function linkBackgroundAnimations(layers) {
    var linked = layers.slice();
    var background = Object.assign({}, linked[0]);
    animationKeys.forEach(function(key) { background[key] = layers[1][key] || ""; });
    linked[0] = background;
    return linked;
}
function transformLayers(layers, indices, dx, dy, factor) {
    var x = 0, y = 0, minimum = 0, maximum = Infinity;
    indices.forEach(function(index) {
        var layer = layers[index];
        x += layer.x;
        y += layer.y;
        minimum = Math.max(minimum, Math.min(1, 0.001 / layer.scale));
        maximum = Math.min(maximum, Math.max(1, 100 / layer.scale));
    });
    factor = Math.max(minimum, Math.min(maximum, factor));
    if (factor === 1 && dx === 0 && dy === 0) return layers;
    x /= indices.length;
    y /= indices.length;
    var next = layers.slice();
    indices.forEach(function(index) {
        var layer = layers[index];
        next[index] = Object.assign({}, layer, {
            x: x + (layer.x - x) * factor + dx,
            y: y + (layer.y - y) * factor + dy,
            scale: Math.max(Math.min(0.001, layer.scale), Math.min(Math.max(100, layer.scale), layer.scale * factor))
        });
    });
    return next;
}
function number(value) { return Math.round(value * 1000000) / 1000000; }
// Bounds are in the native renderer's local coordinates, at skeleton scale 1.
// The sampling scale cancels against Item.scale in skeletonTransform().
function fitIntoFrame(bounds, width, height, padding) {
    if (!bounds || ![bounds.x, bounds.y, bounds.width, bounds.height, width, height, padding].every(function(n) {
        return typeof n === "number" && isFinite(n);
    }) || bounds.width <= 0 || bounds.height <= 0 || padding < 0 || width <= 2*padding || height <= 2*padding)
        throw new Error("没有有效的图像范围，无法适配立绘框。");
    var factor = Math.min((width - 2*padding)/bounds.width, (height - 2*padding)/bounds.height);
    var scale = factor * 175 / height;
    var x = (width/2 - (bounds.x + bounds.width/2)*factor)/width;
    var y = (height/2 - (bounds.y + bounds.height/2)*factor)/height;
    if (scale < 0.001 || scale > 100 || Math.abs(x) > 100 || Math.abs(y) > 100)
        throw new Error("适配结果超出可编辑范围，请检查素材单位或立绘框尺寸。");
    // Keep sufficient precision so rounding cannot push an edge outside its padding.
    return {scale: scale, x: x, y: y};
}
function animationDuration(animations, name) {
    for (var i = 0; i < animations.length; ++i) if (animations[i].name === name) return animations[i].duration;
    return -1;
}
function fileUrl(value) {
    value = String(value).trim().replace(/\\/g, "/");
    if (/^file:/i.test(value)) return value;
    if (/^[A-Za-z]:\//.test(value)) return "file:///" + encodeURI(value).replace(/#/g, "%23");
    if (value.indexOf("/") === 0) return "file://" + encodeURI(value).replace(/#/g, "%23");
    throw new Error("请选择本机文件，不支持网络地址或相对路径。");
}
function basename(url) {
    return decodeURIComponent(String(url).split("/").pop()).replace(/(?:\.skel\.json|\.(?:skel|json|atlas))$/i, "");
}
function atlasFor(url) { return String(url).replace(/(?:\.skel\.json|\.(?:skel|json|atlas))$/i, ".atlas"); }
function localPathKey(url) {
    var key = decodeURI(String(url));
    // FolderListModel canonicalizes Windows drive letters differently from QUrl.
    return /^file:\/\/\/[a-z]:/i.test(key) ? key.toLowerCase() : key;
}
function absolutePath(url) {
    var value = String(url || "");
    if (/^file:\/\/\/[A-Za-z]:\//i.test(value)) value = value.replace(/^file:\/\/\//i, "");
    else if (/^file:\/\/[^/]/i.test(value)) value = value.replace(/^file:\/\//i, "//");
    else if (/^file:\/\//i.test(value)) value = value.replace(/^file:\/\//i, "");
    try { value = decodeURIComponent(value); } catch (_) {}
    if (/^[A-Za-z]:[\\/]/.test(value) || /^\/\/[^/]/.test(value)) return value.replace(/\//g, "\\");
    return value;
}
function skeletonFiles(urls) {
    var files = Array.from(urls, String).filter(function(url) { return /\.(skel|json)$/i.test(url); });
    var binaries = new Set(files.filter(function(url) { return /\.skel$/i.test(url); }).map(localPathKey));
    var seen = new Set();
    return files.filter(function(url) {
        var key = localPathKey(url);
        if (seen.has(key) || (/\.json$/i.test(url) && binaries.has(localPathKey(url.replace(/(?:\.skel)?\.json$/i, ".skel"))))) return false;
        seen.add(key);
        return true;
    });
}
function clipboardAtlas(skeleton, atlases, allowAlternate) {
    var expected = localPathKey(atlasFor(skeleton));
    var match = atlases.find(function(atlas) { return localPathKey(atlas) === expected; });
    if (match) return match;
    if (allowAlternate && atlases.length === 1) {
        var directory = localPathKey(skeleton).replace(/[^/]*$/, "");
        if (localPathKey(atlases[0]).replace(/[^/]*$/, "") === directory) return atlases[0];
    }
    return atlasFor(skeleton);
}
// One set per folder and stem. Never assign a portrait variant to a full-body rig.
function mingjiangSet(files) {
    var groups = new Map();
    files.forEach(function(url) {
        var match = /^(hero_.+?)_(BgBack|BgFront|VxBack|VxFront|Ren)(\d*)$/i.exec(basename(url));
        if (!match) {
            match = /^(hero_.+?)_(?:bg_)?(back|front)(\d*)$/i.exec(basename(url));
            if (!match) return;
            match[2] = "bg" + match[2];
        }
        var key = localPathKey(url).replace(/[^/]+$/, "") + match[1].toLowerCase();
        if (!groups.has(key)) groups.set(key, {key:key, parts:[]});
        groups.get(key).parts.push({url:url, kind:match[2].toLowerCase(), number:Number(match[3])});
    });
    // Earlier exports have an unsuffixed body or a numbered body variant.
    groups.forEach(function(group) {
        if (group.parts.some(function(p) { return p.kind === "ren"; })) return;
        var variants = files.filter(function(url) {
            var path = localPathKey(url).replace(/[^/]+$/, "") + basename(url).toLowerCase();
            return path === group.key || path.replace(/_\d+$/, "") === group.key;
        });
        if (variants.length) {
            variants.sort(function(a,b) {
                var left = basename(a), right = basename(b);
                return left.length - right.length || left.localeCompare(right);
            });
            group.parts.push({url:variants[0],kind:"ren",number:0});
        }
    });
    var sets = Array.from(groups.values()).filter(function(group) {
        return group.parts.some(function(part) { return part.kind === "ren"; });
    });
    var bodies = sets.filter(function(group) { return !/_head$/i.test(group.key); });
    if (bodies.length) sets = bodies;
    if (sets.length > 1) return {ambiguous:true};
    if (!sets.length) {
        // Single-rig releases (including hero_*_q) can ship with a separate head.
        var single = files.filter(function(url) {
            return /^hero_.+/i.test(basename(url)) && !/_(?:head|(?:vx|bg)(?:front|back)\d*)$/i.test(basename(url));
        });
        var base = single.find(function(url) {
            var stem = localPathKey(url).replace(/\.(?:skel|json)$/i, "").toLowerCase();
            return files.every(function(other) {
                var path = localPathKey(other).replace(/\.(?:skel|json)$/i, "").toLowerCase();
                return path === stem || (path.startsWith(stem) && /^_(head|enemy|\d+)$/.test(path.slice(stem.length)));
            });
        });
        if (base && !groups.size) return {slots:["",base,""], extras:[], order:[2,1,0]};
        if (files.length && files.every(function(url) { return /^hero_/i.test(basename(url)); }))
            return groups.size ? {missingBody:true} : {ambiguous:true};
        return null;
    }
    var parts = sets[0].parts;
    function get(kind) {
        return parts.filter(function(p) { return p.kind === kind; })
            .sort(function(a,b) { return a.number-b.number; }).map(function(p) { return p.url; });
    }
    var backs = get("bgback").concat(get("vxback"));
    var fronts = get("bgfront").concat(get("vxfront"));
    var slots = [backs.shift() || "",get("ren")[0],fronts.shift() || ""];
    var extras = [], order = [0];
    function add(url, side) {
        order.push(3 + extras.length);
        extras.push({url:url, side:side});
    }
    backs.forEach(function(url) { add(url, "bg"); });
    order.push(1,2);
    fronts.forEach(function(url) { add(url, "front"); });
    return {slots:slots, extras:extras, order:order.reverse()};
}
function guessRole(url) {
    var name = basename(url).toLowerCase();
    if (/beijing|background|^bg$|背景/.test(name)) return "bg";
    if (/qianjing|foreground|^front$|前景|shouji|shoushang|hurt|damage|受伤|受击/.test(name)) return "front";
    if (/xingxiang|daiji|^body$|^ren$|人物/.test(name)) return "body";
    return "";
}
function quote(value) {
    return JSON.stringify(String(value)).replace(/\u2028/g, "\\u2028").replace(/\u2029/g, "\\u2029");
}
function extraData(layers, renderScale) {
    var result = { render_scale: number(renderScale) };
    layers.slice(0, 3).forEach(function(layer) {
        if (!layer.skeleton) return;
        result[layer.role + "_scale"] = number(layer.scale);
        result[layer.role + "_x_offset"] = number(layer.x);
        result[layer.role + "_y_offset"] = number(layer.y);
        if (layer.rotation) result[layer.role + "_rotation"] = number(layer.rotation);
        result[layer.role + "_normal_anim"] = layer.normal;
        result[layer.role + "_shown_anim"] = layer.shown;
        if (layer.kill || layers[1]?.mingjiang) result[layer.role + "_kill_anim"] = layer.kill || "";
        ["attack", "skill", "hurt"].forEach(function(action) { result[layer.role + "_" + action + "_anim"] = layer[action] || ""; });
    });
    return result;
}
function luaValue(value) {
    if (typeof value === "string") return quote(value);
    if (typeof value === "number" || typeof value === "boolean") return String(value);
    if (Array.isArray(value)) return "{ " + value.map(luaValue).join(", ") + " }";
    if (value && typeof value === "object") {
        return "{ " + Object.keys(value).map(function(key) {
            return "[" + quote(key) + "] = " + luaValue(value[key]);
        }).join(", ") + " }";
    }
    return "nil";
}
function luaExtra(layers, renderScale, retained, order) {
    var data = Object.assign(Object.create(null), retained, extraData(layers, renderScale));
    var sources = layers[1].bodySources || {};
    var overlays = layers[1].bodyOverlays || {};
    animationKeys.slice(1).forEach(function(action) {
        var name = sources[action];
        if (!name || !layers[1][action] || !layers.some(function(l) {
            return l.extraSide === "body" && l.skeleton && l.rigName === name;
        })) return;
        if (!data.body_sources) data.body_sources = {};
        data.body_sources[action] = name;
        if (overlays[action]) {
            if (!data.body_overlays) data.body_overlays = {};
            data.body_overlays[action] = true;
        }
    });
    if (data.body_sources || layers[1]?.mingjiang || layers.some(function(l) {
        return l.extraSide === "bg" || l.extraSide === "front";
    })) {
        // Keep the legacy name lists so older clients still draw the effects.
        delete data.extra_bg;
        delete data.extra_front;
        delete data.layer_settings;
        var settings = Object.create(null);
        var names = [];
        (order || completeLayerOrder([], layers.length)).forEach(function(i) {
            var l = layers[i];
            if (!l.skeleton || (i > 2 && !l.extraSide)) return;
            var name = l.rigName || basename(l.skeleton);
            if (l.extraSide === "body") {
                if (Object.values(data.body_sources || {}).indexOf(name) < 0) return;
                names.push(name);
                if (l.independent) settings[name] = { scale:number(l.scale), x_offset:number(l.x),
                    y_offset:number(l.y), body_rotation:number(l.rotation || 0) };
                return;
            }
            names.push(name);
            if (i < 3) return;
            var role = l.extraSide, key = "extra_" + role;
            if (!data[key]) data[key] = [];
            data[key].unshift(name);
            var params = {scale:number(l.scale), x_offset:number(l.x), y_offset:number(l.y), rotation:number(l.rotation || 0)};
            animationKeys.forEach(function(action) { params[action+"_anim"] = l[action] || ""; });
            Object.keys(params).forEach(function(field) {
                var inherited = data[role+"_"+field];
                if (field === "rotation" && inherited === undefined) inherited = 0;
                if (params[field] === inherited) delete params[field];
            });
            if (Object.keys(params).length) settings[name] = params;
        });
        if (names.length) data.layer_order = names;
        if (Object.keys(settings).length) data.layer_settings = settings;
    }
    return "extra_data = {\n" + Object.keys(data).map(function(key) {
        var field = /^[A-Za-z_][A-Za-z_0-9]*$/.test(key) ? key : "[" + quote(key) + "]";
        return "  " + field + " = " + luaValue(data[key]) + ",";
    }).join("\n") + "\n},";
}
function isEditableExtra(key) {
    return /^(render_scale|scale|x_offset|y_offset|rotation|(normal|shown|attack|skill|hurt|kill|special)_anim|(bg|body|front)_(scale|x_offset|y_offset|rotation|(normal|shown|attack|skill|hurt|kill|special)_anim))$/.test(key);
}
function validateExtra(data) {
    if (!data || Array.isArray(data) || typeof data !== "object") throw new Error("需要 extra_data 对象。");
    Object.keys(data).forEach(function(key) {
        if (!isEditableExtra(key))
            throw new Error("不支持的字段：" + key + "。请只粘贴位置、缩放、旋转和动画参数。");
        var value = data[key];
        if (/anim$/.test(key)) {
            if (typeof value !== "string") throw new Error(key + " 必须是动画名称字符串。");
        } else {
            if (typeof value !== "number" || !isFinite(value)) throw new Error(key + " 必须是有限数字。");
            if (/scale$/.test(key) && (value <= 0 || value > 100)) throw new Error(key + " 需要大于 0 且不超过 100。");
            if (/offset$/.test(key) && Math.abs(value) > 100) throw new Error(key + " 超出可调整范围（-100 到 100）。");
            if (/(^|_)rotation$/.test(key) && Math.abs(value) > 360) {
                var label = key === "bg_rotation" ? "背景旋转" : key === "body_rotation" ? "人物旋转"
                    : key === "front_rotation" ? "前景旋转" : "旋转角度";
                throw new Error(label + "需要在 -360° 到 360° 之间。");
            }
        }
    });
    return data;
}
// Parse a flat Lua literal table. Never execute pasted Lua/JavaScript code.
function parseExtra(text) {
    text = String(text).trim();
    try {
        var json = JSON.parse(text);
        return validateExtra(json.extra_data || json);
    } catch (error) {
        if (text.charAt(0) === "{" && /"\s*:/.test(text)) throw error;
    }
    text = text.replace(/^extra_data\s*=\s*/, "").replace(/,\s*$/, "");
    if (text.charAt(0) !== "{" || text.charAt(text.length - 1) !== "}") throw new Error("请粘贴完整的 extra_data = { ... }。");
    text = text.slice(1, -1);
    var data = {}, position = 0;
    var token = /\s*(?:--[^\n]*(?:\n|$)\s*)*([a-z_]+)\s*=\s*("(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)\s*(?:[,;]|$)/g;
    while (position < text.length && text.slice(position).trim()) {
        token.lastIndex = position;
        var match = token.exec(text);
        if (!match || match.index !== position) throw new Error("只接受数字和引号字符串，不执行表达式或函数。");
        if (Object.prototype.hasOwnProperty.call(data, match[1])) throw new Error("重复字段：" + match[1]);
        var raw = match[2];
        if (raw.charAt(0) === "'") {
            var inner = raw.slice(1, -1).replace(/\\'/g, "'").replace(/"/g, '\\"');
            raw = '"' + inner + '"';
        }
        data[match[1]] = raw.charAt(0) === '"' ? JSON.parse(raw) : Number(raw);
        position = token.lastIndex;
    }
    return validateExtra(data);
}
function applyExtra(layers, data) {
    validateExtra(data);
    return layers.map(function(old) {
        if (old.role === "preview") return old;
        var layer = JSON.parse(JSON.stringify(old));
        [["scale", "scale", 1], ["x", "x_offset", 0.5], ["y", "y_offset", 0.5],
         ["normal", "normal_anim", "DaiJi"], ["shown", "shown_anim", ""], ["attack", "attack_anim", ""],
         ["hurt", "hurt_anim", ""], ["kill", "kill_anim", ""]].forEach(function(field) {
            var specific = data[layer.role + "_" + field[1]];
            layer[field[0]] = specific !== undefined ? specific : (data[field[1]] !== undefined ? data[field[1]] : field[2]);
        });
        var skill = data[layer.role + "_skill_anim"];
        if (skill === undefined) skill = data[layer.role + "_special_anim"];
        if (skill === undefined) skill = data.skill_anim;
        if (skill === undefined) skill = data.special_anim;
        layer.skill = skill === undefined ? "" : skill;
        layer.rotation = data[layer.role + "_rotation"] ?? data.rotation ?? 0;
        return layer;
    });
}
function project(layers, renderScale, frameWidth, frameHeight, frameRadius, backgroundFollowsBody, layerOrder, skinResources) {
    var data = { format: "freekill-skin-debugger", version: 1,
        frame: { width: frameWidth, height: frameHeight, radius: frameRadius || 0 }, renderScale: renderScale,
        backgroundFollowsBody: backgroundFollowsBody === true, layers: layers.slice(0, 3) };
    if (layers.length > 3) data.previewLayers = layers.slice(3);
    if (layerOrder && layerOrder.some(function(index, row) { return index !== layers.length - 1 - row; }))
        data.layerOrder = layerOrder;
    if (skinResources && (skinResources.staticBackground || Object.keys(skinResources.extra).length))
        data.skinResources = skinResources;
    return JSON.stringify(data, null, 2);
}
function parseProject(text) {
    var data = JSON.parse(text);
    if (data.format !== "freekill-skin-debugger" || data.version !== 1 || !Array.isArray(data.layers) || data.layers.length !== 3)
        throw new Error("不是支持的调试工程 JSON。");
    if (data.backgroundFollowsBody === undefined) data.backgroundFollowsBody = false;
    if (typeof data.backgroundFollowsBody !== "boolean") throw new Error("背景动画绑定设置无效。");
    validateExtra({ render_scale: data.renderScale });
    if (!data.frame || typeof data.frame.width !== "number" || typeof data.frame.height !== "number"
        || !isFinite(data.frame.width) || !isFinite(data.frame.height)
        || data.frame.width < 20 || data.frame.width > 2000 || data.frame.height < 20 || data.frame.height > 2000)
        throw new Error("立绘框尺寸需在 20 到 2000 之间。");
    if (data.frame.radius !== undefined && (typeof data.frame.radius !== "number" || !isFinite(data.frame.radius)
        || data.frame.radius < 0 || data.frame.radius > 100)) throw new Error("圆角参数无效。");
    if (data.previewLayers !== undefined && !Array.isArray(data.previewLayers)) throw new Error("工程预览图层无效。");
    if (data.skinResources !== undefined) {
        var resources = data.skinResources;
        if (!resources || typeof resources.staticBackground !== "string" || !resources.extra ||
            Array.isArray(resources.extra) || typeof resources.extra !== "object") throw new Error("工程皮肤素材配置无效。");
        if (resources.staticBackground) resources.staticBackground = fileUrl(resources.staticBackground);
    }
    data.layers = data.layers.concat(data.previewLayers || []);
    if (data.layerOrder !== undefined && (!Array.isArray(data.layerOrder) || data.layerOrder.length !== data.layers.length
        || new Set(data.layerOrder).size !== data.layerOrder.length || data.layerOrder.some(function(index) {
            return !Number.isInteger(index) || index < 0 || index >= data.layers.length;
        }))) throw new Error("工程图层排序无效。");
    data.layers.forEach(function(layer, index) {
        var role = ["bg", "body", "front"][index] || "preview";
        if (!layer || layer.role !== role) throw new Error("工程图层顺序应为背景、人物、前景，其后为预览图层。");
        ["skeleton", "atlas", "normal", "shown"].forEach(function(key) {
            if (typeof layer[key] !== "string") throw new Error("图层缺少 " + key);
        });
        ["attack", "skill", "hurt", "kill"].forEach(function(key) {
            if (layer[key] === undefined) layer[key] = ""; // Version 1 projects before action support.
            if (typeof layer[key] !== "string") throw new Error("图层的 " + key + " 需要动画名称字符串。");
        });
        if (layer.skeleton) layer.skeleton = fileUrl(layer.skeleton);
        if (layer.atlas) layer.atlas = fileUrl(layer.atlas);
        if (layer.rigName !== undefined && typeof layer.rigName !== "string") throw new Error("无效的骨骼名称。");
        if (layer.rotation === undefined) layer.rotation = 0;
        validateExtra({ scale: layer.scale, x_offset: layer.x, y_offset: layer.y, rotation: layer.rotation });
        layer.visible = layer.visible !== false;
    });
    return data;
}
