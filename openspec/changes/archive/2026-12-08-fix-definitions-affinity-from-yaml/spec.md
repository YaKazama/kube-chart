---
updated_at: "2026-12-08T12:43:31Z"
---

# 修复 definitions affinity 的错误 fromYaml 用法规格

## NO SPEC DELTA

- 受影响能力：`definitions.affinity` 对 `nodeAffinity`、`podAffinity`、`podAntiAffinity` 三处输入的取值与解析。
- 理由：本 change 只修正 `fromYaml` 的内部使用方式，不改变输入、输出、默认值、字段结构或失败边界；现有合法配置的渲染结果保持一致。
- 保持不变的失败边界：非 map 输入仍失败为 `[definitions.affinity] <字段>: must be map type`；字段缺失或为空时仍不输出该字段。

## 非目标

- 不改变 affinity 的 values 形态、字段结构与 `*Alias` 识别行为。
- 不修改 `definitions.nodeAffinity`、`definitions.podAffinity`、`definitions.podAntiAffinity` 子模板的行为。
