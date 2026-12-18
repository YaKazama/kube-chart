---
updated_at: "2026-12-18T18:10:32Z"
---

# 重构 Ingress rules 字符串简写规格

## MODIFIED Requirements

### Requirement: rules 抽象条目格式

系统 MUST 对 `rules` 对象中每个 host 下的字符串条目做全量匹配，支持以下两种形式。对象写法替换整个 `rules` 数组。

- 资源形式：`[pathType:]<path> -> [apiGroup]/<kind>/<name>`
- 服务形式：`[pathType:]<path> -> <name:><name|number>`

`->` MUST 必填，替代原有固定关键字 `resource` 与 `service`；旧条目格式 `<path> [pathType] resource <name> <kind> [apiGroup]` 与 `<path> [pathType] service <name> <name|number>` MUST NOT 再被接受。

`[pathType:]` MUST 可选，`pathType` MUST 大小写不敏感匹配 `Exact`、`Prefix`、`ImplementationSpecific`；省略时 MUST 使用 `Prefix` 并以默认值显式渲染。

`<path>` MUST 必填且 MUST 以 `/` 开头。

资源形式中 `apiGroup` MUST 可选。省略时使用 `/kind/name` 表示核心 API 组，输出 MUST 省略 `apiGroup` 字段。提供时使用 `<apiGroup>/<kind>/<name>`。

服务形式中 `<name:>` 的 `:` MUST 必填；`<name|number>` MUST 为纯数字时解释为 `number`，否则解释为 `name`。

字段分隔符 `:` 与 `/` 两侧 MUST NOT 出现空白。`->` 两侧 MUST 允许任意空白字符，包括零个空白。条目整体首尾空白 MUST NOT 影响解析。分隔符 MUST NOT 计入字段值，路径自身的 `/` 属于 `path`。

匹配与取值 MUST 不区分大小写。对象简写在传递或渲染前 MUST 按字段归一化。

| 字段 | 结果 |
|---|---|
| `resource.kind`、`path`、`host` | 原样保留，包括大小写 |
| `resource.apiGroup`（提供时）、`resource.name`、`service.name`、`service.port.name` | 转为小写字符串 |
| `pathType` | 使用上述枚举的官方拼写 |
| `service.port.number` | 输出整数 |

任何不符合上述格式的条目（含缺少必填字段或分隔符、路径不以 `/` 开头、字段分隔符两侧违规空白、非法枚举或多余段）MUST 中断渲染并报错。

#### Scenario: 资源形式带 apiGroup 与 pathType

- **WHEN** 条目为 `ImplementationSpecific:/api -> example.com/HTTPBackend/main`
- **THEN** 渲染为 `path: "/api"`、`pathType: "ImplementationSpecific"`、`backend.resource.apiGroup: "example.com"`、`backend.resource.kind: "HTTPBackend"`、`backend.resource.name: "main"`

#### Scenario: 资源形式省略 apiGroup 与 pathType

- **WHEN** 条目为 `/API -> /ConfigMap/CFG`
- **THEN** 保留 `path: "/API"`，显式渲染 `pathType: "Prefix"`，`backend.resource` 仅含 `kind: "ConfigMap"` 和 `name: "cfg"`

#### Scenario: 服务形式数字端口

- **WHEN** 条目为 `Prefix:/v1 -> web:80`
- **THEN** 渲染为 `path: "/v1"`、`pathType: "Prefix"`、`backend.service.name: "web"`、`backend.service.port.number: 80`

#### Scenario: 服务形式命名端口

- **WHEN** 条目为 `/v1 -> WEB:HTTP`
- **THEN** 解析成功，`pathType` 为 `"Prefix"`，`backend.service.name: "web"`，`backend.service.port.name: "http"`

#### Scenario: 大小写不敏感与归一化

- **WHEN** 条目为 `eXaCt:/API -> EXAMPLE.COM/HTTPBackend/MAIN`，host 键为 `example.com`
- **THEN** 输出 `host: "example.com"`、`path: "/API"` 和 `pathType: "Exact"`，`backend.resource` 含 `apiGroup: "example.com"`、`kind: "HTTPBackend"` 和 `name: "main"`

#### Scenario: host 原样保留

- **WHEN** 对象形态 host 键为 `EXAMPLE.COM`
- **THEN** 聚合后的 `host` 保持为 `"EXAMPLE.COM"`，不转小写，渲染在下游 RFC1123 子域名校验处中断

#### Scenario: 箭头两侧空白

- **WHEN** 条目为 `/api   ->   web:80` 或 `/api->web:80`
- **THEN** 解析成功并渲染对应路径与后端

#### Scenario: 冒号或斜杠两侧空白

- **WHEN** 条目为 `Exact : /api -> web:80` 或 `/api -> apps / ConfigMap / cfg`
- **THEN** 渲染 MUST 中断并报错

#### Scenario: 旧关键字格式不再接受

- **WHEN** 条目为 `/api Exact resource cfg ConfigMap apps` 或 `/api service web 80`
- **THEN** 渲染 MUST 中断并报错

#### Scenario: 缺少必填分隔符或字段

- **WHEN** 条目为 `/api web:80`、`/api -> web80`、`/api -> apps/ConfigMap` 或 `-> web:80`
- **THEN** 渲染 MUST 中断并报错

#### Scenario: path 不以斜杠开头

- **WHEN** 条目为 `api -> web:80`
- **THEN** 渲染 MUST 中断并报错

#### Scenario: pathType 非法

- **WHEN** 条目为 `Regex:/api -> web:80`
- **THEN** 渲染 MUST 中断并报错

### Requirement: rules 既有形态保持

系统 MUST 保持 `rules` 的既有输入形态：MUST 继续接受原生 `IngressRule` 数组，也 MUST 继续接受以 host 为键的对象写法；仅对象写法中 string array 的元素抽象格式按新格式调整。原生数组对象的渲染行为 MUST 保持不变；对象形态的 host 值 MUST 为非空数组且元素全部为 string，否则 MUST 中断渲染并报错；对象形态输出顺序 MUST 与既有实现一致。

#### Scenario: 原生数组

- **WHEN** `rules` 为合法原生 `IngressRule` 数组
- **THEN** 渲染结果与既有行为一致

#### Scenario: 对象形态元素非字符串

- **WHEN** `rules` 对象某 host 值含非 string 元素
- **THEN** 渲染 MUST 中断并报错

#### Scenario: 对象形态空规则

- **WHEN** `rules` 为空对象或某 host 值为空数组
- **THEN** 渲染 MUST 中断并报错

### Requirement: 示例与说明同步

仓库中 `networking.ingress` 的 `rules` 简写示例与说明 MUST 同步为新格式与归一化说明，MUST NOT 残留旧 `<path> [pathType] resource|service ...` 条目写法。

#### Scenario: 示例与说明已更新

- **WHEN** 检查 `examples/Ingress.yaml` 与 `examples/README.md` 中的 `networking.ingress` rules 条目说明
- **THEN** 展示两种新格式及对应归一化规则，明确 `kind`、`path` 与 `host` 原样保留，移除旧的 rules 条目写法

## 非目标

- 不涉及 `defaultBackend` 与 `tls` 的简写格式变更，二者既有行为保持不变。
- 不调整下游 Ingress 对象结构及 `definitions.*` 模板行为。
- 不修改已归档文件（`openspec/changes/archive/`）。
