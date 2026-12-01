---
change-id: fix-min-ready-seconds
updated_at: "2026-12-01T15:00:24Z"
---

# fix-min-ready-seconds

## 目标

- 让 `apps.deploymentSpec`、`apps.daemonSetSpec`、`apps.statefulSetSpec`、`apps.replicaSetSpec` 中的 `minReadySeconds` 在显式传入 0 时渲染 `minReadySeconds: 0`，不再按 0 值省略。

## 需求

- 四个 spec 模板中，原生整数 0 与整数字符串 `"0"` 均视为显式 0，必须渲染为 `minReadySeconds: 0`。
- 字段缺失或为空时仍不渲染，由 Kubernetes API 默认值生效。
- 正整数渲染行为保持不变。
- 字段类型与范围校验保持不变：接受整数或整数字符串，范围 `[0, 2147483647]`；负值、小数、越界与其他类型仍中断。

## 期望输入格式

- `minReadySeconds`：整数或整数字符串；显式 `0` 渲染，缺失不渲染。

## 约束

- 只调整四个 `minReadySeconds` 字段的 0 值生效条件，不改变取值、类型校验与渲染模板。
- 不改变 Deployment / DaemonSet / StatefulSet / ReplicaSet 的其他字段行为。

## 非目标

- 不改变缺失、空值、负值、小数与越界输入的现有处理。

## 验收

- `apps.deployment`、`apps.daemonSet`、`apps.statefulSet`、`apps.replicaSet` 在 `minReadySeconds: 0` 与 `"0"` 时均输出 `minReadySeconds: 0`。
- 四个资源在 `minReadySeconds` 缺失时均不输出该字段。
- 正值、负值、越界与其他非法类型的现有行为不变。

## 开放问题

- 无。
