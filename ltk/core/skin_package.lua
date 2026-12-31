---@class SkeletonExtraDataSpec
---@field scale? number @ 缩放比例
---@field x_offset? number @ x方向百分比偏移量
---@field y_offset? number @ y方向百分比偏移量
---@field shown_anim? string @ 出场动画
---@field normal_anim? string @ 待机动画
---@field attack_anim? string @ 攻击动画，使用伤害牌时播放；空字符串禁用
---@field skill_anim? string @ 技能发动动画；空字符串禁用
---@field kill_anim? string
---@field hurt_anim? string @ 受到伤害时播放；空字符串禁用
---@field special_anim? string @ 旧版技能动画别名，skill_anim 优先
---@field bg_scale? number
---@field body_scale? number
---@field front_scale? number
---@field rotation? number @ 所有骨骼绕各自原点旋转的默认角度，单位为度，正值为顺时针
---@field bg_rotation? number @ 背景骨骼旋转角度，覆盖 rotation
---@field body_rotation? number @ 人物骨骼旋转角度，覆盖 rotation
---@field front_rotation? number @ 前景骨骼旋转角度，覆盖 rotation
---@field bg_x_offset? number
---@field bg_y_offset? number
---@field body_x_offset? number
---@field body_y_offset? number
---@field front_x_offset? number
---@field front_y_offset? number
---@field bg_shown_anim? string
---@field bg_normal_anim? string
---@field bg_attack_anim? string
---@field bg_special_anim? string
---@field bg_skill_anim? string
---@field bg_kill_anim? string
---@field bg_hurt_anim? string
---@field body_shown_anim? string
---@field body_sources? table<string, string> @ 出场或战斗动作对应的附加人物骨骼，待机沿用 body
---@field body_overlays? table<string, boolean> @ true 时与主人物叠加，默认替换
---@field body_normal_anim? string
---@field body_attack_anim? string
---@field body_special_anim? string
---@field body_skill_anim? string
---@field body_kill_anim? string
---@field body_hurt_anim? string
---@field front_shown_anim? string
---@field front_normal_anim? string
---@field front_attack_anim? string
---@field front_special_anim? string
---@field front_skill_anim? string
---@field front_kill_anim? string
---@field front_hurt_anim? string
---@field layer_order? string[] @ 从顶到底的骨骼名称
---@field layer_settings? table<string, SkeletonExtraDataSpec> @ 附加层独立位置、旋转和动作
---@field extra_bg? string[]
---@field extra_front? string[]
---@field render_scale? number @ 渲染比例，比较大的或组件很多的骨骼适当调低一点这个
---@field static_bg? string @ 如果使用静态图片作为背景，则在这里输入静态图片名（带后缀），注意：files里也得有这个文件

--加载后的skin保存方式，一个武将的一个skin通过SkinContent类保存
---@class SkinContent
---@field name string
---@field is_skel boolean
---@field path string
---@field revision? integer|string @ 远程皮肤资源版本，默认 1。同路径替换文件时递增以触发重新下载。

---@class SkelSkinContent
---@field name string
---@field is_skel boolean
---@field path string
---@field files string[]
---@field revision? integer|string @ 远程骨骼资源版本，默认 1。同路径替换文件时递增，修改动画参数无需递增。
---@field bg? string
---@field front? string
---@field body string
---@field extra_data? SkeletonExtraDataSpec

---@class SkinPackageContent
---@field enabled_generals string[]
---@field skins string[]
---@field revision? integer|string
---@field version? integer|string @ revision 别名

---@class SkelSkinPackageContent
---@field enabled_generals string[]
---@field skin_name string
---@field files string[]
---@field revision? integer|string @ 远程骨骼资源版本，默认 1。同路径替换文件时递增，修改动画参数无需递增。
---@field version? integer|string @ revision 别名
---@field bg? string
---@field front? string
---@field body string
---@field extra_data? SkeletonExtraDataSpec

---@class SkinPackageSpec
---@field path? string
---@field url? string -- 网络链接
---@field revision? integer|string -- 包级资源版本（可被单条 content.revision/version 覆盖）
---@field version? integer|string -- revision 别名
---@field content SkinPackageContent[] | SkelSkinPackageContent[]

---@class SkinPackage : SkinPackageSpec, Object
SkinPackage = class("Base.SkinPackage")

function SkinPackage:initialize(spec)
  self.name = spec.name
  self.content = spec.content
end

return SkinPackage
