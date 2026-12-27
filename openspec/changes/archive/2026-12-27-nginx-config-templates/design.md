# Nginx 配置生成模板设计

## 技术目标

- capability：`extensions/nginx-config`
- artifact-type：Helm library Chart 命名模板
- target：`templates/extensions/nginx-config/`

## 设计决策

### Decision: 分组与模板命名

- requirements：`模板入口与分组`
- choice：根目录放 `nginx-config.config` 与 `nginx-config.configMap`；其余按 `Main/`、`Events/`、`HTTP/`、`Stream/`、`Mail/`、`Definitions/` 分组，模板名用 `nginx-config.<能力>` 与 `nginx-config.definitions.<能力>`。
- rationale：与目录名及 extensions 命名规则一致，分组隔离上下文。

### Decision: ConfigMap 包装

- requirements：`ConfigMap 输出`
- choice：`nginx-config.configMap` 输入 `name`、可选 metadata 字段与必填非空 `files`；`files` 的键为 ConfigMap 数据键、值为配置上下文，逐键以 `nginx-config.config` 渲染后交 `core.configMap`。
- rationale：直接复用 `core.configMap` 的 metadata 与键校验；不同文件映射多个数据键。

### Decision: 数据键命名

- requirements：`ConfigMap 输出`
- choice：`files` 的键遵循 Kubernetes ConfigMap 键规则，使用不含路径分隔符的文件名（如 `nginx.conf`、`default.conf`）；`conf.d` 等目录位置由 Volume 挂载决定。
- rationale：ConfigMap 键不允许 `/`；将文件挂载目录与键名解耦。

### Decision: 顶层组装顺序

- requirements：`顶层配置组装`
- choice：`nginx-config.config` 固定按 `main`、`events`、`http`、`stream`、`mail` 顺序输出，仅输出输入中存在的段，不补占位或默认值。
- rationale：对应 nginx.conf 顶层上下文；存在性驱动渲染。

### Decision: 块与指令职责

- requirements：`模板入口与分组`、`HTTP 配置与嵌套结构`、`Stream 配置与嵌套结构`
- choice：上下文模板输出完整块（如 `server {}`、`location {}`、`upstream {}`）；`Definitions/` 模板只输出指令行；`nginx-config.config` 只负责拼接顶层。
- rationale：块与指令边界清晰，便于单独复用 Definitions 与分组渲染。

### Decision: 上下文字段覆盖

- requirements：`main、events 与 mail 配置`、`HTTP 配置与嵌套结构`、`Stream 配置与嵌套结构`
- choice：各上下文模板覆盖 `tmp-draft.md` 字段集；HTTP 与 stream 的日志、限流、map 等独立配置；main/events/http/upstream/server/location/map/stream/mail 均支持 `custom` 原样追加；mail 支持 `authHttp` 与 `servers`。
- rationale：字段集以草稿结构为准，各上下文通过 custom 保留扩展点。

### Decision: listen 与重定向职责

- requirements：`HTTP 配置与嵌套结构`
- choice：`nginx-config.http.listen` 只输出单个 `listen` 指令（含 `ssl`、`defaultServer`、`ipv6`、`reuseport`、`proxyProtocol`）；`http2` 与 `redirectToHttps` 由 `nginx-config.http.server` 处理，后者为对应端口输出跳转 `server` 块。
- rationale：单个模板只生成自身块，避免 listen 生成额外 server。

### Decision: 代理与响应头继承合并

- requirements：`共享结构与作用域合并`
- choice：`nginx-config.definitions.proxy` 接收 `defaults` 与 `override`，按字段合并、`headers` 按同名键覆盖；server 将 `headers` 传给 location，location 合并后在同层输出。
- rationale：nginx 子级出现 add_header / proxy_set_header 会整体覆盖父级，需合并输出。

### Decision: 校验实现

- requirements：`输入形态与校验边界`
- choice：枚举用 `base.string.normalize`+`base.string.enum`；整数用 `base.scalar.int`+`base.int.range`（端口 1–65535）；布尔用 `base.scalar.bool`/`base.bool`；字符串格式用 `base.string.verify`；IP/CIDR 用 `base.net.cidr` 与 `base.env` IP 常量；其余正则常量集中 `base.env`。
- rationale：复用既有基础能力并满足正则常量集中规则。

### Decision: 失败消息与类型门禁

- requirements：`输入形态与校验边界`
- choice：失败消息统一 `[模板名] 字段路径: 原因`；原生类型不匹配、必填缺失或互斥冲突立即 `fail`；未定义字段静默忽略；不输出 nginx 默认值。
- rationale：仓库统一失败格式与类型稳定要求。

### Decision: 资源级别模板不输出分隔符

- requirements：`模板入口与分组`
- choice：每个命名模板只渲染自身内容，不输出 `---`；ConfigMap 由 `nginx-config.configMap` 单个资源输出。
- rationale：library Chart 资源模板约定。

## 依赖契约

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`update`
- input：空字符串
- output：可由 `fromYaml` 解析的常量 Map；新增 `NGINX` 子树（`TIME`、`SIZE`、`RATE`、`ZONE`、`VARIABLE`、`HEADER_NAME`、`IDENT`、`NAME`、`TOKEN`、`LEVELS`）
- ownership：`base.env` 只声明静态常量；本次仅新增 `NGINX` 子树，不修改既有键；nginx-config 模板只读消费 `NGINX` 与既有 `NET.IPV4`/`NET.IPV6` 常量。

### Dependency: `core.configMap`

- availability：`existing`
- source：`templates/api-resources/Core/_ConfigMap.tpl`
- operation：`consume`
- input：包含 `name`、可选 metadata 字段与 `data` map 的上下文
- output：单个 core/v1 ConfigMap YAML
- ownership：ConfigMap 资源结构、metadata 与数据键校验由 `core.configMap` 负责；本能力只提供渲染后的配置文本映射。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：按核心能力契约调用
- output：YAML 字符串
- ownership：取值与合并语义由 `base.get` 负责；调用方负责错误保护与必填语义。

### Dependency: `base.scalar` 与 `base.scalar.int`、`base.scalar.bool`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：按核心能力契约调用
- output：标量文本或 YAML 标量 Map
- ownership：标量解码与布尔/整数归一化由 base 负责。

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：按核心能力契约调用
- output：归一化布尔文本或中断
- ownership：布尔归一化由 base 负责。

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：按核心能力契约调用
- output：校验后的值或中断
- ownership：数值范围校验由 base 负责；字段范围由 nginx-config 模板传入。

### Dependency: `base.string.normalize`、`base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：按核心能力契约调用
- output：归一化字符串或枚举官方拼写
- ownership：字符串归一化与枚举匹配由 base 负责。

### Dependency: `base.string.verify`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：list [字符串, 正则]
- output：trim 后校验通过的字符串；不匹配中断
- ownership：正则匹配与 trim 由 base 负责；正则由 base.env 提供。

### Dependency: `base.net.cidr`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：CIDR 字符串
- output：规范化 CIDR 或中断
- ownership：CIDR 形态与前缀范围校验由 base 负责；`all` 由调用方单独接受。

### Dependency: `base.isFromYamlError`、`base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` / `fromYamlArray` 结果
- output：`"true"` / `"false"`
- ownership：YAML 解析错误判定由 base 负责。

## 代码边界

### `templates/base/_env.tpl`

- access：`write`
- operations：新增 `NGINX` 正则常量子树
- writable-scopes：`base.env` 返回 Map 中新增 `NGINX` 键

### `templates/extensions/nginx-config/_Config.tpl`

- access：`write`
- operations：新增 `nginx-config.config`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/_ConfigMap.tpl`

- access：`write`
- operations：新增 `nginx-config.configMap`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Main/_Main.tpl`

- access：`write`
- operations：新增 `nginx-config.main`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Events/_Events.tpl`

- access：`write`
- operations：新增 `nginx-config.events`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Mail/_Mail.tpl`

- access：`write`
- operations：新增 `nginx-config.mail`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_HTTP.tpl`

- access：`write`
- operations：新增 `nginx-config.http`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_Upstream.tpl`

- access：`write`
- operations：新增 `nginx-config.http.upstream`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_Server.tpl`

- access：`write`
- operations：新增 `nginx-config.http.server`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_Location.tpl`

- access：`write`
- operations：新增 `nginx-config.http.location`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_Listen.tpl`

- access：`write`
- operations：新增 `nginx-config.http.listen`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_SSL.tpl`

- access：`write`
- operations：新增 `nginx-config.http.ssl`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_RealIp.tpl`

- access：`write`
- operations：新增 `nginx-config.http.realIp`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_OpenFileCache.tpl`

- access：`write`
- operations：新增 `nginx-config.http.openFileCache`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_Gzip.tpl`

- access：`write`
- operations：新增 `nginx-config.http.gzip`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_TempPaths.tpl`

- access：`write`
- operations：新增 `nginx-config.http.tempPaths`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_LimitReqZone.tpl`

- access：`write`
- operations：新增 `nginx-config.http.limitReqZone`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/HTTP/_ProxyCachePath.tpl`

- access：`write`
- operations：新增 `nginx-config.http.proxyCachePath`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Stream/_Stream.tpl`

- access：`write`
- operations：新增 `nginx-config.stream`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Stream/_Upstream.tpl`

- access：`write`
- operations：新增 `nginx-config.stream.upstream`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Stream/_Server.tpl`

- access：`write`
- operations：新增 `nginx-config.stream.server`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Stream/_Listen.tpl`

- access：`write`
- operations：新增 `nginx-config.stream.listen`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_LogFormat.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.logFormat`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_AccessLog.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.accessLog`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_ErrorLog.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.errorLog`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_ServerSSL.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.serverSSL`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_Map.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.map`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_LimitConnZone.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.limitConnZone`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_LimitReq.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.limitReq`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_LimitConn.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.limitConn`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_UpstreamServer.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.upstreamServer`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_Proxy.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.proxy`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_ProxyCache.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.proxyCache`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_ErrorPage.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.errorPage`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_Headers.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.headers`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_AllowDeny.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.allowDeny`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_AuthBasic.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.authBasic`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_AuthRequest.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.authRequest`
- writable-scopes：整文件（新建）

### `templates/extensions/nginx-config/Definitions/_Rewrite.tpl`

- access：`write`
- operations：新增 `nginx-config.definitions.rewrite`
- writable-scopes：整文件（新建）

## 验证设计

- 最小有效：仅 `http` 段生成 `http {}`；单文件 ConfigMap 生成 `data.nginx.conf`。
- 较完整有效：覆盖 `main`、`events`、`http`（upstream、server、location、listen、ssl、headers、proxy 合并、限流、缓存、认证、重写、custom）、`stream`（TCP/UDP、upstream、limit_conn、sni、custom）、`mail`（custom）；多文件 ConfigMap 生成 `nginx.conf` 与 `default.conf`。
- 关键失败：缺失 `name`/`files`、枚举非法、端口与状态码越界、时间/大小/速率/zone 格式非法、非法 CIDR、非法变量名、`proxyPass` 与 `grpcPass` 同时出现、`upstream` 缺少 `servers`。
- 依赖边界：`core.configMap` 使用真实实现；nginx-config 模板为新增实现；验证通过真实 Helm 渲染入口加载。
