---
updated_at: "2026-12-27T15:03:31Z"
---

# Nginx 配置生成模板规格

## Purpose

为 Helm 父 Chart 提供按 nginx 配置上下文生成配置文本与 ConfigMap 的命名模板集合。

## ADDED Requirements

### Requirement: 模板入口与分组

系统 MUST 在 `templates/extensions/nginx-config/` 下按分组提供命名模板：根目录为 ConfigMap 与配置组装入口，`Main/`、`Events/`、`HTTP/`、`Stream/`、`Mail/`、`Definitions/` 为对应分组；资源模板名使用 `nginx-config.<能力>`，共享结构模板名使用 `nginx-config.definitions.<能力>`。

#### Scenario: 按分组调用模板

- **WHEN** 父 Chart 使用 `templates/extensions/nginx-config/` 下的命名模板
- **THEN** 每个分组提供对应上下文的模板，且不存在重名 `define`

#### Scenario: 忽略 enabled 字段

- **WHEN** 输入包含 `enabled` 或其他未定义字段
- **THEN** 模板忽略该字段，不据此启用或禁用任何配置

### Requirement: ConfigMap 输出

系统 MUST 提供 `nginx-config.configMap` 渲染 `core/v1` ConfigMap；输入通过 `files` 映射给出多个数据键与对应的 nginx 配置上下文，键为遵循 ConfigMap 键规则的文件名（如 `nginx.conf`、`default.conf`，`conf.d` 目录由挂载映射），值为由 `nginx-config.config` 渲染的配置上下文。

#### Scenario: 多文件 ConfigMap

- **WHEN** `name` 必填且 `files` 提供 `nginx.conf` 与 `default.conf` 两个条目
- **THEN** 输出单个 ConfigMap，`data` 包含两个键，值分别为对应上下文生成的 nginx 配置文本

#### Scenario: ConfigMap 必填缺失或非法

- **WHEN** `name` 缺失、`files` 为空，或数据键不符合 ConfigMap 键规则
- **THEN** 渲染中断并报告失败

### Requirement: 顶层配置组装

系统 MUST 提供 `nginx-config.config`，按 `main`、`events`、`http`、`stream`、`mail` 的顺序渲染配置文本；仅渲染输入中存在的顶层段，缺少的段不输出，不注入 nginx 默认指令。

#### Scenario: 完整配置

- **WHEN** 输入同时包含 `main`、`events`、`http`、`stream`、`mail`
- **THEN** 输出按固定顺序包含全局指令、`events {}`、`http {}`、`stream {}` 与 `mail {}`

#### Scenario: 仅部分段

- **WHEN** 输入只包含 `http`
- **THEN** 只输出 `http {}` 块

### Requirement: main、events 与 mail 配置

系统 MUST 提供 `nginx-config.main`、`nginx-config.events`、`nginx-config.mail`：`main` 支持 `workerProcesses`、`workerRlimitNofile`、`loadModules`；`events` 支持 `workerConnections`、`use`、`multiAccept`；`mail` 支持 `authHttp` 与 `servers`；三者均支持 `custom` 原样追加指令。

#### Scenario: main 与 events 渲染

- **WHEN** `main` 设置 `workerProcesses: "auto"`、`loadModules`，`events` 设置 `workerConnections: 4096`、`use: "epoll"`
- **THEN** 输出对应 `worker_processes`、`load_module` 与 `events {}` 指令

#### Scenario: mail 服务器

- **WHEN** `mail` 包含 `servers` 项，项内提供 `listen` 与 `proxyPass`
- **THEN** 输出 `mail {}` 及对应 `server {}` 块

### Requirement: HTTP 配置与嵌套结构

系统 MUST 提供 `nginx-config.http` 及 `nginx-config.http.upstream`、`nginx-config.http.server`、`nginx-config.http.location`、`nginx-config.http.listen`，覆盖 `http`、`server`、`location`、`upstream`、`listen` 及 HTTP 级日志、请求处理、真实 IP、文件句柄缓存、压缩、限流、SSL、`resolver`、`maps`、`proxyCachePaths`、`tempPaths` 等配置；`http`、`upstream`、`server`、`location` 与 `map` 均支持 `custom` 原样追加指令。

#### Scenario: HTTP 上游与服务器

- **WHEN** `http` 包含 `upstreams`、`servers`，`servers` 包含 `listen`、`ssl`、`locations`
- **THEN** 输出 `upstream {}`、`server {}`、`location {}` 与 `listen` 指令

#### Scenario: HTTPS 跳转

- **WHEN** `listen` 项设置 `redirectToHttps: true`
- **THEN** `nginx-config.http.server` 额外输出监听该端口的跳转 `server` 块，返回 301 到 HTTPS，且不承载 `locations`

#### Scenario: http2 指令

- **WHEN** `listen` 项设置 `http2: true`
- **THEN** 在所属 `server` 块输出 `http2 on;`

#### Scenario: 代理默认值与覆盖

- **WHEN** `server` 设置 `proxyDefaults`，`location` 设置 `proxy` 或提供 `proxyPass`
- **THEN** `location` 的 `proxy` 按字段覆盖 `proxyDefaults`，`headers` 按同名键覆盖后合并输出

#### Scenario: custom 追加

- **WHEN** `http`、`upstream`、`server`、`location` 或 `maps` 项设置 `custom` 字符串数组
- **THEN** 各元素原样追加到对应配置块内

### Requirement: Stream 配置与嵌套结构

系统 MUST 提供 `nginx-config.stream`、`nginx-config.stream.upstream`、`nginx-config.stream.server`、`nginx-config.stream.listen`，覆盖 TCP 与 UDP 四层代理、日志、转发默认值、限流、`maps`、`upstreams`、`servers`；`stream`、`upstream` 与 `server` 均支持 `custom` 原样追加指令。

#### Scenario: TCP 与 UDP 代理

- **WHEN** `stream.servers` 包含监听端口项，其中一项设置 `udp: true`
- **THEN** 分别输出 TCP 与带 `udp` 参数的 `listen` 及对应 `proxy_pass`

#### Scenario: stream 限流与 SNI 透传

- **WHEN** `stream` 提供 `limitConnZones`、`limitConn`，或服务器设置 `sslPreread: true`
- **THEN** 输出对应 `limit_conn_zone`、`limit_conn` 与 `ssl_preread on;`

#### Scenario: stream custom 追加

- **WHEN** `stream`、`upstream` 或 `server` 设置 `custom` 字符串数组
- **THEN** 各元素原样追加到对应配置块内

### Requirement: 共享结构与作用域合并

系统 MUST 在 `Definitions/` 提供可复用的 `nginx-config.definitions.*` 模板，覆盖日志格式、访问日志、错误日志、服务器证书、`map`、限流区与限流、上游节点、代理、代理缓存、错误页、响应头、访问控制、基础认证、前向认证与重写；HTTP 与 stream 共用日志、map、限流、上游节点等结构；`map` 支持 `custom` 原样追加条目。

#### Scenario: 跨协议复用

- **WHEN** `http` 与 `stream` 同时配置 `logFormats`、`maps`、`limitConnZones`
- **THEN** 同一 `nginx-config.definitions.*` 模板输出两种上下文对应的指令

#### Scenario: add_header 合并

- **WHEN** `server` 与 `location` 分别设置 `headers`
- **THEN** 同名键以更具体作用域覆盖，最终在同一作用域输出，避免子级整体覆盖父级

### Requirement: 输入形态与校验边界

系统 MUST 只接受原生标量、数组与 map，不提供字符串简写；字段存在即渲染，缺省即不渲染；必填缺失、类型非法、枚举越界、整数越界、IP/CIDR 非法、时间/大小/速率/区格式非法或互斥字段冲突时必须中断渲染。校验范围以 nginx 官方文档为准。

#### Scenario: 枚举校验

- **WHEN** `errorLog.level`、`events.use`、`location.modifier`、`proxy.httpVersion`、`ssl.protocols`、`ssl.verifyClient`、`upstream.strategy` 或 `gzip.proxied` 不在允许值内
- **THEN** 渲染中断

#### Scenario: 数值与格式校验

- **WHEN** 端口不在 1–65535、`gzip.compLevel` 不在 1–9、状态码不在 400–599、`proxyResponses` 小于 0、时间/大小/速率/zone 格式非法
- **THEN** 渲染中断

#### Scenario: 访问控制与变量校验

- **WHEN** `allow`/`deny` 非 `all` 且不是合法 IP/CIDR，或 `maps` 的 `name`/`source` 不是变量名
- **THEN** 渲染中断

#### Scenario: 互斥与必填

- **WHEN** `location` 同时设置 `proxyPass` 与 `grpcPass`，或 `upstream` 缺少 `name`/`servers`，或 `server` 缺少 `listen`
- **THEN** 渲染中断

## 非目标

- 不实现基于 Nginx 的 Kubernetes CRD 资源模板（如 VirtualServer 等）。
- 不为 Nginx Plus 或第三方模块（`health_check`、`least_time`、`auth_jwt`、`brotli` 等）提供核心模板。
