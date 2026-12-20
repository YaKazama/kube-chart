---
change-id: refactor-continue-abuse
updated_at: "2026-12-20T15:52:55Z"
---

# Gateway API 模板 `continue` 滥用与上下文赋值重构

## 目标

- 消除 `templates/extensions/gateway-api` 下通过 `continue` 静默跳过非法输入的行为，统一按「尽早报错」中断渲染。
- 清理模板中无必要的当前上下文别名赋值，仅保留嵌套作用域遮蔽 `.` 时确需的变量。

## 需求

- 覆盖 `templates/extensions/gateway-api` 下全部模板（当前 33 个文件）。
- 所有数组字段的元素统一严格校验：元素为空白字符串、空对象 `{}` 或 `null` 时一律直接 `fail`，不区分仅对象、对象或字符串简写、仅字符串数组，也不区分字段必填或可选。
- 字段必填与可选的区别继续由 `base.get` 的 `required` 标识处理：字段级缺失、`null`、显式空集合及可选集合清洗后为空按未设置舍弃或省略；必填字段缺失按既有规则中断；数组元素的非法空值始终中断。
- 抽象字符串列表遇到空段（如 `a, , b`、`(a, )`、`()` 或仅空白括号）直接 `fail` 中断，不再跳过；覆盖 `caCertificateRefs`/`subjectAltNames` 列表、`filters (...)` 组列表、TCP/TLS/UDP 规则简写的后端列表，以及 `BackendTLSPolicyValidation` 简写中的 `@()` 与 `subject ()`。
- 字符串数组的空白字符串与 `null` 元素不再静默跳过，直接 `fail`（包含 `hostnames` 与 `HTTPHeaderFilter.remove`）。
- 跳过逻辑先分析能否由 Helm/Sprig 函数承担；可以承担时移除 `continue`。经分析，`parentRefs` 重复选择器去重需保留首次出现语义，`mustUniq` 无法在显式/隐式默认字段不同时等价替代，4 处去重 `continue` 允许保留。
- 核实上下文变量别名赋值的必要性：仅当模板内部 `range` 或 `with` 遮蔽 `.` 且仍需访问外层上下文时保留 `$x := .`。经核实 19 处中 18 处可移除，仅 `gateway-api.definitions.grpcRouteFilter` 中的 `$filter := .` 需保留。
- 与 `continue` 和上下文别名无关的既有行为保持不变。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 约束

- 仅覆盖 `templates/extensions/gateway-api`。
- 不修改 `templates/base` 及其他目录模板。
- 行为变更（数组元素失败边界、空段失败及非 `continue` 的静默跳过）需在后续 spec 与实现中保持一致。

## 非目标

- 不重构与本次跳过逻辑及上下文别名无关的校验、归一化或渲染流程。
- 不调整 `base.get` 的既有必填与可选取值契约。

## 验收

- `templates/extensions/gateway-api` 中不再存在静默跳过非法数组元素（空白字符串、`{}`、`null`）或抽象字符串空段的逻辑。
- 实现完成后仅保留 4 处 `parentRefs` 去重 `continue`；其余 67 处 `continue` 已改为直接 `fail`。
- 上下文别名赋值仅保留确需的 1 处，其余 18 处移除。
- 必填与可选字段的字段级缺失/`null`/空集合行为保持既有契约，数组元素非法空值统一中断。

## 开放问题

- 无。
