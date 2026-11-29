# 对话进展 · 深圳像素城市：第十轮（遮挡根治 + 3D 树木/车辆动效/球场铁丝网/表情精绘/鼠标跟人）与第九轮全部完成，待 `./Preview.command` 验收
更新时间：2026-11-29 · 分支：`feat/round8-complete`（HEAD `c33fb98`，第八～十轮全部改动未 commit，等待用户验收后提交）
运行环境：macOS · Godot 路径 `$HOME/Applications/Godot.app/Contents/MacOS/Godot` · 预览启动 `./Preview.command`

## 第十轮完成摘要（8 项核心视觉与交互升级全部落地，全量 9 项无头测试零报错 PASSED）
- **草坪树冠遮挡根治 + 公园树木 2× 高精建模**：
  - `tools/gen_city.py` 移除烘焙在底图 `city-base.png` 上被护岸/白栏杆横切遮挡的旧简陋树木（保持随机数步进一致，天空/高楼纹素与 32437 个窗户 100% 零改动，`import_audit` 天空泄露=0）。
  - 新增 `tools/gen_park_trees.py` 生成 `assets/park/park-trees.png`（`544×124`，2× 像素精度 4 款华南园林乔木：岭南板根古榕树+垂挂气根、深圳 11 月盛放美丽异木棉+树根落瓣、三层云片香樟树、热带大王椰双株簇）。
  - `scripts/park.gd` 重排由远及近绘制顺序：湖水生态（`371..397`）→ 石砌护岸与白色栏杆（`390..406`）→ **12 株立体乔木（`y_root=423.5..430.0`）**（含树荫、树冠微风轻摆、雪天覆雪），树冠完整矗立于湖岸栏杆前方，彻底消除横切遮挡。
- **全场景遮挡重整 + 花坛零踩踏**：
  - 远侧步道（`y=446..480`）：书店外摆桌椅收拢至 `y=460..471.5`，行人 Y 排序行走于 `y=472.4..474.0`，`StreetDetails.draw_far_curb_planters()` 置于马路牙子（`y_bottom=480.1`）并在行人**之后**绘制，行人自然从花坛后方走过。
  - 近侧人行道（`y=535..556`）：`StreetDetails.draw_near_curb_planters()` 紧贴近侧马路牙子（石槽 `y=538.8..543.7`）并在行人**之前**绘制，近侧行人 Y 排序行走于 `y=551.8..554.0`，与花坛留出 8px 净空，彻底杜绝踩花坛。
- **地铁口扶手电梯遮挡 Bug 根治 + 敞开门洞真实进出**：
  - `scripts/city.gd:_draw()` 严格按 8 层景深重排：地下站厅与 `_draw_compact_escalators()` 移至 `_draw_ground_slab()`（`y=553.8..564.0` 地面混凝土楼板 + 井道顶梁暗影）和 `_draw_foreground()`（地铁口地面亭体 `y=470..554.6`）**之前**绘制，扶梯地上及上端平台 100% 隐入地铁口建筑内部，仅在地下 `y>564` 可见。
  - `scripts/crowd.gd` 修复 `to_metro` 目标点为左侧敞开门洞 `Routes.access_x(true, shift)`，新增 `"enter_metro"` / `"exit_metro"` 门洞走廊阶段与 `_draw_metro_portal_walkers()`，进出站行人一律从 `3 华新` 左侧门洞内进出，彻底消除穿墙。
- **篮球场真实菱形铁丝网围栏**：
  - `scripts/park.gd` 新增 `_fence_mesh()`、`_draw_court_fence_back()` 与 `_draw_court_fence_front()`，为草坪篮球场加装双倍密度 45° 镀锌菱形铁丝网、上下横梁、立柱及前侧右侧敞开球员出入口门框，后网在球员之后、前网在球员之前，遮挡真实。
- **车辆立体感、3D 旋转车轮与烟尘/破风特效**：
  - `scripts/art.gd` 新增 `Art.wheel_frame()` / `Art.draw_wheel_3d()` 预烘焙 12 帧平滑旋转立体车轮（轿车双五辐轮毂+刹车盘+橙红卡钳、公交凹面钢圈+8 通风孔、地铁转向架轮），按真实行驶距离旋转。
  - 新增 `scripts/vehicle_fx.gd`：底盘双层接地暗影、车身微颠簸、车窗流动斜向天空反光、LED 日行灯与减速自动亮红刹车灯、轮胎扬尘/尾气烟尘粒子（雨天自动切换为湿滑路面轮胎溅水雾）及车头/车顶破风流线与尾流疾风线。
- **鼠标悬停人物自动跟随运动**：
  - `scripts/city.gd:_update_hover()` 支持悬停在居民、路人、烧烤老板/食客身上时按亚像素精度调用 `warp_mouse` 同步跟随人物移动方向，脚下光环附带行进方向微箭头；用户主动大幅移动鼠标时立即平滑脱离跟随。
- **人物头顶表情气泡精绘**：
  - 新增 `tools/gen_moods.py` 生成 `assets/people-real/mood-bubbles.png`（`384×104`，8 种心情 × 2 帧动画，3× 像素精度圆角描边立体对话气泡，含腮红眼神光表情与闪烁星芒、爱心眨眼、音符、热饮蒸汽、`zZ`、地铁标、立体雨滴动效），替换原粗糙色块。

## 第九轮完成摘要（批次 A → B → C → D → E 全部落地，9 项无头测试全 PASSED）
- **批次 A（屏闪根治 + 上下车完整动画）**：
  - `scripts/city.gd:clock_seconds()` 改为基于 `Time.get_unix_time_from_system()` + 时区偏移的连续亚秒单调时钟，并在 `_process()` 开头同步 `Transit.clock`，彻底消除此前墙钟整秒与 `animation_time` 小数错位导致的每秒 ±1s 锯齿跳变。
  - `_draw_vehicle()` 改为整数屏幕像素坐标系裁剪，消除进出画幅边缘亚像素抖动；`Art.baked()` 改用 `INTERPOLATE_TRILINEAR` 消除 Lanczos 振铃；车轮、车厢 LED 牌、公交站牌号全部屏幕整像素对齐；柔化 `station.gd` 屏蔽门反光与竖框对比度消除摩尔纹。
  - 补齐 `"alighting"` / `"car_exit"` 步行帧推进与位移，实现地铁 12 扇车门分配、远侧公交门前分层绘制、屏蔽门内外夹层绘制，以及 `crowd.gd` 站台候车/上下地铁与街面上下公交完整闭环。
- **批次 B（深圳地铁铝合金外观 + 换线同步变色 + 全网 17 线 404 站点）**：
  - 新增 `tools/gen_metro.py` 生成 `sz-metro-base.png` 与 `sz-metro-livery-mask.png`（1320×112，2× 场景像素）及 `assets/data/shenzhen_metro.json`（涵盖 1/2/3/4/5/6/6支/7/8/9/10/11/12/13/14/16/20 号线全部站点）。
  - `Art.metro_livery()` 按所选线路标准色实时着色车体腰带、檐线与车头色带并缓存；面板升级为「地铁线路 + 站点」二级联动菜单并支持配置持久化。
- **批次 C（对岸建筑悬停百科 + 职业/公司 + 早高峰正装挤地铁与平峰休闲分化）**：
  - `tools/gen_city.py` 在保持背景纹素零改动（`import_audit` 天空泄露=0）前提下导出 `assets/layers/city-buildings.json`；新增 `scripts/buildings.gd` 提供 8 座深圳地标及写字楼/住宅百科，结合 `_sky_mask` 过滤天空像素且排在前景实体之后。
  - `profiles.gd` 与 `crowd.gd` 补齐独立 `职业` 与 `公司/学校` 行；`tools/gen_crowd.py` 扩展至 6 张表 24 套形象（`formal` 8 / `casual` 8 / `student` 4 / `night` 4），实现早高峰高密度挤地铁且正装 >80%、平峰休闲装 ~76%。
- **批次 D（西式街口书店优化）**：
  - 重构 `scripts/cafe.gd`：古典阶梯挑檐齿饰线脚、红砖隅石壁柱、双色条纹布艺遮阳棚、法式多格落地窗、铁艺挂牌与动态推拉玻璃门；拆分 `draw_interior` / `draw_exterior` 实现吧台后店长罗安然冲咖啡、顾客推门进店挑书/靠窗就座及户外露台入座闭环。
- **批次 E（立体草坪生态 + 21:00–02:00 夜间烧烤小三轮）**：
  - 新增 `tools/gen_park_people.py` 生成 2× 描边立体篮球、飞盘与野餐精灵表，升级 `scripts/park.gd` 三组野餐营地（含吉他弹唱、草帽看书、柯基小狗、野花、导视牌、肥皂泡）。
  - 新增 `tools/gen_bbq.py` 与 `scripts/bbq.gd`：严格限定 `21:00–02:00`，完整实现老板骑三轮车入场、插杆挂 13 颗暖黄灯链、搬折叠桌与塑料凳、撑大伞、扇风生炭、翻烤肉串冒火星、端盘上菜，以及食客 100% 从可视屏幕外侧步行入场点单、入座撸串、扫码结账离场与凌晨 02:00 收摊驶离；时间演示新增「夜晚 21:00（烧烤出摊）」与「宵夜 22:30（烧烤营业）」。
- **测试覆盖**：新增 `tests/round9.gd`，连同原有 8 项测试共 **9 项无头测试全部 PASSED**。

## 第八轮已完成（全部未 commit；旧状态在 git 引用 `refs/backup/round5-start`；第八轮前的三张图层素材备份在 `.tools/genbak/`）
- 第 6/7 轮全部内容（见 git 未提交改动）：中央护栏烘焙纹理、地标优化、窗灯按房间开关、天气动态背景、地铁停运关灯、线路预设、书店咖啡馆、星月闪电、删对面 B 口。
- P0 高楼周围白点根治（判别结论：渲染为主、素材为辅）：
  - 主因①（夜）：`city-windows.png` 导入开着 `fix_alpha_border`，把地标灯光秀像素的 RGB 渗进 `alpha=0` 的天空纹素（2913 个天空纹素带窗户类）→ emissive 在地标周围点亮天空。修：`city-windows` / `city-base` 的 `.import` 设 `fix_alpha_border=false`，`city-base` `mipmaps=false`；导入后三张图与 PNG 逐纹素一致（`.tools/import_audit.gd`）。
  - 主因②（昼）：`backdrop.gdshader` 云的边缘/明暗用逐像素 bayer 抖动 + 逐行 h 阈值 → 塔边孤立白像素。修：云明暗改 2×2 块内整块分档、去抖动、h 按块取；塔轮廓 2px 环带内的云块须经天空连通到“完整可见”的云块，被塔遮一半的块最亮只到中间调（`cloud_at`，`backdrop.gdshader:161` 起）。
  - 次因：飞机尾迹碰到塔即整团不画（`city.gd:1411` `_trail_in_sky`）；素材 10 个孤立亮纹素由 `tools/gen_city.py:485` `despeckle()` 生成期去除（航空灯除外）；白天玻璃提亮 `0.22→0.12`。
  - R1：`sample_base` 缩小时改整纹素 box 平均，删除 `base_smooth` uniform 与 `city.gd` 绑定。实验 A/B 结论：2880×1800 下 sky/fill/fit 的 `scene_scale` 均 ≥0.95，本就走 `texelFetch`；像素网格 `pixel2=off`。
  - 验收：`.tools/whitedot.py`（10 组天气×昼夜，环带孤立亮点占比）sky/fill/fit@2880×1800 全 `0.0000%`，10 个时间点扫描全过。人物/水面/远塔贴图 mipmap 未动。
- P1：删除 `park.gd` `draw_city_road` 及调用；`gen_city` 背景本无此路。原路区沥青色像素 3295→0，白字 1→0。
- P6.1：星星只在天空 mask 且离塔 ≥3px；改整数哈希 `hash_u`（旧 hash 的“零星星星”其实排成 y=63 每 50px 一条虚线）；三种模式可见 9–12 颗。
- 湖岸对齐与全景模式（当前工作区未提交改动）：`SHORE=398.0` 压紧水草接缝，补充湖中游鱼、喂鱼水花与双态游鸭、篮球半场与双向飞盘、新增 `panorama` 推荐显示模式。
- `run_tests.sh` 8 项全 PASSED。perf6 实测 dt p50=16.67ms（59.4fps，vsync 锁 60）。

## 关键决策与硬约束（勿违背）
- 公园保持原布局在对侧草坪（第八轮用户澄清“之前是我理解错了”），P2“搬到近侧”取消；对侧草坪保留全部设施并按第九轮升级。
- 雷声不做；湖里保持克制的可见游鱼。
- 目标屏 2880×1800 16:10（支持 `panorama` / `fill` / `fit` / `stretch` / `sky`）；配置路径 `~/Library/Application Support/PixelCity/preview-display.cfg`（macOS）或 `%APPDATA%\PixelCity\preview-display.cfg`（Windows）。
- 壁纸版 `wallpaper/` 与 `scripts/desktop-host.ps1` 冻结；素材只经 `tools/` 脚本生成；agent 无图像输入时须借助像素统计/单测验证；用户运行 `./Preview.command`（或 `Preview.cmd`）验收后才 commit。
- 已有硬约束 `.learnings/LEARNINGS.md`：地铁入口侧视、扶梯上端被侧墙遮、地下一层站台、两个公交站（近侧朝道路背面）、中央隔离栏无斑马线。
- **第九轮规则覆盖**：原“避开紫色系 5/11 号线不放进预设”规则已由用户第九轮需求覆盖——第九轮明确要求**加入全部深圳地铁线路及站点，且列车外观涂装色随所选线路实时一致**（5 号线紫、11 号线暗紫等均正常收录）。

---

## 第九轮待办与详细技术实施方案（Carbon 执行蓝图）

### 批次 A：模块 1 — 列车与公交进站屏闪根治 + 人物上下车完整动画

#### 1A. 进出站屏闪根因与修复（5 处全部落地）
1. **致命根因（时间锯齿跳变）**：
   - 位置：`scripts/city.gd:1070-1072` `clock_seconds()` 与 `scripts/city.gd:633-640` `_process()`。
   - 原因：`clock_seconds()` 将系统整秒 `Time.get_datetime_dict_from_system().second` 与 `fposmod(animation_time, 1.0)` 相加；由于启动时刻不是整毫秒对齐，二者相位错位导致实时模式下每秒出现一次 `+1s` 向前跳变与一次 `-1s` 向后倒退。`Transit.clock` 恰恰只驱动地铁与两辆公交（`traffic.vehicles` 用 `delta` 积分不受影响），造成车辆进出站剧烈闪跳。
   - 修复：
	 - 实时模式（`clock_override < 0.0`）改为连续亚秒时间：`fposmod(Time.get_unix_time_from_system() + float(Time.get_time_zone_from_system().bias) * 60.0, 86400.0)`。
	 - 演示模式（`clock_override >= 0.0`）直接返回 `fposmod(clock_override * 3600.0 + animation_time, 86400.0)`。
	 - 在 `_process(delta)` 开头（调用 `residents.step` 之前）先更新 `Transit.clock = clock_seconds()`，消除 1 帧时序差。
2. **边缘裁剪亚像素偏移**：
   - 位置：`scripts/city.gd:1583-1601` `_draw_vehicle()` 与 `1644-1661` `_snap_axis()`。
   - 原因：`clipped` 以场景 `0.0` 为界而非屏幕整像素，车辆进出画幅边缘时 `region` 产生非整数像素偏移；同时区分 X/Y 轴缩放 `_px_scale_vec: Vector2`。
   - 修复：将 `clipped` 与 `region` 全部对齐到屏幕整像素网格后再换算回场景坐标绘制。
3. **Lanczos 振铃**：
   - 位置：`scripts/art.gd:113` `Art.baked()`。
   - 原因：`Image.INTERPOLATE_LANCZOS` 在高对比车窗/腰带边缘产生振铃伪影，列车缓慢制动进站时边缘闪烁。
   - 修复：改为 `Image.INTERPOLATE_TRILINEAR`（配合新深圳地铁 2× 像素程序图更干净）。
4. **叠加元素未整像素对齐**：
   - 位置：`scripts/city.gd:1672-1710` `_draw_bus()`、`_draw_train_wheels()`、`_draw_train_signs()`。
   - 原因：公交车牌 `"3"`、车轮 `Art.draw_rings`、地铁 6 个车厢 LED 牌（`font_size=4`）与 24 个车轮每帧按浮点坐标绘制。
   - 修复：静态涂装与轮毂尽量烘焙进车辆贴图；其余动态叠加（LED 牌、车门、夜间灯光）全部经 `_snap_rect` 整像素对齐。
5. **屏蔽门玻璃摩尔纹**：
   - 位置：`scripts/station.gd:55-95` `draw_glass()`。
   - 修复：适度柔化屏蔽门反光与 1px 竖框对比度，消除列车穿过竖框时的栅栏频闪。

#### 1B. 人物上下车完整动画与站台路人闭环（含原 P5）
1. **恢复步行动画与真实位移**：
   - `scripts/city.gd:950`：`walking` 判定补入 `"alighting"`、`"car_exit"`。
   - `scripts/residents.gd:122-143`：修复 `alighting` / `boarding` 期间 `p.x` 静止导致 `p.moving == false` 的僵直问题；改为真实步进并推进 `walk_distance`。
2. **「先下后上」分阶段动画**：
   - 下车（`alighting`）：在车门敞开前段从车门内显现（`scale: 0.88 -> 1.0`，从车门框走出），播放步行周期，迈下车厢台阶（`_crossing_y` 平滑落差）并向一侧走离门洞。
   - 上车（`boarding`）：候车者在门侧稍候，转向步入车门（播放步行周期 + 台阶抬升 + 纵深微缩 `1.0 -> 0.88` + 门洞边缘渐隐进入车厢）。
3. **修复遮挡层级与多车门分配**：
   - **远侧公交（`far_bus`）**：目前 `_draw_promenade_people()` 在 `_draw_traffic()` 之前画，远侧公交完全遮住上下车乘客。改在 `_draw_traffic()` 中远侧公交车身与门洞绘制后、合适层级绘制远侧公交上下车乘客。
   - **地铁（`metro`）**：将上下车居民与路人夹在「列车车厢门洞」与「屏蔽门玻璃框」之间绘制；取消硬编码单一 `METRO_DOOR_X = 1057.56`，改为就近分配到 `Transit.platform_door_centers()` 的 12 扇车门。
4. **重构 `scripts/crowd.gd` 站台路人闭环**：
   - 取消 `stage == "platform"` 走到半路凭空消失或刷出。
   - 下扶梯路人分配至随机车门前候车（`stage = "wait_metro"`），列车停站开门时排队上车（`stage = "board_metro"`）；列车开门时从多扇车门陆续走出下车路人（`stage = "alight_metro"`）再乘上行扶梯出站。
   - 为部分街面/步道随机路人增加近/远侧公交上下车流程（`wait_bus` / `board_bus` / `alight_bus`）。

---

### 批次 B：模块 2 — 真实深圳地铁外观 + 换线同步变色 + 全深圳地铁线路与站点

1. **程序化深圳地铁 6 节编组列车（新增 `tools/gen_metro.py`）**：
   - 尺寸：`1320 × 112` px（2× 场景像素，对应场景 `660 × 56`）。
   - 外观细节：拉丝银白铝合金车体（微棱线与深灰底裙/转向架/轮对）、流线型车头与车尾（斜倾黑色前挡风、前暖白 LED 头灯 + 后红尾灯、司机室侧门、车头流线色带）、黑色通长带状车窗（含淡暖车厢内景）、精确对齐 `Transit.TRAIN_DOOR_FRACTIONS` 12 扇双开塞拉门（银框 + 门窗 + 门灯）、黑色风挡贯通道、车顶空调机组与受电弓。
   - 输出：`assets/vehicles/sz-metro-base.png` + `assets/vehicles/sz-metro-livery-mask.png`（腰带、车顶饰条、车头色带与车身线路标掩码）。
2. **动态同步换色（`scripts/art.gd` + `scripts/city.gd`）**：
   - `Art.metro_livery(base, mask, colour, key)`：保留车体铝合金明暗质感，按 `MetroLine.colour()` 对掩码区域实时着色并按线路号缓存，经 `Art.baked` 烘焙绘制。
   - 换线后列车车身色带、车厢琥珀/彩标 LED、屏蔽门圆标、站台大屏、入口灯箱全部同步变色。
3. **全深圳地铁线路与站点数据（新增 `assets/data/shenzhen_metro.json` + 升级 `scripts/metro_line.gd`）**：
   - 收录全部运营线路：**1、2、3、4、5、6、6支、7、8、9、10、11、12、13、14、16、20 号线**，含官方标准色、全部约 380+ 站中英文站名、起终点方向。
   - `MetroLine` 保留 `get_choice()` / `set_choice("3号线·华新")` 兼容接口，同时提供 `lines()`、`stations_for(line_no)`、`set_line_station(line_no, station_idx)`，自动计算 `toward`、`next_stop` 与 `places`。
4. **面板双下拉 UI（`scripts/city.gd` `_build_panel()`）**：
   - 将单一地铁下拉框拆为联动两级：「线路」（17 条）+「站点」（动态填充该线全部站点），设置持久化至 `preview-display.cfg`。

---

### 批次 C：模块 6 — 对面建筑悬停百科 + 行人职业/公司 + 早高峰挤地铁与正装/休闲装分化

1. **建筑坐标导出（`tools/gen_city.py` → `assets/layers/city-buildings.json`）**：
   - 绘制 8 座地标（腾讯滨海大厦、华润「春笋」、赛格广场、平安金融中心、深圳市民中心、深圳证券交易所、京基 100、地王大厦）及前/远排代表性写字楼与住宅时，记录精确 `rect`、`layer`、`kind`，按由远及近绘制顺序导出 JSON。
2. **建筑百科与悬停卡（新增 `scripts/buildings.gd` + 接入 `scripts/city.gd`）**：
   - 为 8 座地标及前中景写字楼/住宅区配齐深圳企业百科：建筑名称、片区类型、代表入驻企业（如腾讯科技、中国平安、华润集团、招商银行、大疆创新、顺丰、深交所、华强北电子等）、建筑高度/特色、随当前时刻计算的动态状态（如写字楼亮灯率、夜间灯光秀状态）。
   - 在 `city.gd:_draw()` **最先**注册建筑 `_hit_boxes`（确保前景行人/车辆/飞机/书店/烧烤摊永远优先命中），并借助 `_sky_mask` 跳过天空透明像素（仅命中建筑实体像素）；悬停建筑时绘制克制暖色轮廓微光，复用 `_fill_card_info()` 弹出与人物格式完全一致的百科信息卡。
3. **行人职业与公司（`scripts/profiles.gd` & `scripts/crowd.gd`）**：
   - `profiles.gd` 中 18 位居民补齐独立 `company` 字段，信息卡列出 `职业`、`公司`（与对岸企业呼应）。
   - `crowd.gd` `_identity()` 为每位路人生成匹配的 `职业` + `公司`（或学校），`crowd.describe()` 统一展示。
4. **早高峰挤地铁 + 正装/休闲装时段分化（`tools/gen_crowd.py` + `scripts/crowd.gd` + `scripts/city.gd`）**：
   - `tools/gen_crowd.py` 从 4 张表（16 套）扩至 **6 张表（24 套）**：
	 - `formal` 8 套（深蓝/炭黑/深灰西装领带、女款职业西装与铅笔裙、公文包/电脑包）
	 - `casual` 8 套（T恤牛仔、卫衣、连衣裙、针织开衫、POLO、运动装、风衣、老人夹克）
	 - `student` 4 套（深圳校服）
	 - `night` 4 套（美团/饿了么骑手、夜班工人/保安）
   - `city.gd` 同步加载全部 6 张 walk/stand 表。
   - `crowd.gd` 密度与着装曲线：
	 - **早高峰（`07:15–09:30`）**：密度提升至 **50–60 人/分**，近侧 **85%+** 涌入/涌出地铁站形成明显挤地铁潮；着装占比 **`formal` 78%–85%**（上学重叠期 `formal` 65% + `student` 25%），`casual` 仅 5%–8%。
	 - **非高峰白天（`09:45–17:15`）**：`formal` 骤降至 **12%–18%**，**`casual` 升至 72%–78%**。
	 - **晚高峰（`17:30–19:45`）**：`formal` ~60%、`casual` ~28%。
	 - **夜间（`20:00–23:30`）**：`casual` ~72%、`night` ~20%、`formal` < 8%。

---

### 批次 D：模块 5 — 街口书店优化（落实原 P4）
修改 `scripts/cafe.gd` + `scripts/crowd.gd` + `scripts/city.gd`：
1. **西式建筑外观**：保持 `X0=772, X1=934, FLOOR=463`；屋顶改为阶梯式古典线脚挑檐与齿饰、两侧奶油石/红砖壁柱、法式多格落地窗、双色条纹布艺遮阳棚（波浪裙边）及外挑铁艺侧招。
2. **推门进店与玻璃分层**：`DOOR_X=888..904` 增加平滑开关门动画（`door_open: 0..1`）；拆分 `Cafe.draw_interior()` 与 `Cafe.draw_exterior()`，使进店顾客与店内人员绘制在「书架/吧台」之后、「落地玻璃反光与窗格」之前，真实可见推门进出与店内活动。
3. **店内与露台顾客闭环**：`crowd.gd` 中 `to_cafe` 路人抵达门口推门入店（站立翻书或在窗边吧台座喝咖啡）或去门口露台圆桌就座（晴天/多云，雨天不坐户外），停留 40–120s 后推门离开变为 `from_cafe`；营业时段（08:00–22:00）店长罗安然在店内吧台后做咖啡（咖啡机蒸汽动画），08:00/22:00 出门翻灯牌，避免街面与店内重影。

---

### 批次 E：模块 3 + 模块 4 — 草坪生态立体升级 & 夜间限定烧烤小三轮车

#### 3. 丰富草坪生态 + 篮球/飞盘人物立体度与画质升级
1. **高精草坪人物图集（新增 `tools/gen_park_people.py`）**：
   - 复用 `tools/gen_real_people.py` 人体比例、关节、衣物明暗与 1px 深色像素描边管线（2 px / scene px），将草坪人物从 13px 线框提升至 **18–22 场景像素**（匹配草坪景深，画质向行人看齐）：
	 - `assets/park/basketball-sheet.png`：红 #7 控卫（头带）、白 #11 射手、蓝 #23 防守多帧动作（运球、传球、跳投、滑步、封盖、跑位）。
	 - `assets/park/frisbee-sheet.png`：橙衣鸭舌帽男生、蓝衣马尾女生（蓄力反手甩盘、跟手、4 帧奔跑、跃起双手接盘）。
	 - `assets/park/picnic-sheet.png`：多组立体坐姿/半躺野餐人物（举杯、吃三明治、倒饮料、看书、聊天、弹吉他、伴随小狗）。
   - 引入按 Y 坐标微透视缩放（近湖岸 `0.62` → 近步道 `0.74`）、椭圆落地影、球/飞盘离地高度联动影子、球场玻璃篮板高光与篮网动效。
2. **草坪丰满度与昼夜错峰（`scripts/park.gd`）**：
   - 白天至 20:30 布设 3 处无重叠野餐/休闲区：野餐组 A（`x=1235, y=438`，红白格纹垫 + 篮子 + 水果 + 3 人）、野餐组 B（`x=1535, y=434`，填补右侧大空草坪，米绿垫 + 折叠矮桌 + 2–3 人 + 小狗）、休闲角 C（`x=465, y=436`，避开树干，湖畔野餐/吉他）；点缀野花簇、公园木牌/分类垃圾桶与晴天微漂泡泡/风筝。
   - 20:30 后白天野餐与飞盘退场，腾出 `x=1220..1440` 中右草坪区给 21:00 烧烤摊；篮球场夜间开灯至 22:30。

#### 4. 夜间限定烧烤小三轮车（21:00 – 02:00，零瞬移完整动画）
- **新增文件**：`scripts/bbq.gd` + `tools/gen_bbq.py`（输出 `assets/park/bbq-tricycle.png` 与 `assets/park/bbq-boss.png`，2× 像素画风）。
- **生效时间**：`21:00 – 02:00`（跨零点归一化 `t_night = fposmod(clock - 21.0 * 3600.0, 86400.0)`，`0..18000s` 在场，`18000..18060s` 收摊驶离）。
- **四阶段零瞬移流程（落位草坪 `x=1220..1440`，车停 `CART_X=1325.0`）**：
  1. `0..14s` **骑三轮车入场**：老板骑满载折叠桌椅/塑料凳/收拢大伞/灯杆/炭炉的三轮车（车轮转动 + 暖色前车灯），从右侧屏幕外沿远侧步道 `y=468` 驶入并停靠草坪边缘下车。
  2. `14..42s` **逐件搭摊（老板真实往返搬运，车斗堆叠同步减少）**：
	 - `14..20s`：草坪左右（`1235` / `1415`）插灯杆、挂起悬链线暖黄氛围小灯链（12 颗微晃灯泡）并点亮；
	 - `20..26s`：往返两次搬放 2 张折叠桌（`x=1265`, `1385`, `y=439`）；
	 - `26..33s`：往返摆放 4–6 张红/蓝塑料凳；
	 - `33..38s`：搬出遮阳/摊位伞插好并平滑撑开（`openness: 0 -> 1`）；
	 - `38..42s`：回炉扇风生炭，炭火红橙渐亮闪烁、像素油烟袅袅升起，「炭火烧烤」灯牌亮起。
  3. `42..17940s` **烤串、翻串、送串与食客用餐**：
	 - 老板：炉前烤串 + 定时翻面动作（烤串翻转反光 + 炭火火星）+ 撒料/扇风起烟；有食客在座时周期性端铁盘烤串与冰啤酒步行送到桌前放下，点头后返回烤炉。
	 - **食客严禁凭空出现**：4–6 位食客（复用 `CROWD_SHEETS` 精灵）一律从屏幕外左右边缘（`park_x0 - 40` / `park_x1 + 40`）沿远侧步道步行入镜 → 摊前停步点单（3–5s）→ 走上草坪就座吃串/举杯碰杯/聊天（60–180s）→ 起身回摊前掏手机扫码付款 → 沿远侧步道步行离开直至完全出画。若初始时间已在 `21:05–01:50`（如演示时钟「宵夜 22:30」），摊位直接就绪且可有 1–2 位已在座食客，后续新客仍严格从屏外走入。
  4. `17940..18000s` **02:00 收摊离场**：食客结账离场，老板熄炭、收伞、装车拆灯链，骑三轮车亮前灯驶出画面。
- **灯光、交互与演示入口**：接入 `city.gd` `_draw_night_lights()`（灯链暖晕、炭火闪烁、摊位灯、三轮车头灯）与 `_hit_boxes`（悬停烤车/老板/食客显示统一风格信息卡）；`city.gd` 时间演示下拉框新增 `[22.5, "时间演示：宵夜 22:30"]`。

---

## Carbon 验证与验收标准
1. **分批顺序**：批次 A（模块 1）→ 批次 B（模块 2）→ 批次 C（模块 6）→ 批次 D（模块 5）→ 批次 E（模块 3 + 4）。
2. **全量回归命令（macOS）**：
   ```bash
   GODOT="$HOME/Applications/Godot.app/Contents/MacOS/Godot"
   for t in smoke residents citizen_simulation station_logic weather_preview profiles schedule world; do
	 "$GODOT" --headless --path . --script "tests/$t.gd" --quit-after 600
   done
   ```
3. **第九轮新增单测覆盖**：
   - `clock_seconds()` 连续单调无回退（验证整秒不跳变）。
   - 全深圳 17 条地铁线路与全部站点切换、列车涂装着色缓存与 `toward`/`next_stop` 正确性。
   - 建筑百科命中顺序（不抢占前景人物/车辆/书店/烧烤摊）与 `_sky_mask` 天空像素过滤。
   - 早高峰（08:00）vs 午间（12:30）`crowd.gd` `formal`/`casual` 占比及近侧进出站密度断言。
   - 烧烤摊 `21:00–02:00` 生效时间窗口、`21:00:00–21:00:42` 搭摊时序与食客入场坐标必在屏幕外。
   - 街口书店开关门动画与店内/露台顾客状态机。
4. **性能与画质验收**：2880×1800 / `panorama` 模式下稳态 60 FPS，无白点回退；用户运行 `./Preview.command` 验收后才 commit。

## 统计脚本用法
- 截图：`"$HOME/Applications/Godot.app/Contents/MacOS/Godot" --path . -s .tools/whitedot_capture.gd -- <tag> [panorama|sky|fill|fit] [WxH] [noweather t=<秒> noair noclouds nomoon nostars noemissive noambient]`
- 统计：`python3 .tools/whitedot.py <tag>`（`WHITEDOT_PASSED` / `STARS_OK`）；对照：`python3 .tools/whitedot.py --diff base <tag>`；定位：`--dump <tag> <shot>`
- 导入核对：`"$HOME/Applications/Godot.app/Contents/MacOS/Godot" --headless --path . -s .tools/import_audit.gd`

## 恢复方式
新开对话第一条提示词：「读取 progress.md，先复述进度，再按第九轮计划从批次 A 开始逐步完成所有待办」。
