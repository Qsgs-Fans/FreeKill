.pragma library
.import "Geometry.js" as Geometry

var roles = ["bg", "body", "front"];

function skipIgnored(text) {
    return text.replace(/^(?:\s+|--\[\[[\s\S]*?\]\]|--[^\r\n]*)+/, "");
}

// Configuration import reads data only. The Lua registration wrapper, when
// present, is treated as text and its URL/actor variables are never evaluated.
function parse(text, currentLayers) {
    text = skipIgnored(String(text)).trim().replace(/^extension\s*:\s*addSkinPackage\s*\(?\s*(?=\{)/, "");
    text = text.replace(/\)\s*;?\s*$/, "").replace(/[,;]\s*$/, "");
    if (!text) return null;
    var data;
    try { data = JSON.parse(text); } catch (_) {
        var input = text.charAt(0) === "{" ? text : "{" + text + "}";
        var offset = 0;
        var token;
        function advance() {
            var remaining = skipIgnored(input.slice(offset));
            offset = input.length - remaining.length;
            var match = /^(?:"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?|[A-Za-z_][A-Za-z_0-9]*|\.\.|[{},;=\[\]])/.exec(remaining);
            if (!match && remaining) throw new Error("皮肤配置只接受 Lua 表或 JSON 数据。");
            token = match ? match[0] : "";
            offset += token.length;
        }
        function value(key) {
            var current = token;
            if (current === "{") return table();
            advance();
            if (current.charAt(0) === '"') return JSON.parse(current);
            if (current.charAt(0) === "'")
                return JSON.parse('"' + current.slice(1, -1).replace(/\\'/g, "'").replace(/"/g, '\\"') + '"');
            if (/^[-+.\d]/.test(current) && Number.isFinite(Number(current))) return Number(current);
            if (current === "true" || current === "false") return current === "true";
            if (current === "nil") return null;
            if (/^[A-Za-z_]/.test(current) && (key === "enabled_generals" || key === "url")) {
                if (key === "url" && token === "..") {
                    advance();
                    if (!/^["']/.test(token)) throw new Error("下载地址后缀需要是字符串。");
                    value("");
                }
                return null;
            }
            throw new Error("无法读取皮肤配置中的值：" + current);
        }
        function table() {
            advance();
            var indexed = [];
            var named = Object.create(null);
            while (token !== "}") {
                var keyMatch = /^[A-Za-z_][A-Za-z_0-9]*\s*=/.exec(input.slice(offset - token.length));
                if (keyMatch || token === "[") {
                    var key;
                    if (token === "[") {
                        advance();
                        key = value("");
                        if (typeof key !== "string" || token !== "]") throw new Error("配置表索引需要是字符串。");
                        advance();
                    } else {
                        key = token;
                        advance();
                    }
                    if (token !== "=") throw new Error("配置字段缺少等号。");
                    advance();
                    if (Object.prototype.hasOwnProperty.call(named, key)) throw new Error("重复字段：" + key);
                    named[key] = value(key);
                } else {
                    indexed.push(value(""));
                }
                if (token === "," || token === ";") advance();
                else if (token !== "}") throw new Error("皮肤配置字段之间需要逗号。");
            }
            advance();
            if (indexed.length && Object.keys(named).length) throw new Error("配置表不能混合列表和具名字段。");
            return indexed.length ? indexed : named;
        }
        advance();
        data = table();
        if (token) throw new Error("请粘贴单个皮肤条目。");
    }
    if (!data || Array.isArray(data) || typeof data !== "object") return null;
    if (data.content !== undefined) {
        if (!Array.isArray(data.content) || data.content.length !== 1)
            throw new Error("请粘贴需要调整的单个 content 条目。");
        data = data.content[0];
    }
    // The "copy extra_data" button omits the three primary rig names.
    if (currentLayers && data && data.extra_data && (data.extra_data.layer_order || data.extra_data.body_sources) &&
        data.files === undefined && !roles.some(function(role) { return role in data; })) {
        roles.forEach(function(role, i) {
            var l = currentLayers[i];
            if (l && l.skeleton) data[role] = l.rigName || Geometry.basename(l.skeleton);
        });
    }
    if (!data || typeof data !== "object" || (data.files === undefined && !roles.some(function(role) { return role in data; }))) return null;
    if (typeof data.body !== "string" || !data.body.trim()) throw new Error("皮肤条目需要指定 body 骨骼名称。");
    if (data.files !== undefined && (!Array.isArray(data.files) || data.files.some(function(name) { return typeof name !== "string"; })))
        throw new Error("files 应是文件名列表。");
    if (data.extra_data !== undefined && (!data.extra_data || Array.isArray(data.extra_data) || typeof data.extra_data !== "object"))
        throw new Error("extra_data 应是配置表。");
    return data;
}

function resolve(spec, folder, exists) {
    folder = Geometry.fileUrl(folder).replace(/\/?$/, "/");
    var files = spec.files || [];
    var extra = spec.extra_data || {};
    var parameters = {};
    var retained = Object.create(null);
    Object.keys(extra).forEach(function(key) {
        (Geometry.isEditableExtra(key) ? parameters : retained)[key] = extra[key];
    });
    function localFile(name) {
        if (typeof name !== "string" || !name || /[\\:\u0000]/.test(name) ||
            name.split("/").some(function(part) { return !part || part === "." || part === ".."; }))
            throw new Error("配置中有无效的素材名称。");
        return folder + name.split("/").map(encodeURIComponent).join("/");
    }
    function requireFile(name) {
        var url = localFile(name);
        if (!exists(url)) throw new Error("在素材目录中找不到 " + name);
        return url;
    }
    function layerFor(role, name) {
        var layer = Geometry.newLayer(role);
        if (name === null || name === undefined || name === "") return layer;
        if (typeof name !== "string") throw new Error(role + " 应是骨骼名称。");
        var stem = name.replace(/(?:\.skel\.json|\.(?:skel|json))$/i, "");
        var candidates = [stem + ".skel", stem + ".json", stem + ".skel.json"];
        var skeleton = candidates.find(function(file) { return files.indexOf(file) !== -1; })
            || candidates.find(function(file) { return exists(localFile(file)); }) || candidates[0];
        layer.skeleton = requireFile(skeleton);
        layer.atlas = requireFile(stem + ".atlas");
        layer.rigName = stem;
        return layer;
    }
    function defaults(role) {
        return Geometry.animationKeys.filter(function(key) {
            var suffixes = key === "skill" ? ["skill_anim", "special_anim"] : [key + "_anim"];
            return !suffixes.some(function(suffix) {
                return parameters[role + "_" + suffix] !== undefined || parameters[suffix] !== undefined;
            });
        });
    }
    var staticBackground = extra.static_bg ? requireFile(extra.static_bg) : "";
    var layers = Geometry.applyExtra(roles.map(function(role) {
        return layerFor(role, role === "bg" && staticBackground ? null : spec[role]);
    }), parameters);
    var animationDefaults = roles.map(defaults);
    var managed = Array.isArray(extra.layer_order) || !!extra.layer_settings || !!extra.body_sources;
    delete retained.body_sources;
    delete retained.body_overlays;
    if (managed) {
        delete retained.extra_bg;
        delete retained.extra_front;
        delete retained.layer_order;
        delete retained.layer_settings;
        layers[1].mingjiang = /^hero_/i.test(layers[1].rigName);
    }
    var drawingOrder = [0];
    function additional(key, role, index) {
        if (extra[key] === undefined) return;
        if (!Array.isArray(extra[key])) throw new Error(key + " 应是骨骼名称列表。");
        extra[key].forEach(function(name) {
            var source = layerFor(role, name);
            if (!source.skeleton) throw new Error(key + " 中有空的骨骼名称。");
            var preview = Object.assign({}, layers[index], {
                role: "preview", skeleton: source.skeleton, atlas: source.atlas, rigName: source.rigName
            });
            var custom = (extra.layer_settings || {})[name];
            if (managed) preview.extraSide = role;
            if (custom) {
                Geometry.validateExtra(custom);
                if (custom.scale !== undefined) preview.scale = custom.scale;
                if (custom.x_offset !== undefined) preview.x = custom.x_offset;
                if (custom.y_offset !== undefined) preview.y = custom.y_offset;
                var rotation = custom.rotation ?? custom[role + "_rotation"];
                if (rotation !== undefined) preview.rotation = rotation;
                Geometry.animationKeys.forEach(function(action) {
                    if (custom[action+"_anim"] !== undefined) preview[action] = custom[action+"_anim"];
                });
            }
            drawingOrder.push(layers.length);
            layers.push(preview);
            animationDefaults.push(defaults(role).filter(function(action) {
                return !custom || custom[action+"_anim"] === undefined;
            }));
        });
    }
    additional("extra_bg", "bg", 0);
    drawingOrder.push(1);
    var sources = extra.body_sources || {};
    if (typeof sources !== "object" || Array.isArray(sources)) throw new Error("body_sources 应是动作和骨骼名称的对应表。");
    Object.keys(sources).forEach(function(action) {
        var name = sources[action];
        if (Geometry.animationKeys.indexOf(action) < 1 || typeof name !== "string" || !name)
            throw new Error("无效的人物动作来源：" + action);
        if (name === layers[1].rigName) return;
        if (!layers[1].bodySources) {
            layers[1].bodySources = {};
            layers[1].bodyOverlays = {};
        }
        layers[1].bodySources[action] = name;
        if (extra.body_overlays && extra.body_overlays[action] === true) layers[1].bodyOverlays[action] = true;
        animationDefaults[1] = animationDefaults[1].filter(function(key) { return key !== action; });
        if (layers.some(function(l) { return l.extraSide === "body" && l.rigName === name; })) return;
        var layer = layerFor("preview", name);
        layer.extraSide = "body";
        var custom = (extra.layer_settings || {})[name];
        if (custom) {
            Geometry.validateExtra(custom);
            layer.independent = true;
            layer.x = custom.x_offset ?? layers[1].x;
            layer.y = custom.y_offset ?? layers[1].y;
            layer.scale = custom.scale ?? layers[1].scale;
            layer.rotation = custom.body_rotation ?? custom.rotation ?? layers[1].rotation;
        }
        drawingOrder.push(layers.length);
        layers.push(layer);
        animationDefaults.push(Geometry.animationKeys.slice());
    });
    drawingOrder.push(2);
    additional("extra_front", "front", 2);
    drawingOrder.reverse();
    if (Array.isArray(extra.layer_order)) {
        var order = extra.layer_order;
        function rank(i) {
            var pos = order.indexOf(layers[i].rigName);
            return pos < 0 ? order.length : pos;
        }
        drawingOrder.sort(function(a,b) { return rank(a) - rank(b); });
    }
    return { layers: layers, layerOrder: drawingOrder, animationDefaults: animationDefaults,
        renderScale: parameters.render_scale ?? 1, skinResources: {staticBackground: staticBackground, extra: retained} };
}

function luaFields(layers, extra) {
    var fields = roles.map(function(role, index) {
        var layer = layers[index];
        return role + " = " + (layer.skeleton ? Geometry.quote(layer.rigName || Geometry.basename(layer.skeleton)) : "nil") + ",";
    });
    return fields.concat(extra).join("\n");
}
