---
change-id: nginx-config-templates
updated_at: "2026-12-27T14:33:18Z"
---

# Nginx 配置生成模板

## 目标

- 根据 [`tmp-draft.md`](../../../tmp-draft.md) 中的 YAML 结构，创建用于生成 nginx 配置的 Helm 命名模板，并按分组写入 `templates/extensions/nginx-config/`。

## 需求

- 模板覆盖 `tmp-draft.md` 中的 `nginx` 层级：`main`、`events`、`http`（含 `upstreams`、`servers`、`locations`）、`stream`（含 `upstreams`、`servers`）与 `mail`。
- 最终生成的 YAML 是 Kubernetes ConfigMap；ConfigMap 的 `data` 按文件输出多个键（如 `nginx.conf`、`conf.d/*.conf`），存放对应的 nginx 配置内容。
- 模板按分组组织并写入 `templates/extensions/nginx-config/`：共用入口放根目录，按 `Main/`、`Events/`、`HTTP/`、`Stream/`、`Mail/`、`Definitions/` 分组子目录写入。
- 枚举值、数值范围与 string 校验以 nginx 官方文档为准；非法输入必须中断渲染。
- 模板名使用 `nginx-config.<能力>`，共享结构使用 `nginx-config.definitions.<能力>`，与目录名保持一致。
- 不使用 `enabled` 字段。
- 块或字段存在即渲染，缺省即不渲染；各作用域保留 `custom` 原样追加原生指令。
- 只接受原生标量、数组和 map，不提供字符串简写；未定义字段忽略，不注入 nginx 默认值。
- 同一字段按作用域就近覆盖（`http` → `server` → `location`）；`server.proxyDefaults` 由 `location.proxy` 按字段合并；`headers` 与 `proxy.headers` 合并后在同一层输出。
- 面向开源 Nginx；Nginx Plus 与第三方模块能力（`health_check`、`least_time`、`auth_jwt`、`brotli` 等）不纳入核心模板。
- 不增加 `*Spec` 层级，模板直接按 nginx 上下文生成配置块或指令。

## 期望输入格式

- 以 `tmp-draft.md` 中的 YAML 结构为输入格式参考，该结构需固化进 `spec.md` 与 `design.md` 作为正式契约（`tmp-draft.md` 位于 `.gitignore` 中）。

## 约束

- 目录名已确定为 `templates/extensions/nginx-config/`，用于与以后基于 Nginx 的 Kubernetes CRD 资源目录区分。

## 非目标

- 不实现基于 Nginx 的 Kubernetes CRD 资源模板（如 VirtualServer 等）。
- 不为 Nginx Plus 或第三方模块提供独立核心模板。

## 验收

- `templates/extensions/nginx-config/` 下按分组存在对应模板，`define` 名称符合命名规则且无重名。
- 渲染结果与 `tmp-draft.md` 的上下文层级一致；枚举、数值范围和字符串校验对非法值中断。
- 模板中不存在 `enabled` 开关字段。

## 开放问题

- 无。
