# Nginx 配置生成模板任务

## 实施

- [x] T1 `templates/base/_env.tpl`：新增 `NGINX` 正则常量子树（`TIME`、`SIZE`、`RATE`、`ZONE`、`VARIABLE`、`HEADER_NAME`、`IDENT`、`NAME`、`TOKEN`、`LEVELS`）。
- [x] T2 `templates/extensions/nginx-config/Definitions/_LogFormat.tpl`：新增 `nginx-config.definitions.logFormat`。
- [x] T3 `templates/extensions/nginx-config/Definitions/_AccessLog.tpl`：新增 `nginx-config.definitions.accessLog`。
- [x] T4 `templates/extensions/nginx-config/Definitions/_ErrorLog.tpl`：新增 `nginx-config.definitions.errorLog`。
- [x] T5 `templates/extensions/nginx-config/Definitions/_ServerSSL.tpl`：新增 `nginx-config.definitions.serverSSL`。
- [x] T6 `templates/extensions/nginx-config/Definitions/_Map.tpl`：新增 `nginx-config.definitions.map`。
- [x] T7 `templates/extensions/nginx-config/Definitions/_LimitConnZone.tpl`：新增 `nginx-config.definitions.limitConnZone`。
- [x] T8 `templates/extensions/nginx-config/Definitions/_LimitReq.tpl`：新增 `nginx-config.definitions.limitReq`。
- [x] T9 `templates/extensions/nginx-config/Definitions/_LimitConn.tpl`：新增 `nginx-config.definitions.limitConn`。
- [x] T10 `templates/extensions/nginx-config/Definitions/_UpstreamServer.tpl`：新增 `nginx-config.definitions.upstreamServer`。
- [x] T11 `templates/extensions/nginx-config/Definitions/_Proxy.tpl`：新增 `nginx-config.definitions.proxy`（支持 `defaults` 与 `override` 字段合并与 headers 合并）。
- [x] T12 `templates/extensions/nginx-config/Definitions/_ProxyCache.tpl`：新增 `nginx-config.definitions.proxyCache`。
- [x] T13 `templates/extensions/nginx-config/Definitions/_ErrorPage.tpl`：新增 `nginx-config.definitions.errorPage`。
- [x] T14 `templates/extensions/nginx-config/Definitions/_Headers.tpl`：新增 `nginx-config.definitions.headers`。
- [x] T15 `templates/extensions/nginx-config/Definitions/_AllowDeny.tpl`：新增 `nginx-config.definitions.allowDeny`。
- [x] T16 `templates/extensions/nginx-config/Definitions/_AuthBasic.tpl`：新增 `nginx-config.definitions.authBasic`。
- [x] T17 `templates/extensions/nginx-config/Definitions/_AuthRequest.tpl`：新增 `nginx-config.definitions.authRequest`。
- [x] T18 `templates/extensions/nginx-config/Definitions/_Rewrite.tpl`：新增 `nginx-config.definitions.rewrite`。
- [x] T19 `templates/extensions/nginx-config/Main/_Main.tpl`：新增 `nginx-config.main`。
- [x] T20 `templates/extensions/nginx-config/Events/_Events.tpl`：新增 `nginx-config.events`。
- [x] T21 `templates/extensions/nginx-config/Mail/_Mail.tpl`：新增 `nginx-config.mail`。
- [x] T22 `templates/extensions/nginx-config/HTTP/_Listen.tpl`：新增 `nginx-config.http.listen`。
- [x] T23 `templates/extensions/nginx-config/HTTP/_Upstream.tpl`：新增 `nginx-config.http.upstream`。
- [x] T24 `templates/extensions/nginx-config/HTTP/_Location.tpl`：新增 `nginx-config.http.location`。
- [x] T25 `templates/extensions/nginx-config/HTTP/_Server.tpl`：新增 `nginx-config.http.server`。
- [x] T26 `templates/extensions/nginx-config/HTTP/_SSL.tpl`：新增 `nginx-config.http.ssl`。
- [x] T27 `templates/extensions/nginx-config/HTTP/_RealIp.tpl`：新增 `nginx-config.http.realIp`。
- [x] T28 `templates/extensions/nginx-config/HTTP/_OpenFileCache.tpl`：新增 `nginx-config.http.openFileCache`。
- [x] T29 `templates/extensions/nginx-config/HTTP/_Gzip.tpl`：新增 `nginx-config.http.gzip`。
- [x] T30 `templates/extensions/nginx-config/HTTP/_TempPaths.tpl`：新增 `nginx-config.http.tempPaths`。
- [x] T31 `templates/extensions/nginx-config/HTTP/_LimitReqZone.tpl`：新增 `nginx-config.http.limitReqZone`。
- [x] T32 `templates/extensions/nginx-config/HTTP/_ProxyCachePath.tpl`：新增 `nginx-config.http.proxyCachePath`。
- [x] T33 `templates/extensions/nginx-config/HTTP/_HTTP.tpl`：新增 `nginx-config.http`。
- [x] T34 `templates/extensions/nginx-config/Stream/_Listen.tpl`：新增 `nginx-config.stream.listen`。
- [x] T35 `templates/extensions/nginx-config/Stream/_Upstream.tpl`：新增 `nginx-config.stream.upstream`。
- [x] T36 `templates/extensions/nginx-config/Stream/_Server.tpl`：新增 `nginx-config.stream.server`。
- [x] T37 `templates/extensions/nginx-config/Stream/_Stream.tpl`：新增 `nginx-config.stream`。
- [x] T38 `templates/extensions/nginx-config/_Config.tpl`：新增 `nginx-config.config`。
- [x] T39 `templates/extensions/nginx-config/_ConfigMap.tpl`：新增 `nginx-config.configMap`。

## 验证

- [x] V1 `templates/extensions/nginx-config/` 最小有效：仅 `http` 渲染 `http {}`；单文件 ConfigMap 渲染 `data.nginx.conf`。
- [x] V2 `templates/extensions/nginx-config/` 完整有效：覆盖 main/events/http/stream/mail、upstream/server/location/listen/ssl/proxy 合并、限流、缓存、认证、重写、TCP/UDP、各作用域 custom。
- [x] V3 `templates/extensions/nginx-config/` 关键失败：缺失 name/files、非法枚举、端口/状态码越界、时间/大小/速率/zone 非法、非法 CIDR 与变量名、互斥字段冲突、upstream 缺 servers。
- [x] V4 `templates/extensions/nginx-config/` 继承合并：server headers 与 location headers 合并输出；proxyDefaults 与 location.proxy 合并。
- [x] V5 `templates/extensions/nginx-config/` 重名检查：`nginx-config.*` 与 `nginx-config.definitions.*` 无重复 `define`。
