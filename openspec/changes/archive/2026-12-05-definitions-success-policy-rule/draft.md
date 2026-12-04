---
change-id: definitions-success-policy-rule
updated_at: "2026-12-04T17:34:19Z"
---

# definitions.successPolicyRule

## 目标

- 新增共享结构模板 `definitions.successPolicyRule`，渲染 Kubernetes `SuccessPolicyRule` 字段片段，补齐 `definitions.successPolicy` 已引用但尚未实现的子模板。

## 需求

- 上下文为原生 map，不是 YAML 字符串；不解析字符串简写。
- 按 Kubernetes v1.36 官方字段表顺序渲染：`succeededCount` 在前，`succeededIndexes` 在后。
- `succeededCount` 与 `succeededIndexes` 均为可选字段；缺失或为 `null` 时不渲染该字段。
- `succeededCount` 接受原生整数、整数值浮点、纯十进制整数字符串与仅含首尾空白的整数字符串。
- `succeededCount` 已提供但为空或只含空白时不渲染该字段。
- 未提供或取值无效的字段不出现在输出中。
- `succeededCount` 以 integer 输出；`succeededIndexes` 以带引号字符串输出，避免 `0` 等文本被解析为 YAML 整数。
- 不规范化 `succeededIndexes` 文本，输出保持 YAML 解码后的原始内容。
- `succeededCount` 必须大于 0；等于 0、负数、小数或其他非法类型时中断渲染，失败消息由委托的整数校验能力产生。
- `succeededIndexes` 已提供但为空字符串或只含空白时按未提供处理，不渲染该字段。
- `succeededIndexes` 不是字符串标量时由标量解码能力中断，并保留其自身前缀。
- `succeededIndexes` 轻量格式校验，不合法时中断渲染并指出 `succeededIndexes`：
  - 不能包含任何内部空白字符，例如 `0, 2-4` 中断。
  - 只能由非负整数、连字符 `-` 和逗号 `,` 组成，例如 `0,2-4`。
  - 使用 `a-b` 区间时必须满足 `a <= b`，例如 `5-2` 中断。
- 由 `succeededIndexes` 解析出的每个索引必须小于 `.spec.completions`，例如 `completions: 3` 时索引最大为 2。
- `spec.completions` 未设置时按默认值 1 处理，此时唯一合法索引为 0。
- 同时提供 `succeededCount` 与 `succeededIndexes` 时，`succeededCount` 不能大于 `succeededIndexes` 解析出的有效索引总数；重叠区间按去重后的集合大小计算，例如 `0-2,1-3` 的有效索引总数为 4。
- 两个字段均缺失时按官方要求中断渲染。
- 校验顺序固定为：先校验 `succeededCount` 自身取值，再校验 `succeededIndexes` 格式与索引上界，最后做跨字段数量比较；同时存在多个非法项时按该顺序报出第一个失败。
- 除 `succeededCount`、`succeededIndexes`、`completions` 及其同级别名以外的入参键静默忽略，不导致中断。
- 同级 `succeededCountAlias`、`succeededIndexesAlias`、`completionsAlias` 按取值能力的默认识别规则生效。
- 本模板自身产生的失败中断渲染并指出字段路径；委托公共模板产生的失败保留其自身前缀。

## 期望输入格式

- 上下文：原生 map。

## 约束

- 不新增或修改 `base.*` 基础模板。
- 已授权扩大写入范围：可修改 `templates/api-resources/Batch/_JobSpec.tpl` 与 `templates/api-resources/Definitions/_SuccessPolicy.tpl`，以便把 `completions` 逐层传入本模板；不得改动这两个文件的无关字段或行为。
- `completions` 由 `batch.jobSpec` 取得并逐层传递，本模板通过上下文读取该值；该键与 `succeededCount`、`succeededIndexes` 一样不输出。
- 行为与失败边界对齐同域 `definitions.podFailurePolicyOnPodConditionsPattern`：本模板主动产生的失败消息使用 `[definitions.successPolicyRule]` 前缀并携带字段路径。

## 非目标

- 不校验 `succeededIndexes` 与 `.spec.completions` 之外作业字段的语义关系。
- 不实现 Job 级别的 `successPolicy` 结构或 `successPolicyRule` 之外的字段。
- 不把 `succeededIndexes` 的区间展开后重新输出。

## 验收

- 只提供 `succeededCount` 时渲染成功，输出只含该字段。
- 只提供 `succeededIndexes` 时渲染成功，输出只含该字段。
- 两个字段均提供且满足全部约束时，输出顺序为 `succeededCount`、`succeededIndexes`。
- `succeededCount` 为 0 时中断渲染。
- `succeededCount` 为原生整数、`3.0` 或 `" 3 "` 时渲染成功并输出 integer。
- `succeededIndexes` 为非空值但含空格、含非法字符、或出现 `a > b` 的区间时中断渲染并指出 `succeededIndexes`。
- `succeededIndexes` 为 `""` 或只含空白时按未提供处理。
- `succeededIndexes` 解析出的索引不小于 `completions` 时中断渲染并指出 `succeededIndexes`。- `completions` 未设置时按 1 处理：索引为 0 渲染成功，索引为 1 中断渲染。
- `succeededCount` 与 `succeededIndexes` 均缺失或均为空时中断渲染。
- `succeededCount` 与 `succeededIndexes` 同时非法时，失败消息指向校验顺序中的第一个字段。
- 输出不含 `successPolicy`、`rules` 父级键、`apiVersion`、`kind` 或 `completions`。
- 上下文额外提供 `foo` 时不中断，输出不含 `foo`。

## 开放问题

- 无。
