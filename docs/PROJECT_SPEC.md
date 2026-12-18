# 《烬钟旅人 / Emberbell Chronicles》— 项目总规范 (`PROJECT_SPEC.md`)

- **定位**：对标《八方旅人 II》美学与战术深度的原创 Steam 商业级 HD-2D 回合制 JRPG（Godot 4.8 + Blender 5.1 + LUDUS-HARNESS v6.2）
- **核心引擎与目标平台**：Godot 4.8 (`Forward Plus` 桌面 Steam Mac/Win/Linux + `gl_compatibility` Web 试玩)
- **世界观与主线**：雾钟镇（Mistbell Town）的千年镇山金钟「烬钟」碎裂，山灵失控化作「碎钟山神」。四位旅人沿雾林石桥与萤火古道追寻余烬回响，重铸钟心。
- **原创四人小队**：
  1. **林烬 (Lin Jin)** — 守钟剑士（武器：剑 / 弱点属性：火 `Fire`；定位：高速破盾与连斩）
  2. **苏璃 (Su Li)** — 提灯术师（武器：杖 / 属性：冰 `Frost`、雷 `Lightning`；定位：群攻与属性爆发）
  3. **玄铁 (Xuan Tie)** — 断桥枪卫（武器：枪 / 属性：风 `Wind`；定位：嘲讽护卫与多段破防）
  4. **阿音 (A-Yin)** — 聆钟巫女（武器：铃 / 属性：光 `Light`；定位：回复、复活与 BP 增益）
- **HD-2D 硬规范（LUDUS-HARNESS v6.2）**：
  - 全部 3D 建筑/地形/石桥使用 Blender 导出最近邻像素贴图 `.glb`，材质 `roughness >= 0.95`、`specular <= 0.05`；
  - 树冠采用 3D 树干 + 128 片微弧碗状 `alpha_scissor` 像素叶卡（严禁球体泥团树）；
  - 固定相机俯角 `-29°`、望远镜 `FOV = 24.5°`、移轴前后景深（Bokeh DoF）；进屋或经过屋后 `0.45s` 平滑溶解屋顶，实墙后显示暖金角色轮廓描边；
  - 战斗采用 **Break & Boost** 系统（双轨行动条、`?` 弱点翻牌、3 阶 BP 蓄豆、护盾归零触发顿帧 + 36 片 3D 碎晶炸裂 + 2x 破防增伤、近/远景电影焦段切换与镜头环绕）。
