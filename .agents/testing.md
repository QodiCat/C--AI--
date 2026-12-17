# 测试与验证

后端在 server/ 执行 go test ./... 和 go vet ./...；SQLite 临时数据库用于自动化业务验证，不调用收费云服务。PostgreSQL 集成测试需要显式 TEST_POSTGRES_DSN，使用可创建临时 schema 的测试库，不使用真实客户数据或默认开发连接代替。
前端在 app/ 执行 flutter analyze --no-pub 和 flutter test --no-pub；前提是依赖已安装。新环境先执行 flutter pub get。测试中的模拟 HTTP 与图片不代表真实云端验收。
格式：Go 使用 gofmt；Dart 使用 dart format。结构检查统计维护的 .go/.dart 文件不超过 500 行，所有 AGENTS.md 不超过 50 行，检查现行文档相对链接及 git diff --check。

## 2026-10-04 本次整理验证
- Go 全套 `go test ./...` 通过；`go vet ./...` 通过。首次沙箱测试因 httptest 监听本机端口被禁止而失败，允许本机测试端口后复验通过。
- Flutter `flutter analyze --no-pub` 无问题，`flutter test --no-pub` 12 项通过。
- 根目录 `python3 tools/check_structure.py` 通过：入口 44 行、维护源码均≤500行、现行文档链接有效；`git diff --check` 通过。
- 不启动前后端、不修改远端数据库/OSS、不发送邮件、不调用收费 AI。
- 本次不执行生产构建或部署；不宣称移动端真机或客户验收通过。
- CI 尚未建立；历史测试结果不能替代改动后的复验。

## 2026-10-04 搭配管理验证
- 后端全套 go test ./...、go vet ./... 通过；新增测试覆盖编辑分类、重复/跨用户衣物、跨用户改删、删除失败与历史保留。
- 前端 flutter analyze --no-pub 无问题，flutter test --no-pub 14 项通过；覆盖分类筛选、确认/取消删除、编辑回填与衣物替换。
- 结构检查与 git diff --check 通过，AGENTS.md 仍为 44 行。未运行真实数据库迁移、启动服务、生产构建或客户验收。

## 2026-10-05 身体数据验证
- Go 全套 go test ./...、go vet ./... 通过；新增本人保存/清空、非法/null 输入、用户隔离和基础资料不丢失身高体重测试。
- Flutter analyze --no-pub 无问题；flutter test --no-pub 15 项通过，新增回填、输入校验、清空请求、保存失败保留输入测试。
- 初次工具因缓存只读失败，经审批使用 SDK 缓存复验；页面测试调整焦点与滚动等待后通过。结构检查和 diff --check 通过，根 AGENTS.md 实测 45 行。
- 未启动真实服务、迁移 PostgreSQL、构建生产包、调用收费 AI 或进行真机/客户验收。

## 2026-10-05 今日 AI 搭配验证
- Go 全套 go test ./...、go vet ./... 通过；覆盖坐标校验、零坐标、鉴权/用户衣物隔离、手填天气不能覆盖服务端结果、天气失败阻断 AI、旧生成路由 404、天气代码/缺失/null/非法/过期数据、HTTP 错误、取消及配置覆盖。核心端到端流改为自动天气今日生成，保留保存与穿搭记录回归。
- Flutter analyze --no-pub 无问题；flutter test --no-pub 18 项通过，覆盖只保留场景输入、获取设备坐标、天气展示、失败重试、当地日期/天气一致的记录；flutter build web --release --no-pub 通过。
- 使用公开示例坐标验证 Open-Meteo 真实接口连通与字段格式；无用户定位数据或收费 AI 调用。Android 前台粗略定位清单已由 tools/configure_location.py 配置；iOS 工程未生成。
- 结构与 git diff --check 通过，AGENTS.md 实测 45 行。未启动真实服务、部署、迁移数据库、构建 Android/iOS 或验证真机 GPS/浏览器权限/客户验收。

## 2026-10-05 衣橱显示设置验证
- Go 全套 go test ./...、go vet ./... 通过；新增默认显示全部、旧用户迁移保留数据、多选保存/读取、非法/重复/null 选项、鉴权与用户隔离、写入失败回滚、恢复全部验证。
- Flutter analyze --no-pub 无问题，flutter test --no-pub 22 项通过；新增类型与多季节组合匹配、四季/历史标签、设置保存与实际列表/分类入口过滤、重进持久化、失败保留选择、恢复全部、加载失败重试验证。
- 初次分析发现新增代码括号风格问题，修正后复验通过。结构检查与 git diff --check 通过，AGENTS.md 实测 45 行，维护源码均不超过 500 行。
- 未启动真实服务、执行真实 PostgreSQL 迁移、生产构建、部署或真机/客户验收。

## 2026-10-05 Android 安装包构建验证
- Flutter doctor 确认 Android SDK 36、Java 17 和许可证就绪，flutter build apk --release --no-pub 成功，原产物 53,609,447 字节；交付副本 app/build/installers/ai-closet-0.1.0-usb-test.apk。
- apksigner verify --verbose 通过（v2，单签名）；aapt 核验包名 com.example.ai_closet_app、0.1.0/1、minSdk 24、targetSdk 36、三种 ABI、INTERNET/ACCESS_COARSE_LOCATION 权限。使用本地已有测试签名。
- 解包确认只包含公开 API_BASE_URL=http://localhost:3000；适用于 adb reverse 的 USB 本机测试。独立联网地址待用户提供，未声称手机业务可独立连通。
- 无源码行为更改，沿用上一任务已通过的 Go test/vet、Flutter analyze 与 22 项测试；本次新增 APK 编译/签名/包内容检查。未启动真实后端、部署、安装到手机或执行真机验收。结构检查与 diff --check 通过，AGENTS.md 45 行。

## 2026-10-05 指定服务器 APK 复验
- 用户提供 115.25.46.153，沿用后端现有 3000 端口更新公开客户端配置；flutter build apk --release --no-pub 成功，交付 app/build/installers/ai-closet-0.1.0-server.apk（53,609,451 字节）。
- apksigner verify --verbose 通过（v2）；解包断言只包含 API_BASE_URL=http://115.25.46.153:3000。无源码行为变更，无依赖升级；已有 USB 测试副本保留。
- 只读健康探测失败：直接 :3000/health 连接错误，/api/health 返回 404。未声称线上服务可用；未登录服务器、部署、启动后端、修改数据库或真机安装。
- 结构检查和 diff --check 通过，AGENTS.md 实测 45 行。

## 2026-10-07 一键更新脚本验证
python3 -m unittest discover -s tools/tests -v 共 8 项通过；覆盖仅打包源码/排除凭据、路径穿越拒绝、预检无 SSH、编译失败保留旧程序、未知端口不停止、成功备份和配置保留、健康失败停新程序/还原旧二进制但不自动回滚数据库、实际本机脱离会话进程的 /proc 身份匹配与停止。首次发现本机 Python 3.8 不支持 removesuffix，调整后复验通过。
python3 tools/update_backend.py --dry-run 通过，未连接服务器。无 Go/Dart 业务源码改动，不重复既有业务测试。不执行真实服务启动、部署、数据库迁移或收费云调用；本地进程测试仅运行临时 C 夹具。
补齐缺失的部署/需求说明，并修复指向已不在仓库的历史材料链接；结构检查及 diff --check 通过，AGENTS.md 实测 45 行。

## 2026-11-08 衣橱缩略视图、属性编辑与备注
- Go 全套 go test ./...、go vet ./... 通过。新增衣物 API 测试覆盖创建/编辑多行备注、2000 字边界与超限拒绝、旧客户端省略保留、显式空值清空、本人隔离、数据库失败不写入、保留图片/归属/状态/数组属性；SQLite 旧表迁移验证衣物保留及默认空备注。
- Flutter analyze --no-pub 无问题；flutter test --no-pub 共 25 项通过。覆盖属性回填与详情更新、完整编辑快照、价格/日期/备注长度校验、失败保留输入、清空备注、识别确认新增备注、320 像素窄屏 2/3/4 列切换与查看更多衣物、详情入口和取消编辑。窄屏初测发现按钮溢出，改为 Wrap 后通过。
- flutter build web --release --no-pub 通过。结构检查和 git diff --check 通过，AGENTS.md 45 行。
- 首次 Go 测试受缓存只读/临时端口限制，改用 /tmp 缓存并授权本机测试端口后通过。Flutter 使用 Linux SDK，授权缓存写入并仅对测试命令绕过代理后通过；未改系统代理。
- 未启动真实业务服务、部署、调用收费 AI/OSS/邮件、执行真实 PostgreSQL 迁移或进行真机/客户验收。数据库迁移须部署前备份；视图档位仅当前页面状态，重新创建页面默认两列。

## 2026-11-08 高德天气切换
- Go 全套 go test ./...、go vet ./... 通过。高德本机 HTTP 夹具覆盖 GPS 转换、三位小数及经纬度顺序、行政区解析（无关 city 空数组）、实况/预报分开查询、地区匹配、当前/日夜温度与风力原文、零/负温度、午夜日期、缺少 Key、无效坐标、取消/超时、HTTP/业务/超额错误、重定向、超长/异常 JSON、缺字段及实况/预报过期和未来时间；错误不含 Key/请求 URL，不虚构体感或 km/h。
- 推荐路由与核心 MVP 回归已改用高德契约；验证缺少 Key 返回 503 配置提示、天气失败不调用 AI、用户衣物隔离、真实天气摘要/城市/日期进入 AI，并保留旧手工天气不能覆盖后端数据的断言。
- Flutter analyze --no-pub 无问题；flutter test --no-pub 25 项通过，天气用例校验高德来源、日夜预报/风力显示，无体感/风速/null 文案，以及天气失败重试和穿搭记录日期一致。flutter build web --release --no-pub 通过。
- 本机 HTTP 测试经授权临时端口执行；Flutter 使用 Linux SDK 并仅对测试命令绕过代理。结构检查及 git diff --check 通过，AGENTS.md 45 行。
- server/.env 未配置 AMAP_API_KEY（仅检查有无，未打印凭据）。未调用真实高德/收费 AI/OSS/邮件、启动业务服务、部署、真实数据库迁移或客户验收；实际天气联通和稳定性需配置有效 Web 服务 Key 后验证。

## 2026-11-11 高德 Key 诊断脚本
- `python3 -m unittest discover -s tools/tests -p test_check_amap.py -v`：5 项离线测试通过，覆盖配置环境优先、错误码与网络错误脱敏、定位失败后独立天气验证、成功链路及拒绝重定向。
- CLI 帮助、结构检查和 git diff --check 通过，AGENTS.md 45 行。未修改 Go/Dart，无业务测试重跑；未调用真实高德或部署，不宣称实际 Key 已验证。

## 2026-11-13 衣橱视图设置入口
- Flutter analyze --no-pub 无问题；衣橱显示设置专项测试 5 项通过，新增覆盖列数设置收进右上角设置面板、切换后面板仍可操作及关闭后恢复页面。
- Dart 格式、结构检查和 git diff --check 通过。测试仅对命令绕过本机代理并使用 Flutter SDK 缓存写权限。
- 未启动服务、部署或进行客户验收。

## 2026-11-14 衣物实测尺寸
- Go 全套 go test ./...、go vet ./... 通过；扩展衣物 API 测试覆盖创建、替换、旧客户端省略/null 保留、清空、非法/未知/null 单项、账号隔离、写入失败及 SQLite 旧表迁移。
- Flutter test --no-pub 共 29 项通过，覆盖裤子尺寸新增、回填、非法及折叠后校验、保存失败保留、清空、详情量法；修正此前衣橱列数测试仍使用旧入口的问题。
- 初次测试发现新增页折叠控件缺少 Material 容器，修正后通过；提示队列测试等待修正后通过。Go 本机 HTTP 夹具与 Flutter 缓存/测试端口经授权执行，未改系统代理。
- 未启动业务服务、部署、执行真实 PostgreSQL 迁移、调用收费服务或进行真机/客户验收。生产数据库需备份后迁移。

本次最终 Flutter analyze --no-pub 无问题；结构检查与 git diff --check 通过，根 AGENTS.md 实测 45 行。未构建生产包。

## 2026-11-14 自定义标签统计
- Flutter analyze --no-pub 无问题；flutter test --no-pub 共 34 项通过。新增 5 项测试覆盖重复/多标签、首尾空白、未设置标签、归档/丢弃、排序、精确筛选与取消、类型/搜索/显示设置叠加、编辑返回统计刷新、异常标签与网络失败重试，以及 320×600 窄屏下 52 个标签滚动和特殊标签名称。
- 初次静态分析发现拆分组件缺 key 参数和异步 context 检查，已修正。编辑返回测试初次点击屏幕外卡片文字失败，改为实际点击可见图片后全套通过，未绕过断言。
- Dart 格式、结构检查及 git diff --check 通过，根 AGENTS.md 45 行。Flutter 经授权写 SDK 缓存并使用本机测试端口，仅测试命令绕过代理，未改系统代理。
- 无 Go、API、依赖、配置或数据库变化，未重跑 Go 测试；未启动真实服务、构建生产包、部署、调用云服务或执行真机/客户验收。

## 2026-11-14 部署与 Android 打包教程
- 核对后端上传/编译/重启脚本、配置示例、GORM AutoMigrate，以及当前本机 Android Manifest、Gradle debug 签名、pubspec 版本与客户端配置读取方式；同步 docs/DEPLOYMENT.md、产品与工程索引和 TODO.md。
- `python3 tools/update_backend.py --config deploy/backend.example.json --dry-run` 通过，不连接服务器；结构检查及 git diff --check 通过，AGENTS.md 45 行。
- 仅文档变化，无业务代码测试重跑；Android 发布/签名、网络安全及 pg_dump 用法对照官方文档。教程中的正式签名片段未实际应用/编译；未连接服务器、迁移或备份真实数据库、修改私密配置、生成密钥、构建/安装新 APK 或进行手机验收。

## 2026-12-07 新服务器地址 APK

- 在 app/ 执行 `flutter build apk --release --no-pub --build-number=2` 成功，交付 `app/build/installers/ai-closet-0.1.0+2-server.apk`，包内 API 为 `http://115.25.46.248:3000`。
- apksigner 校验通过，沿用旧服务器测试包的 debug 签名；aapt 确认包名 `com.example.ai_closet_app`、版本 `0.1.0+2`。未安装到手机或验证服务器联通。

## 2026-12-07 Android 版本管理验证

- `bash tools/build_apk.sh` 使用 app/pubspec.yaml 生成 `app/build/installers/ai-closet-0.1.0+3-server.apk`。aapt、apksigner 和包内配置确认版本 0.1.0、构建号 3、与 +2 相同的包名及 debug 签名、API 地址 http://115.25.46.248:3000。
- 重复构建被拒绝且产物哈希未变；隔离目录验证回退构建号和无效版本格式被拒绝。结构与差异检查通过。未安装到手机或测试远端服务，业务代码未变。

## 2026-12-07 手机端衣物图片缓存

- Flutter analyze 无问题，Flutter test 40 项通过。新增缓存用例覆盖合并并发下载、缓存实例重建后读盘、容量回收以及下载失败后重试。首次测试受到本机 WebSocket 代理干扰，仅对重试命令去掉代理后通过。
- Web release 和 Android release 构建通过。交付 `app/build/installers/ai-closet-0.1.0+4-server.apk`，已核对构建号 4、与 +3 相同的 debug 签名及包内 API 地址 http://115.25.46.248:3000。未执行真机滚动、真实 OSS 或服务器验收。

## 2026-12-17 Web 图片缓存与切页验证

- app/ 下 flutter pub get --offline 复用锁定版本。flutter analyze --no-pub 无问题，flutter test --no-pub 52 项通过。新增签名并发合并、过期、会话与账号隔离、并发上限、失败重试和切页保留测试。初测发现清理任务返回自身 Future 导致请求超时，改为仅移除条目后复验通过。
- 单独运行 `flutter test --no-pub --platform chrome test/browser/wardrobe_cache_browser.dart`。两项测试通过，覆盖真实 IndexedDB 重建、容量回收、缩略图尺寸、完整图片复用。测试文件放在 test/browser 下，避免普通 VM 套件导入浏览器 API。使用临时 Chromium 131 和 CHROME_EXECUTABLE，首次启动因区域设置无效卡住，指定 en_US.UTF-8 和 en-US 后通过。
- flutter build web --release --no-pub --no-web-resources-cdn 输出至临时目录。Chromium 在 412 × 844 下通过本机模拟接口打开发布版，六个不同 URI 首次各签名、下载一次。展开搭配、返回衣橱、强制刷新后签名和下载累计各六次，已检查显示结果。未访问线上 OSS、部署或真机测试。

## 2026-12-17 衣序应用标识

- Flutter analyze --no-pub 无问题，flutter test --no-pub 54 项通过。根目录执行 `python3 -m unittest tools.tests.test_configure_brand` 四项通过，覆盖脚本重复执行、权限与标识符保留、资源尺寸、Web 主屏幕和异常模板。初测发现 Python 3.8 不支持 removesuffix，改用兼容写法后复验通过。
- 本地生成 Android、Web 平台资源。flutter build apk --debug --no-pub 通过，aapt dump badging 核对名称「衣序」和原包名，解包核对五档 PNG、自适应图标与登录页资源。未递增版本、未发布。iOS 未生成正式工程，在临时目录用 Flutter 模板验证 19 个图标槽位，未构建 iOS 或真机验收。

## 2026-12-17 衣序 Android 1.0.0

- `python3 tools/android_version.py major` 从 0.1.0+4 生成 1.0.0+5。版本和品牌工具共 10 项单测通过，覆盖递增、非法值、旧包、归档、标签及重复和回退版本。Flutter analyze 无问题，54 项 Flutter 测试通过。
- `bash -n tools/build_apk.sh` 和通用 APK release 构建通过。aapt 确认衣序 1.0.0、构建号 5、minSdk 24、targetSdk 36 和三种 ABI。apksigner 验证 v2 签名，包名和调试证书与五份归档包一致。核对包内公开配置与上一版一致、登录图标及 ZIP 完整性。重复打包已拦截，SHA-256 未改变，见[发布记录](../app/CHANGELOG.md)。
- 个人安装包仍使用 HTTP 后端。未连接后端、真机安装或上架。归档路径为 app/build/installers/archive/，此前同目录旧包的原始路径仅作历史记录。

## 2026-12-17 提交应用更新自动升版

- 已核对本地无自定义钩子并在当前仓库设置 core.hooksPath 为 .githooks。新克隆需按[部署说明](../docs/DEPLOYMENT.md#f-构建检查并安装-apk)启用。
- pre-commit 和 post-commit 的 sh -n 检查通过。9 项独立临时 Git 仓库测试覆盖连续提交、多文件、按路径提交、暂存隔离、保留未暂存内容、手动升版、版本冲突和回退、取消重试、仅改文档和测试。另有 6 项版本测试、4 项品牌工具测试通过。
- 本次仅更新提交流程，未改动 Flutter 产品代码或重新打包，不涉及真机验收。
- 额外运行 python3 -m unittest discover -s tools/tests 共 32 项，31 项通过。后端更新的 test_dry_run_does_not_connect_to_server 报缺少 server/go.mod，已核实任务开始时的 v1.0.0 也未包含 server/。未修改后端工具或测试。
