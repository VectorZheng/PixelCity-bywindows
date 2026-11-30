extends RefCounted

# 对岸深圳天际线建筑百科：地标摩天楼、甲级写字楼与深圳特色住宅区。
# 几何边界来自 tools/gen_city.py 导出的 assets/layers/city-buildings.json（按由远及近绘制顺序排列），
# 结合 city-masks.png 天空掩码过滤透明像素，确保鼠标精确停留在建筑实体上才弹出卡片。

const DATA_PATH := "res://assets/layers/city-buildings.json"
const Env = preload("res://scripts/environment.gd")

static var _loaded := false
static var _items: Array = []
static var _by_id: Dictionary = {}

const LANDMARKS := {
	"dji_sky_city": {
		"title": "大疆天空之城",
		"subtitle": "全球总部地标 · 南山留仙洞",
		"tenant": "大疆创新 DJI 全球总部、无人机与具身智能机器人研发实验室",
		"height": "东塔 213 米（44 层）/ 北塔 194 米（40 层）",
		"feature": "全钢悬挂结构悬挑出 6 组玻璃魔方盒子，百米高空悬索桥飞跨连接",
		"lightshow": true,
	},
	"one_shenzhen_bay": {
		"title": "深圳湾 1 号（T7 莱佛士塔）",
		"subtitle": "滨海顶尖综合体 · 后海超级总部基地",
		"tenant": "莱佛士酒店、深圳湾鹏瑞艺术中心与跨国金融家族办公室",
		"height": "350 米（72 层）",
		"feature": "水平横向银白铝板遮阳百叶搭配全玻璃转角，顶层悬挑云端天幕",
		"lightshow": true,
	},
	"ping_an": {
		"title": "平安金融中心",
		"subtitle": "地标摩天楼 · 福田中心区 CBD",
		"tenant": "中国平安保险（集团）总部、平安银行、平安科技及跨国投行",
		"height": "599.1 米（118 层 · 深圳第一高楼）",
		"feature": "八根斜交不锈钢巨柱向上收分，钻石切面塔冠直入云霄",
		"lightshow": true,
	},
	"spring_bamboo": {
		"title": "中国华润大厦（春笋）",
		"subtitle": "总部地标 · 后海金融总部基地",
		"tenant": "华润集团总部、华润置地、华润万家及四大会计师事务所",
		"height": "392.5 米（66 层）",
		"feature": "56 根纤细外筒斜交钢柱编织出圆润流线春笋造型",
		"lightshow": true,
	},
	"tencent": {
		"title": "腾讯滨海大厦",
		"subtitle": "科技企业总部 · 南山科技园粤海片区",
		"tenant": "腾讯科技（深圳）有限公司（微信、互娱、云与智慧产业等）",
		"height": "南塔 248 米（50 层）/ 北塔 194 米（39 层）",
		"feature": "南北双子塔由三道空中连廊（文化、健康、知识层）互联互通",
		"lightshow": false,
	},
	"seg_plaza": {
		"title": "赛格广场",
		"subtitle": "电子产业地标 · 华强北核心商业区",
		"tenant": "赛格电子市场、数百家芯片元器件分销商与硬件创客团队",
		"height": "355.8 米（72 层，含双天线桅杆）",
		"feature": "八角形钢管混凝土塔身，“中国电子第一街”标志性高楼",
		"lightshow": false,
	},
	"civic_centre": {
		"title": "深圳市民中心",
		"subtitle": "市政公共建筑 · 福田中轴线",
		"tenant": "深圳市人民政府、行政服务大厅、深圳博物馆",
		"height": "翼展长 435 米（礼仪圆塔与政务大厅群）",
		"feature": "“大鹏展翅”流线巨型屋盖搭配红黄中轴圆塔，象征特区腾飞",
		"lightshow": false,
	},
	"stock_exchange": {
		"title": "深圳证券交易所营运中心",
		"subtitle": "金融核心枢纽 · 福田深南大道",
		"tenant": "深圳证券交易所、创业板审核中心、证券登记结算机构",
		"height": "245.8 米（46 层）",
		"feature": "离地 36 米悬挑巨型“空中漂浮裙楼”与屋顶花园",
		"lightshow": false,
	},
	"kk100": {
		"title": "京基 100（京基滨河时代大厦）",
		"subtitle": "超高层综合体 · 罗湖蔡屋围金融区",
		"tenant": "京基集团、瑞吉酒店、普华永道及多家外资银行深圳分行",
		"height": "441.8 米（100 层）",
		"feature": "流线拱顶玻璃天幕，瀑布式一体化全玻璃幕墙",
		"lightshow": true,
	},
	"diwang": {
		"title": "地王大厦（信兴广场）",
		"subtitle": "特区经典地标 · 罗湖深南东路",
		"tenant": "信兴集团、跨国贸易商社、涉外律师事务所与签证中心",
		"height": "383.95 米（69 层 · 1:9 超细长比例）",
		"feature": "翡翠翠绿双银幕墙搭配东侧高耸圆柱副塔，顶部四层退台与红色航标双桅杆天线",
		"lightshow": true,
	},
	"guomao": {
		"title": "深圳国际贸易中心大厦（国贸大厦）",
		"subtitle": "特区传奇地标 · 罗湖人民南路",
		"tenant": "深圳物业集团、进出口商社、港深物流与外贸代表处",
		"height": "160 米（53 层 · 曾创下“三天一层楼”深圳速度）",
		"feature": "八角形主塔顶部挑出飞碟状 360 度全景旋转餐厅，南巡讲话历史发生地",
		"lightshow": false,
	},
	"bay_bridge": {
		"title": "深圳湾跨海大桥",
		"subtitle": "深港跨海陆路通道 · 深圳湾海域",
		"tenant": "深港西部通道、香港连接路与深圳湾口岸枢纽",
		"height": "主塔高 140 余米（独塔斜拉桥）",
		"feature": "白色倒 Y 形单侧斜拉索塔，宛如海面上迎风展开的巨大竖琴",
		"lightshow": false,
	},
}

const OFFICES := [
	{"title": "招商银行大厦", "area": "福田深南大道", "tenant": "招商银行总行金融科技部、私人银行与零售信贷中心", "feature": "深色横带铝合金与低反射玻璃幕墙"},
	{"title": "大疆创新研发分部大厦", "area": "科技园南区", "tenant": "大疆创新 DJI 飞控算法、云台影像与行业应用实验室", "feature": "通透无柱研发楼层与室内试飞中庭"},
	{"title": "顺丰智慧物流大厦", "area": "前海与后海交界", "tenant": "顺丰控股总部、顺丰科技航空网调度与算法团队", "feature": "现代单元式蓝灰节能玻璃幕墙"},
	{"title": "深业上城写字楼", "area": "福田莲花山畔", "tenant": "华为终端业务部、国际工业设计机构与品牌总部", "feature": "高区生态视线通廊直望城市公园"},
	{"title": "嘉里建设广场", "area": "福田 CBD 中心区", "tenant": "跨国管理咨询公司、外资商业银行及金杜律师事务所", "feature": "极简银灰金属窗框与双层呼吸幕墙"},
	{"title": "大中华国际交易广场", "area": "福田会展片区", "tenant": "跨境电商头部企业、国际货代供应链与金融服务机构", "feature": "宽体商务塔楼，全天候高频电梯群"},
	{"title": "卓越世纪中心", "area": "福田中心南区", "tenant": "公募基金、券商研究所、互联网广告与游戏发行公司", "feature": "挺拔折面竖向线条玻璃塔楼"},
	{"title": "华强广场商务楼", "area": "华强北商圈", "tenant": "智能穿戴方案商、半导体原厂办事处与跨境数码商行", "feature": "楼下紧邻电子市场，楼上研发贸易一体"},
	{"title": "中电迪富大厦", "area": "上步电子工业区", "tenant": "中国电子下属研发院所、嵌入式硬件测试中心", "feature": "深圳电子工业发源地代表性研发楼宇"},
	{"title": "汉国城市商业中心", "area": "福田深南中路", "tenant": "独立游戏研发工作室、数字创意媒体与会计师事务所", "feature": "高层观景视野开阔，夜间常有研发团队加班"},
	{"title": "金地中心大厦", "area": "福田岗厦片区", "tenant": "金地集团区域总部、建筑规划设计院与资产管理机构", "feature": "浅色石材竖向遮阳翼与蓝灰中空玻璃"},
	{"title": "博今国际广场", "area": "车公庙泰然工业区", "tenant": "新能源汽车智能座舱研发中心、IC 芯片设计公司", "feature": "高标准研发办公空间，毗邻地铁换乘枢纽"},
]

const HOMES := [
	{"title": "滨海花园高层住宅", "area": "福田南生活区", "tenant": "互联网工程师、银行职员与年轻双职工家庭", "feature": "带观景阳台与架空花园的深圳高层商品房社区"},
	{"title": "莲花村花园", "area": "红荔路沿线", "tenant": "中心区通勤白领、教师与老深圳常住居民", "feature": "绿树掩映的高层塔楼小区，傍晚万家灯火温暖明亮"},
	{"title": "红荔西雅苑", "area": "福田生活片区", "tenant": "设计师、媒体从业者与三口之家", "feature": "错层阳台配空调机位，楼下商业配套齐全"},
	{"title": "百花片区公寓楼", "area": "百花与通新岭片区", "tenant": "陪读家庭、医生教师与科研院所职工", "feature": "深圳知名学区生活圈，作息规律"},
]

const WALKUPS := [
	{"title": "园岭新村步梯楼", "area": "园岭老住宅区", "tenant": "80 年代来深建设者家庭、年轻创业租客与社区小店", "feature": "特区早期六至七层马赛克外墙步梯楼，防盗网与天台绿植充满烟火气"},
	{"title": "华新村多层住宅", "area": "华强北生活圈", "tenant": "电子市场商户、青年白领租客与社区餐饮店主", "feature": "紧凑多层住宅群，一层常见便利店、糖水铺与快餐店"},
	{"title": "上步南生活大院", "area": "上步老城区", "tenant": "退休老职工、自由职业者与周边上班族", "feature": "老榕树环绕的多层砖混住宅，见证深圳早期城市记忆"},
]

static func _ensure_loaded() -> void:
	if _loaded: return
	_loaded = true
	var raw := FileAccess.get_file_as_string(DATA_PATH)
	var parsed: Variant = JSON.parse_string(raw) if raw != "" else null
	if parsed is Array:
		_items = parsed
		for b in _items:
			_by_id[int(b.id)] = b

static func count() -> int:
	_ensure_loaded()
	return _items.size()

static func at(scene: Vector2, sky_mask: Image = null) -> Dictionary:
	_ensure_loaded()
	if scene.y < 48.0 or scene.y >= 362.0 or scene.x < 0.0 or scene.x >= 2172.0:
		return {}
	if sky_mask != null:
		var sx := clampi(int(floorf(scene.x)), 0, sky_mask.get_width() - 1)
		var sy := clampi(int(floorf(scene.y)), 0, sky_mask.get_height() - 1)
		# Sky pixels (R >= 0.5) are transparent sky behind or beside towers.
		if sky_mask.get_pixel(sx, sy).r >= 0.5:
			return {}
	for i in range(_items.size() - 1, -1, -1):
		var b: Dictionary = _items[i]
		var r: Array = b.rect
		var rect := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
		if rect.has_point(scene):
			return {"kind": "building", "id": int(b.id)}
	return {}

static func box(id: int) -> Variant:
	_ensure_loaded()
	if not _by_id.has(id): return null
	var r: Array = _by_id[id].rect
	return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))

static func _office_status(now: Dictionary, lightshow: bool) -> String:
	var h := float(now.get("hour", 12)) + float(now.get("minute", 0)) / 60.0
	if lightshow and Env.light_show(now) > 0.5:
		return "福田中心区立面灯光秀展演中，部分高区仍在加班"
	if h >= 8.5 and h < 12.0:
		return "早间办公高峰，企业全员在岗运转"
	if h >= 12.0 and h < 14.0:
		return "午休时段，员工陆续下楼就餐或喝咖啡"
	if h >= 14.0 and h < 18.5:
		return "下午办公时段，会议与研发高频进行"
	if h >= 18.5 and h < 22.5:
		var rate := int(clampf(82.0 - (h - 18.5) * 14.0, 22.0, 85.0))
		return "夜间加班时段，楼内亮灯率约 %d%%" % rate
	if h >= 22.5 or h < 6.5:
		return "深夜静谧，仅值班机房、安保及零星加班层亮灯"
	return "清晨保洁与早到员工陆续进楼"

static func _home_status(now: Dictionary) -> String:
	var h := float(now.get("hour", 12)) + float(now.get("minute", 0)) / 60.0
	if h >= 6.5 and h < 9.2:
		return "早高峰出门时段，住户陆续赶往地铁与公交站"
	if h >= 9.2 and h < 17.5:
		return "白天安静时段，主要为居家办公者与老人留守"
	if h >= 17.5 and h < 22.8:
		return "傍晚归家高峰，万家灯火亮起，生活气息浓郁"
	return "深夜休息时段，绝大多数住户已熄灯入睡"

static func describe(id: int, now: Dictionary) -> Dictionary:
	_ensure_loaded()
	if not _by_id.has(id):
		return {"title": "", "subtitle": "", "rows": []}
	var b: Dictionary = _by_id[id]
	var code := str(b.code)
	var r: Array = b.rect
	var floors := maxi(5, roundi(float(r[3]) / 3.4))
	if LANDMARKS.has(code):
		var lm: Dictionary = LANDMARKS[code]
		return {
			"title": str(lm.title),
			"subtitle": str(lm.subtitle),
			"rows": [
				["入驻企业", str(lm.tenant)],
				["建筑规模", str(lm.height)],
				["建筑特色", str(lm.feature)],
				["实时状态", _office_status(now, bool(lm.lightshow))],
			],
		}
	if code in ["near_office", "far_office"]:
		var off: Dictionary = OFFICES[id % OFFICES.size()]
		var tag := "前排甲级写字楼" if code == "near_office" else "远景商务写字楼"
		var meters := floors * 4 + 8
		return {
			"title": str(off.title),
			"subtitle": "%s · %s" % [tag, str(off.area)],
			"rows": [
				["入驻企业", str(off.tenant)],
				["建筑规模", "约 %d 米（%d 层）" % [meters, floors]],
				["建筑特色", str(off.feature)],
				["实时状态", _office_status(now, false)],
			],
		}
	if code == "walkup":
		var wu: Dictionary = WALKUPS[id % WALKUPS.size()]
		return {
			"title": str(wu.title),
			"subtitle": "深圳早期步梯住宅 · %s" % str(wu.area),
			"rows": [
				["住户与业态", str(wu.tenant)],
				["建筑规模", "7 层多层步梯楼"],
				["建筑特色", str(wu.feature)],
				["实时状态", _home_status(now)],
			],
		}
	var hm: Dictionary = HOMES[id % HOMES.size()]
	var h_floors := maxi(16, roundi(float(r[3]) / 3.0))
	return {
		"title": str(hm.title),
		"subtitle": "高层住宅社区 · %s" % str(hm.area),
		"rows": [
			["住户构成", str(hm.tenant)],
			["建筑规模", "%d 层高层住宅塔楼" % h_floors],
			["建筑特色", str(hm.feature)],
			["实时状态", _home_status(now)],
		],
	}
