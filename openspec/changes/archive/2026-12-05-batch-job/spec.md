---
updated_at: "2026-12-05T08:36:40Z"
---

# batch.job 规格

## Purpose

为 Chart 增加渲染 Kubernetes `batch/v1` `Job` 顶层资源的能力。

## ADDED Requirements

### Requirement: 渲染 batch/v1 Job 顶层资源

系统 MUST 通过 `batch.job` 命名模板渲染单个 `batch/v1` `Job` 顶层资源。输出 MUST 依次包含 `apiVersion`、`kind`、`metadata`、`spec`；`apiVersion` MUST 为 `batch/v1`，`kind` MUST 为 `Job`。`metadata` 与 `spec` MUST 非空，且 MUST NOT 输出 `status`。`spec` 字段 MUST 按 Kubernetes API 字段顺序渲染，并沿用 `batch.jobSpec` 与 Job 身份的既有契约；输入 MUST 提供 `name` 或 `generateName`，以及生成非空 `spec.template` 所需的必填 `containers`。

#### Scenario: 最小有效输入

- **WHEN** 调用方以可写 map 传入 `name` 或 `generateName`，以及包含必填 `containers` 的 Pod 字段
- **THEN** 输出依次包含 `apiVersion: "batch/v1"`、`kind: "Job"`、非空 `metadata`、非空 `spec`，且不包含 `status`

#### Scenario: 扩展 JobSpec 字段

- **WHEN** 输入同时包含 `completions`、`parallelism`、`backoffLimit`、`ttlSecondsAfterFinished`、`suspend` 等字段，并额外提供 `status`
- **THEN** 这些字段在 `spec` 中按 Kubernetes API 字段顺序渲染，`metadata` 与顶层字段顺序不变，且 `status` 不进入输出

#### Scenario: Job 身份的 Pod 模板默认值

- **WHEN** 输入未提供 `restartPolicy`
- **THEN** 输出中的 `spec.template.spec.restartPolicy` 为 `Never`，且只接受 Job 身份允许的 `Never` 与 `OnFailure`

#### Scenario: metadata 为空

- **WHEN** 输入既无 `name` 也无 `generateName`，或 `metadata` 渲染结果为空
- **THEN** 渲染 MUST 以明确错误中止，不输出 Job 资源

#### Scenario: spec 为空

- **WHEN** 输入缺少必填 `containers` 或其他导致 `spec.template` 为空的内容，或 `spec` 渲染结果为空
- **THEN** 渲染 MUST 以明确错误中止，不输出 Job 资源

## 非目标

- 不渲染 `status`。
- 不修改 `batch.jobSpec`、`definitions.objectMeta` 或其他现有模板的可观察行为。
- 不承担父 Chart 的资源编排、Hooks 或多资源组合。
