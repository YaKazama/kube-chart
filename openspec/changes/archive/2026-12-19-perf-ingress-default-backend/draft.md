---
change-id: perf-ingress-default-backend
updated_at: "2026-12-18T18:23:56Z"
---

# 统一 Ingress 默认后端与路径规则的字符串简写

## 目标

让 `networking.ingressSpec` 的 `defaultBackend` 字符串直接使用 `rules` 中 `->` 右侧的后端写法，共用一套后端匹配、解析和归一化逻辑。

## 需求

- 资源后端使用 `[apiGroup]/<kind>/<name>`。省略 `apiGroup` 时保留前导斜杠，写作 `/<kind>/<name>`，渲染时省略 `apiGroup`。
- 服务后端使用 `<name>:<name|number>`。冒号必填，纯数字端口按整数渲染，其他端口按名称处理。
- 两个入口均保留 `kind` 的原始拼写，将提供的 `apiGroup`、资源名、服务名和端口名转为小写。
- 忽略字符串首尾空白，后端内部的 `/` 和 `:` 两侧不允许空白。`defaultBackend` 不接受前导路径、路径类型或箭头。
- 移除 `resource` 和 `service` 关键字，不兼容以空白或逗号分隔的旧简写。格式不匹配、缺少必填段或多余段均中断渲染。

## 约束

- 保留两个独立正则。`K8S.INGRESS_BACKEND` 只匹配完整后端，`K8S.INGRESS_RULE` 只提取可选的 `pathType`、`path` 和后端文本。
- `defaultBackend` 字符串与 `networking.ingressSpec.rule` 共用 `networking.ingressSpec.backend`，统一构造资源或服务后端。

## 非目标

- 不改变 `defaultBackend` 原生对象、`rules` 原生数组和已有规则简写的行为。
- 不修改 `tls` 简写或下游 `definitions.*` 模板。

## 验收

- 下列每个后端分别作为 `defaultBackend` 字符串和 `rules` 的箭头右侧输入时，渲染出的后端对象一致。

| 后端简写 | 预期结果 |
|---|---|
| `/ConfigMap/CFG` | 保留 `ConfigMap`，资源名为 `cfg`，省略 `apiGroup` |
| `EXAMPLE.COM/HTTPBackend/MAIN` | 组名为 `example.com`，类型为 `HTTPBackend`，资源名为 `main` |
| `WEB:80` | 服务名为 `web`，`port.number` 为整数 `80` |
| `WEB:HTTP` | 服务名为 `web`，`port.name` 为 `http` |

- `defaultBackend` 输入 `resource cfg ConfigMap`、`service web 80`、`service,web,http`、`/api -> web:80` 或 `web:` 时渲染失败。
- `rules` 仍保留 `host` 和 `path` 的大小写，显式 `pathType` 归一为官方枚举拼写，省略时输出 `Prefix`。

## 开放问题

无
