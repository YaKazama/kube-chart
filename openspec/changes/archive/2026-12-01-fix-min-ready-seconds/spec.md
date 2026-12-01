---
updated_at: "2026-12-01T15:06:47Z"
---

# fix-min-ready-seconds规格

## Purpose

统一 Deployment、DaemonSet、StatefulSet 与 ReplicaSet 的 `minReadySeconds` 显式 0 值渲染行为。

## ADDED Requirements

### Requirement: minReadySeconds 显式 0 渲染

系统 MUST 在 `apps.deploymentSpec`、`apps.daemonSetSpec`、`apps.statefulSetSpec`、`apps.replicaSetSpec` 中，当 `minReadySeconds` 以原生整数 0 或整数字符串 `"0"` 显式提供时渲染 `minReadySeconds: 0`；缺失或为空时不渲染该字段。

#### Scenario: 原生整数 0

- **WHEN** `minReadySeconds` 为 0
- **THEN** 输出 `minReadySeconds: 0`

#### Scenario: 整数字符串 0

- **WHEN** `minReadySeconds` 为 `"0"`
- **THEN** 输出 `minReadySeconds: 0`

#### Scenario: 缺失或为空

- **WHEN** `minReadySeconds` 缺失或为空
- **THEN** 不输出 `minReadySeconds`

### Requirement: 既有类型与范围校验保持

系统 MUST 保持 `minReadySeconds` 的整数语义与 `[0, 2147483647]` 范围：正整数正常输出，负值、小数、越界与非整数类型中断。

#### Scenario: 正整数

- **WHEN** `minReadySeconds` 为 30
- **THEN** 输出 `minReadySeconds: 30`

#### Scenario: 负值

- **WHEN** `minReadySeconds` 为 -1
- **THEN** 渲染中断，错误信息包含模板名与合法范围

#### Scenario: 越界

- **WHEN** `minReadySeconds` 为 `2147483648` 或 `"2147483648"`
- **THEN** 渲染中断，错误信息为整数类型或范围错误

#### Scenario: 非整数

- **WHEN** `minReadySeconds` 为 `abc`
- **THEN** 渲染中断并给出整数类型错误

## 非目标

- 不改变 `minReadySeconds` 缺失、空值、负值、小数、越界与其他类型的现有处理。
- 不改变四个 spec 模板的其他字段行为。
