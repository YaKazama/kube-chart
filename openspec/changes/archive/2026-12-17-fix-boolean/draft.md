---
change-id: fix-boolean
updated_at: "2026-12-17T03:32:00Z"
---

# 修正 boolean 类型检查与显式 false 渲染

## 目标

- 解决 boolean 类型检查不一致的问题，统一显式 `false` 的渲染行为。
- 显式 `false` 在最终 YAML 中渲染，不再被隐式处理省略或改写。

## 需求

- 适用范围为 `templates/` 下所有模板。
- values.yaml 或上下文中显式定义 `false` 时，最终 YAML 的相应字段渲染为 `false`，不采用隐式处理。
- 所有 boolean 字段的类型检查统一为大小写不敏感，最终渲染归一化为全小写 `true`/`false`。
- `null`、空字符串与仅空白字符串仍视为未设置并省略字段。
- 所有 boolean 字段统一遵循 `为空时不渲染、显式 false 渲染`，字段缺失时同样不渲染，不保留任何缺失默认特例（含 `paused`）。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 约束

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 非目标

- 不处理 values/schema 中的 boolean 校验，schema 暂不处理。

## 验收

- `templates/` 下所有模板的 boolean 类型检查大小写不敏感，并统一输出小写 `true`/`false`。
- 显式 `false`（原生 bool 或大小写变体字符串）在最终 YAML 中渲染为 `false`，不再被跳过。
- `null`、空字符串与仅空白字符串仍视为未设置并省略；所有 boolean 字段缺失时同样不渲染，无缺失默认特例。

## 开放问题

- 无。
