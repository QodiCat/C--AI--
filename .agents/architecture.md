# 当前架构与目录

依据 server/internal/bootstrap/app.go、app/lib/features/、依赖清单及用户确认，更新于 2026-10-04。

## 目录职责
- .githooks/：提交应用改动时调用 tools/app_version_hook.py，只同步版本行。tools/android_version.py 维护版本解析、递增和交付校验，app/pubspec.yaml 是唯一版本配置。
- server/cmd/：API 与邮件、OSS 诊断命令入口。
- server/internal/config/：环境加载与配置映射；bootstrap/ 负责数据库、路由和服务装配。
- server/internal/modules/：auth、profile、item、outfit、wearlog、ai、recommendation、imageprocess、oss 按业务领域隔离。
- server/internal/infrastructure/：PostgreSQL/测试 SQLite、邮件和 Qwen 适配；models/ 为 GORM 数据模型，httpapi/ 为响应契约。
- [app/branding/](../app/branding/README.md)：衣序设计原图和各平台导出图标。app/lib/app/brand.dart 维护 Flutter 标题和登录标识，tools/configure_brand.py 为本地平台工程配置桌面名称和图标。
- app/lib/core/：网络、登录会话、公开配置和基础主题；features/ 按认证、衣橱、搭配、推荐、记录和个人资料组织。
- app/lib/features/wardrobe/models/：衣物展示模型；presentation/ 的列表、上传处理、识别确认、详情和批量处理分别独立。
- app/lib/features/outfits/：我的搭配列表/分类筛选、独立新增/编辑组合页面与所有单品图片展示。今日 AI 搭配为唯一推荐入口，原双页签在 2026-10-05 被替代。
- .agents/：现行工程规则；docs/：产品资料、源码部署、人类交付和明确标注的历史方案；UI设计图/：原始视觉资料。

## 核心边界
Flutter 通过 API 操作当前用户数据；后端负责鉴权、数据库、AI、OSS 凭据与签名。图片原图与抠图存私有 OSS，数据库存 oss:// 稳定地址；前端按需获取短期签名读取 URL。
注册用户与会话、密码更新与撤销全部会话使用事务。验证码仅在单进程内存，服务重启后无效。
识别由异步任务处理，单后端最多两项任务；前端批量最多 9 张、同时两张，每张一件单品。单张多件拆分仍是产品目标与当前实现的差距。
运行数据库为 PostgreSQL；SQLite 只用于测试。源码部署，不恢复 Docker。

## 已知边界与技术债
- 内存验证码、内存任务槽位不适合多实例；当前不宣称支持分布式部署。
- 部分早期路由仍未检查每个 GORM 写入错误，ApiClient 的 UI 错误呈现与领域层可继续分离；本次结构整理不扩展业务行为。
- 历史技术文档保留 SQLite 方案等设计，不是当前架构。其独有设计信息不删除，也不当作已实现事实。

个人资料新增独立身体数据编辑页面及 /me/body-measurements 接口，复用 User 与 ProfileRepository；围度暂不参与 AI 推荐。

## 2026-10-05 今日 AI 搭配
导航不再包含 AI/今日双页签；2026-12-17 移除我的搭配页的 AI 按钮，底部导航保留 TodayRecommendationPage 入口。移除 ai_stylist 前端领域与通用 AI 生成流，只保留今日生成与共享保存。weather 领域负责高德 Web 服务 HTTP 查询和天气契约（2026-11-08 替代 Open-Meteo），recommendation 装配天气与 AI。Flutter 使用 Geolocator 前台获取设备坐标；后台不获取定位，不以资料城市代替。

## 2026-10-05 衣橱显示设置
wardrobe 领域新增 WardrobeDisplayPreferences 模型、WardrobeDisplayRepository 与独立设置页，复用 ApiClient；个人中心和衣橱均进入该设置页。服务端 profile 持久化账号偏好，衣橱加载时读取本人设置和衣物，类型/季节筛选及分类按钮统一应用偏好。仅控制列表显示，组合编辑、已保存搭配、AI 不受影响。

部署工具由 tools/update_backend.py 本机入口与 deploy_backend_remote.py 远端应用器组成，目标配置为 deploy/backend.json（示例入库、实际配置忽略）。发布源码置于用户家目录 releases 唯一子目录，运行目录、私密配置与数据保留；不新增 Docker 或管理员服务依赖。

## 2026-11-08 衣橱视图与编辑
wardrobe 页面支持当前页面内 2/3/4 列选择；WardrobeCard 独立负责常规/缩略卡片。ItemDetailPage 进入独立 ItemEditorPage，复用 WardrobeRepository.updateItem；保存响应更新详情，返回衣橱重新加载。备注在识别确认、编辑和详情中复用 Item.notes，不增加客户端密钥或新外部服务。

## 2026-11-08 高德天气
weather.Client 以高德坐标转换（gps）→逆地理编码获取 adcode→实况与预报查询组成一次天气请求，总时限 20 秒、单次 HTTP 10 秒；response.go 独立负责实况、预报字段与时效校验。无旧提供方回退或虚构测量，缺少 Key 只阻断推荐生成，不阻断其他业务启动。Snapshot/前端/AI 同步使用当前温度、日夜预报、风向和风力等级；不再使用体感、最高最低温或 km/h 风速。无需数据库结构变更或依赖升级。

## 2026-11-14 衣物实测尺寸
wardrobe/models/garment_measurement.dart 管理上衣、裤子字段、位置、量法与用途；presentation/measurement_fields.dart 复用新增/编辑表单及详情展示。尺寸为单件衣物数据，与个人身体数据分开；item/measurements.go 负责后端白名单和范围校验，无新依赖或外部服务。

## 2026-11-14 自定义标签统计
wardrobe/models/wardrobe_tag_statistics.dart 统一解析 customTags 的 JSON 字符串/数组、去空白和单件去重、精确匹配与件数排序；presentation/wardrobe_tag_statistics_sheet.dart 负责统计面板。WardrobePage 复用已加载的本人衣物及既有筛选，统计先应用类型/季节/搜索/显示设置，最后独立应用标签选择。载入时校验标签数据，失败沿用错误/重试且禁用统计，不以空结果掩盖损坏数据。原添加方式卡片拆至 wardrobe_add_choice.dart，避免页面超过 500 行。后端契约与数据库无需变更。

## 2026-12-17 衣物图片与底部导航

- app_shell 使用按需创建的 IndexedStack 保留已访问页面。衣物、搭配、穿搭记录和衣橱显示设置保存后通知受影响的页面重新加载。仅查看详情返回时不重新拉取衣橱。
- wardrobe/data 下的 ImageSignatures 负责临时签名，WardrobeImageLoader 共享 16 MiB 图片字节内存缓存、四个下载名额和两个缩图名额。图片与缩略图分别缓存。浏览器用 IndexedDB，原生应用用临时目录，各端持久缓存的图片字节上限为 128 MiB。命中时跳过签名和下载。存储失败输出错误类型，网络失败进入可重试状态。
- 列表优先读取服务端缩略图，缺少时在本地等比缩放，长边最多 384 像素，保留透明背景。详情使用完整抠图或原图。外部更新图片内容时需更换对象地址。
