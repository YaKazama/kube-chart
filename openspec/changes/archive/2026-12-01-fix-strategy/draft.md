---
change-id: fix-strategy
updated_at: "2026-12-01T11:26:00Z"
---

# 修复更新策略校验

## 目标

- 阻止渲染出 `maxSurge` 与 `maxUnavailable` 同时为 0 的策略，避免工作负载无法滚动更新。
- 把当前“两者同时为 0 时省略两个字段”的处理改为中断报错。

## 需求

- `DaemonSetSpec` 下的 `updateStrategy`、`DeploymentSpec` 下的 `strategy`，在孙模板中校验 `maxSurge` 与 `maxUnavailable`。
- 二者同时按数值等价于 0 时中断渲染并报错，包含 `0`、`00`、`0%`、`00%` 等写法。
- 错误信息由各自的孙模板持有和维护，互不共用。

## 期望输入格式

## 约束

- 校验只落在负责 `DaemonSetSpec.updateStrategy` 与 `DeploymentSpec.strategy` 的孙模板中。

## 非目标

不处理 `maxSurge`、`maxUnavailable` 之外的其他策略校验。

## 验收

- `maxSurge` 与 `maxUnavailable` 同时等价于 0 时，渲染中断并给出明确错误。
- Deployment 与 DaemonSet 的错误信息分别由各自孙模板产生，来源可区分。
- 仅其中之一为 0、两者均缺失或两者均不为 0 时，渲染结果与当前一致。

## 开放问题

- 无。
