# 衣序 · AI 衣橱前端

[应用名称和图标](branding/README.md)保存在源码中。生成 Flutter 平台目录后，从仓库根目录运行 `python3 tools/configure_brand.py`，再启动应用或构建。Android 发包脚本会自动执行 Android 配置步骤。

Android 版本由 `pubspec.yaml` 管理。新克隆需先按部署文档启用 Git 钩子，此后每次提交应用改动自动递增补丁号和构建号。参见[发布记录](CHANGELOG.md)和[升级版本、构建与安装](../docs/DEPLOYMENT.md#f-构建检查并安装-apk)。

复制 `.env.example` 为 `.env`，设置 `API_BASE_URL=http://localhost:3000`。前端 `.env` 会随客户端公开发布，只允许 API 地址，不要放服务端密钥。

```bash
flutter pub get
flutter run -d web-server --web-hostname=0.0.0.0 --web-port=8080
```

浏览器访问 `http://localhost:8080`。手机访问时将 `.env` 中 API 地址改为电脑局域网 IP，并在 `server/.env` 配置对应的 `CORS_ORIGIN`。

生产部署配置 `API_BASE_URL=/api`，执行 `flutter build web --release`，通过 Nginx 托管 `build/web/` 并代理 API。详细步骤见 [部署文档](../docs/DEPLOYMENT.md)。

今日 AI 搭配在生成时请求前台定位并由后端获取天气，无手动天气/温度字段。浏览器需 HTTPS 或 localhost；手机局域网 HTTP 不支持定位。生成平台目录后在仓库根运行 python3 tools/configure_location.py 配置原生定位权限；iOS 工程当前尚未生成。

天气提供方为高德地图；Web 服务 Key 只配置于 server/.env。页面展示当前气温、日夜预报温度和风力等级；后端天气字段变更时须同步更新客户端。配置和重启步骤见 [部署文档](../docs/DEPLOYMENT.md)。
