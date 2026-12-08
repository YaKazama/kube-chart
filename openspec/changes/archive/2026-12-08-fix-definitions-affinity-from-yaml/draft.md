---
change-id: fix-definitions-affinity-from-yaml
updated_at: "2026-12-08T12:42:15Z"
---

# 修复 definitions affinity 的错误 fromYaml 用法

## 目标

- 修正 [`templates/api-resources/Definitions/_Affinity.tpl`](../../../templates/api-resources/Definitions/_Affinity.tpl) 第 28、46、64 行 `fromYaml` 的错误使用方式，改为取值后直接处理。

## 需求

- 涉及位置为 `_Affinity.tpl` 第 28、46、64 行（`nodeAffinity`、`podAffinity`、`podAntiAffinity` 三处 `fromYaml`）。
- 三处均改为 `base.get` 取值后直接处理，不再先落到原始字符串中间变量再单独解析。
- 保持兼容：现有合法输入的渲染结果和失败行为不变。
- 修改范围限定为 affinity 相关代码。
- 具体写法为 `include "base.get" (list . "<字段>") | fromYaml`，移除现有 `| trim` 和 `if $_xxxRaw` 原始字符串预检。
- 保留 `base.isFromYamlError` 失败检查和非空判断，失败信息沿用 `must be map type`。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 约束

- 遵循项目 Helm 与 Kubernetes 最佳实践，仅使用 Helm、Go Template、Sprig 与 Helm 特有函数。
- 遵循 [`openspec/references/core-capabilities.md`](../../../openspec/references/core-capabilities.md) 的 YAML 解析保护：`fromYaml` 成功即保证 map，不得在解析前重复检查原始字符串。
- 现有 values 形态与 `*Alias` 识别行为保持不变。

## 非目标

- 不修改 `definitions.nodeAffinity`、`definitions.podAffinity`、`definitions.podAntiAffinity` 子模板。
- 不修改 affinity 以外的 definitions 或其他模板。
- 不改变 affinity 的字段结构与取值语义。

## 验收

- `_Affinity.tpl` 三处 `base.get` 结果直接经 `fromYaml` 处理，第 28、46、64 行不再存在原始字符串中间变量或解析前预检。
- 现有合法 affinity 配置的渲染结果与修改前一致。
- 非 map 输入仍以 `must be map type` 失败；字段缺失或为空时仍不输出该字段。

## 开放问题

<!-- 当前无阻塞性开放问题。 -->
