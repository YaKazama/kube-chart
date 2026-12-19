---
change-id: gateway-udp-route
updated_at: "2026-12-19T08:42:06Z"
---

# Gateway API v1.7 UDPRoute 模板与字符串简写

## 目标

为 UDPRoute 提供简洁、语义明确的配置方式，支持官方数组结构和便于 Helm 解析的字符串简写。

## 需求

- 一并创建 `gateway-api.routing.udpRoute`、`gateway-api.routing.udpRouteSpec`、`gateway-api.definitions.backendRef` 和 `gateway-api.definitions.parentReference` 四个命名模板。`gateway-api.routing.udpRoute` 向下透传 `.`。
- 数组形式遵循 [Gateway API v1.7 官方定义](https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#udproute)。
- `spec.rules` 可用一个字符串表示一条规则。省略规则名时同时省略箭头，多个后端用逗号分隔。`spec.parentRefs[]` 可逐项使用字符串。两类引用均覆盖全部字段，简写中不混用键值参数。
- 父引用和后端引用共用以下后缀规则。省略 `group` 与显式指定空组须分别保留。

| 后缀 | `kind` | `group` |
| --- | --- | --- |
| 无 | 省略 | 省略 |
| `/Kind` | `Kind` | 省略 |
| `//group` | 省略 | `group` |
| `/Kind/group` | `Kind` | `group` |
| `/Kind/` | `Kind` | 空字符串 |
| `//` | 省略 | 空字符串 |

## 期望输入格式

```text
rules         [<ruleName> -> ]<backend>[, <backend> ...]
backend       <name>[@namespace][:port][#weight][/kind][/group]
parentRefs[]  <name>[@namespace][:port][#sectionName][/kind][/group]
```

## 约束

- 命名空间从 `gateway-api` 起，逐级保留到 `.tpl` 所在目录，目录段全部小写并以点分隔，能力名保留小驼峰。`api-resources` 和 `base` 的保留命名规则不适用于本次扩展模板，资源层保留 `routing`。
- 本次 4 个命名模板均写入 `templates/extensions/gateway-api/` 目录下。
- 字段在渲染前归一化。字段的必填性、可选性及渲染顺序均以官方文档为准。
- 正则匹配不区分大小写。字段有枚举或数值范围限制时，在正则中直接表达合法枚举分支（如 `a|b`）或数值范围，便于 Helm 按捕获组取值。

## 验收

- 等价的数组与字符串输入生成字段、类型和顺序一致的 UDPRoute。具名规则的多个后端归入同一个 `backendRefs` 数组，匿名规则省略规则名。
- 父引用的 `#sectionName` 和后端的 `#weight` 分别映射到对应字段。可选字段省略时，其余字段仍能正确归位。
- 官方允许的枚举值在大小写归一化后按官方拼写输出，合法数值边界可匹配。缺少必填字段、非法枚举或越界数值时不能生成有效资源。
- 后缀 `//example.com` 与原生引用中设置 `group: example.com` 并省略 `kind` 等价。
- `/Kind` 仅输出 `kind`，`/Kind/` 同时输出 `kind` 和 `group: ""`，`//` 仅输出 `group: ""`。
