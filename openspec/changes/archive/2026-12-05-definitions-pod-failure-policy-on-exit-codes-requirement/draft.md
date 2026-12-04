---
change-id: definitions-pod-failure-policy-on-exit-codes-requirement
updated_at: "2026-12-04T15:56:30Z"
---

# definitions.podFailurePolicyOnExitCodesRequirement

## 目标

- 新增共享结构模板 `definitions.podFailurePolicyOnExitCodesRequirement`，渲染 Kubernetes `PodFailurePolicyOnExitCodesRequirement` 字段片段。

## 需求

- containerName 可选，非空时渲染；校验参照 `containers[].name`。
- operator 必填，取值限于官方枚举：`In`、`NotIn`；大小写不敏感归一化为官方拼写。
- values 必填，元素只能是数字，接受纯数字字符串，沿用 `base.int.positive`。
- values 不接受小数、负数、带符号写法与空值；由公共模板处理。
- values 元素为 0 的拒绝范围：仅 `In` 拒绝 0，`NotIn` 允许 0。
- values 必须严格递增，同时覆盖「有序」与「不重复」。
- values 接受 1 - 255 个元素。
- 按官方字段顺序渲染：`containerName` → `operator` → `values`。

## 期望输入格式

- 上下文：原生 map。

## 约束

- values 的「非零」与「严格递增」在公共模板中没有现成能力，需新增公共能力实现，本 change 因此扩大写入边界到 `templates/base/`。
- 其余 values 约束复用现有 `base.int.positive`，不重复实现类型判定与小数、负数、带符号、空值拒绝。
- containerName 复用 `base.rfc` 的 `1123` 模式。
- 失败消息前缀按归属划分：本模板产生的失败使用自身前缀，委托公共模板产生的失败保留公共模板前缀。

## 非目标

- 不实现 `definitions.podFailurePolicyRule` 与 `definitions.podFailurePolicy` 的改动；本次只补齐本结构。
- 不校验 values 元素的上限溢出以外的业务语义，例如退出码在容器运行时的实际含义。

## 验收

- 渲染结果字段顺序为 `containerName`、`operator`、`values`，containerName 未提供时不输出。
- operator 缺失或不在枚举内时中断渲染；大小写混写归一化为 `In`、`NotIn`。
- values 缺失、不是数组、不是数字、为小数、为负数、带符号、为空、为空数组或超过 255 个元素时中断渲染。
- `In` 下 values 含 0 时中断渲染；`NotIn` 下 values 含 0 时渲染成功。
- values 不严格递增时中断渲染，包括元素重复与降序。
- containerName 不符合 RFC1123 或超过 63 字符时中断渲染。

## 开放问题

- 无。
