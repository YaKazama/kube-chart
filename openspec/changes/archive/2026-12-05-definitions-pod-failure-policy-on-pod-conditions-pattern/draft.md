---
change-id: definitions-pod-failure-policy-on-pod-conditions-pattern
updated_at: "2026-12-04T16:35:17Z"
---

# definitions.podFailurePolicyOnPodConditionsPattern

## 目标

- 新增共享结构模板 `definitions.podFailurePolicyOnPodConditionsPattern`，渲染 Kubernetes `PodFailurePolicyOnPodConditionsPattern` 字段片段，填补 `definitions.podFailurePolicyRule` 已引用但尚未实现的子模板。

## 需求

- 字段按 Kubernetes v1.36 官方字段表顺序渲染：`status` 在前，`type` 在后。
- `type` 必填，以带引号字符串渲染；缺失、`null`、空字符串或只含空白时中断渲染。
- `type` 按 YAML 标量语义解码并去除首尾空白后做语法校验，格式为可选的 `[前缀/]名称`：
  - 名称段必填，最长 63 个字符，必须以字母或数字开头和结尾，中间只允许字母、数字、`-`、`_`、`.`。
  - 前缀段可选；存在时必须是合法 DNS 子域名（仅小写字母、数字、`-`、`.`，每段 1-63 个字符，总长不超过 253 个字符）。
  - 语法不符合时中断渲染。
- `type` 只做语法校验，不校验是否为已知 Pod condition 类型。
- `status` 可选；键缺失时省略该字段。
- `status` 键存在但值为 `null`、空字符串或只含空白时中断渲染。
- `status` 非空时严格大小写敏感，仅接受 `True`、`False`、`Unknown`；大小写不符或不在集合内时中断渲染并给出合法范围。
- `status` 非空时以带引号字符串渲染。

## 期望输入格式

- 上下文：原生 map。

## 约束

- 单一结构、字段少，不引入新的公共能力。
- `type` 语法校验复用现有 `base.labelKey`；已核对其名称段、前缀段与长度规则和给定正则完全等价。
- `status` 明确不经过 `base.string.enum` 大小写不敏感归一化，是本次对枚举默认归一化要求的例外。

## 非目标

- 不实现 `definitions.podFailurePolicyRule` 的改动。
- 不注入 `status` 的 `True` 缺省值；该缺省由 Kubernetes API server 负责。

## 验收

- `type` 有效、`status` 缺失时渲染成功，输出只含 `type`。
- `type` 缺失、为 `null`、为空或只含空白时中断渲染。
- `type` 名称段超过 63 个字符、首尾不是字母或数字、含非法字符，或前缀不合法、超过 253 个字符时中断渲染。
- `status` 键存在且值为 `null`、空或只含空白时中断渲染。
- `status` 不在 `True`、`False`、`Unknown` 内（含大小写不符）时中断渲染。
- 输出字段顺序为 `status`、`type`，与官方字段表一致。
- 输出值均为带引号字符串。
- 输出不含父级键、`apiVersion` 或 `kind`。

## 开放问题

- 无。
