---
updated_at: "2026-12-18T18:27:22Z"
---

# 统一 Ingress 后端简写规格

## MODIFIED Requirements

### Requirement: 两个入口的后端简写

`defaultBackend` 字符串和 `rules` 对象简写中 `->` 右侧的字符串 MUST 接受相同的两种后端格式。相同的后端简写 MUST 在 `defaultBackend` 和对应路径的 `backend` 位置生成字段、值及类型一致的对象。每个对象只含 `resource` 或 `service` 其中一项。

| 输入格式 | 输出 |
|---|---|
| `[apiGroup]/<kind>/<name>` | `resource.kind` 保留原始拼写，`resource.name` 和提供的 `resource.apiGroup` 转小写。省略组名时保留前导斜杠，输出省略 `apiGroup` |
| `<name>:<name\|number>` | `service.name` 转小写。纯数字端口输出为整数 `port.number`，其他端口按命名端口处理，输出小写字符串 `port.name` |

下列场景均将同一后端分别放在 `defaultBackend` 和 `rules` 的箭头右侧。

#### Scenario: 核心组资源

- **WHEN** 后端为 `/ConfigMap/CFG`
- **THEN** 两处均输出 `{resource: {kind: ConfigMap, name: cfg}}`，不含 `apiGroup`

#### Scenario: 指定 API 组的资源

- **WHEN** 后端为 `EXAMPLE.COM/HTTPBackend/MAIN`
- **THEN** 两处均输出 `{resource: {apiGroup: example.com, kind: HTTPBackend, name: main}}`

#### Scenario: 数字端口

- **WHEN** 后端为 `WEB:80`
- **THEN** 两处均输出 `{service: {name: web, port: {number: 80}}}`，端口值为整数

#### Scenario: 命名端口

- **WHEN** 后端为 `WEB:HTTP`
- **THEN** 两处均输出 `{service: {name: web, port: {name: http}}}`

### Requirement: 字符串匹配与失败边界

系统 MUST 忽略字符串首尾空白并匹配完整输入。后端内的 `/` 和 `:` 紧邻字段。缺少必填段、分隔符错误、内部空白、多余段、旧的空白或逗号分隔简写及非法输入类型均 MUST 中断渲染并报错。`defaultBackend` 字符串 MUST 拒绝前导路径、路径类型或箭头。

#### Scenario: 首尾空白和紧凑写法

- **WHEN** `defaultBackend` 为 `"  WEB:80  "`，同一配置的规则条目为 `"/api->WEB:80"`
- **THEN** 两处后端与 `WEB:80` 的输出相同

#### Scenario: 移除旧关键字写法

- **WHEN** `defaultBackend` 为 `resource cfg ConfigMap`、`service web 80`、`service,web,http` 或 `resource,cfg,ConfigMap`
- **THEN** 渲染失败

#### Scenario: 默认后端混入路径规则

- **WHEN** `defaultBackend` 为 `/api -> web:80`、`Exact:/api->web:80`、`/api web:80` 或 `->web:80`
- **THEN** 渲染失败

#### Scenario: 后端字段不完整或多余

- **WHEN** 任一入口的后端为空白、`ConfigMap/cfg`、`//cfg`、`/ConfigMap/`、`web:`、`:80`、`web:80:90` 或 `group/Kind/name/extra`
- **THEN** 渲染失败

#### Scenario: 分隔符周围有空白

- **WHEN** 任一入口的后端为 `web :80`、`web: 80`、`example.com /Kind/name` 或 `/Kind/ name`
- **THEN** 渲染失败

#### Scenario: 输入类型错误

- **WHEN** `defaultBackend` 为非空数组，或 `rules` 对象在 host 下的数组含非字符串条目
- **THEN** 渲染失败

### Requirement: 保留现有输入形态和路径行为

系统 MUST 保持 `defaultBackend` 原生对象与 `rules` 原生数组的既有渲染行为。规则简写中的路径必须以 `/` 开头，条目 MUST 保持 `[pathType:]<path> -> <后端>` 的输入形式，保留 `host` 与 `path` 的大小写，允许箭头两侧有任意空白。显式 `pathType` 按大小写不敏感的方式归一为 `Exact`、`Prefix` 或 `ImplementationSpecific`，省略时显式输出 `Prefix`。

#### Scenario: 原生输入

- **WHEN** 提供合法的原生默认后端对象和原生规则数组
- **THEN** 两者沿用原有结构渲染，不应用字符串简写的大小写转换

#### Scenario: 同一主机的多条路径

- **WHEN** `example.com` 下有 `eXaCt:/API -> WEB:HTTP` 和 `/Static->/ConfigMap/CFG`
- **THEN** 保留该 host 和两个路径的拼写，路径类型依次为 `Exact`、`Prefix`，各自的后端符合上述简写规则

#### Scenario: 路径规则仍需合法

- **WHEN** 条目缺少箭头、路径不以 `/` 开头或使用非法路径类型，或 host 为不符合既有校验的 `EXAMPLE.COM`
- **THEN** 渲染失败，不自动把 host 转成小写

## 非目标

- 不改变 `defaultBackend` 原生对象、`rules` 原生数组或既有路径简写的行为。
- 不改变 `tls` 简写、下游对象结构或既有后端字段校验。
