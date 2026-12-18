---
change-id: perf-ingress-rules
updated_at: "2026-12-18T18:07:42Z"
---

# 重构 Ingress rules 字符串简写

## 目标

- 更换 `networking.ingress` 中 rules 的 string array 写法，把原有抽象正则改为以下对象写法，并同步替换原有正则与实现。

## 需求

- `rules` 的格式与已有实现一致：接受原生 `IngressRule` array，也接受以 host 为键的对象写法（host 值为 string array）；仅替换 string array 中的条目抽象格式，条目格式为：

```yaml
rules: # 对象写法（用 host 作为键，替换整个 rules 数组）
  <host>:
    - `[pathType:]<path> -> [apiGroup]/<kind>/<name>` # 替换 `<path> [pathType] resource <name> <kind> [apiGroup]`
    - `[pathType:]<path> -> <name:><name|number>` # 替换 `<path> [pathType] service <name> <name|number>`
```

- `->` 替代固定介定词 `resource` 和 `service`。
- 正则取值时，`:`、`/`、`->` 不参与取值。
- 资源形式省略 `apiGroup` 时使用 `/kind/name`；`<name:>` 的 `:` 必填；条目内 `:`、`/` 两侧不允许空白；`->` 两侧允许任意空白字符。
- examples 中的示例 YAML 与说明一并更新为新写法及下列归一化规则。

### 对象简写的归一化

正则匹配和取值不区分大小写。向下传递或渲染前按字段处理，原生数组沿用原有行为。

| 字段 | 处理规则 |
|---|---|
| `apiGroup` | 提供时转小写。省略时不输出该字段，表示核心 API 组。 |
| `kind` | 原样保留资源类型的拼写和大小写。 |
| `resource.name`、`service.name`、`service.port.name` | 转小写。数字端口保持数字语义。 |
| `pathType` | 按枚举归一为 `Exact`、`Prefix` 或 `ImplementationSpecific`。省略时显式渲染 `Prefix`。 |
| `path`、`host` | 原样保留，包括大小写。 |

## 期望输入格式

- 见上文对象写法与两条条目格式。

## 约束

- `rules` 仍接受原生 `IngressRule` array 与以 host 为键的对象写法；仅替换 string array 中条目的抽象格式。
- `->` 替代原 `resource`、`service` 关键字。
- 正则取值时 `:`、`/`、`->` 仅作分隔，不参与捕获取值。
- 省略 `apiGroup` 使用 `/kind/name`；`:` 必填；`:`、`/` 两侧不允许空白；`->` 两侧允许任意空白。

## 非目标

- 本次不涉及 rules 之外字段（如 defaultBackend、tls）的简写格式变更。
- 本次不调整下游 Ingress 对象结构。
- 不修改已归档文件（`openspec/changes/archive/`）。

## 验收

- `networking.ingress` 的 rules 保持现有原生数组与 host 对象形态，并支持新的条目写法解析并渲染出合法 IngressRule。
- 原 `<path> [pathType] resource|service ...` 写法被新写法替换，正则常量与相关文档同步更新。
- `eXaCt:/API -> EXAMPLE.COM/HTTPBackend/MAIN` 渲染为 `pathType: Exact`、`path: /API`、`apiGroup: example.com`、`kind: HTTPBackend`、`name: main`。
- `/API -> /ConfigMap/CFG` 保留 `/API` 和 `ConfigMap`，输出 `name: cfg` 与 `pathType: Prefix`，省略 `apiGroup`。
- examples 中的示例 YAML 与说明符合上述归一化规则。

## 开放问题

无
