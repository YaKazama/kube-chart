---
change-id: fix-apps-deployment-spec-strategy
updated_at: "2026-12-01T10:43:18Z"
---

# 修复及简化 apps.deploymentSpec 的 strategy 处理

## 目标

- 修复并简化 `apps.deploymentSpec` 的 `strategy` 处理：`type` 归一化只在 `apps.deploymentStrategy` 中执行一次。
- 字符串简写的分隔符收束为空格与逗号。
- 非法 `strategy` 输入中断渲染。

## 需求

- `strategy` 为 map 时 MUST 原样传递给 `apps.deploymentStrategy`；本层 MUST NOT 补齐或归一化 `type`，MUST NOT 丢弃 `rollingUpdate`。
- `strategy` 为 string 时 MUST 按字符串简写解析：第 1 段 `type` 必填且不能为空，第 2、3 段依次为 `maxSurge`、`maxUnavailable`。
- 字符串简写的分隔符 MUST 只接受空格与逗号（`SPLIT.SPACE_COMMA` 语义）；`:`、`/`、`|`、`*`、`^`、`@`、`#` MUST 不再接受并中断渲染。
- 字符串简写不匹配、超出 3 段或 `type` 不是 `Recreate`、`RollingUpdate`（大小写不敏感）时 MUST 中断渲染。
- `type` 的官方拼写归一化 MUST 只在 `apps.deploymentStrategy` 中执行一次；`apps.deploymentSpec` MUST NOT 重复归一化。
- `apps.deploymentStrategy` MUST 在 `type` 不为 `Recreate` 且 `rollingUpdate` 存在但不是 map 时中断渲染；该职责归本 change。
- `apps.deploymentStrategy` 返回空输出时，`apps.deploymentSpec` MUST 省略 `strategy` 字段且 MUST NOT 中断。
- `base.env` 的 `APPS.DEPLOYMENT.STRATEGY` 常量 MUST 保留，并改为 `type` 必填、分隔符仅空格与逗号。
- 字符串简写中 `maxSurge`、`maxUnavailable` 的取值校验范围（整数或百分比整数）MUST 保持不变。
- 字符串简写 MUST 保留 `""` 与 `''` 作为 `maxSurge`、`maxUnavailable` 的占位写法，用于跳过该位置。
- `maxSurge`、`maxUnavailable` 捕获值的引号剥离与折叠 MUST 在 `apps.deploymentSpec` 归一化时完成，MUST NOT 下放到 `apps.rollingUpdateDeployment`。
- `apps.rollingUpdateDeployment` 的取值处理行为 MUST NOT 因本 change 而改变。
- `type` 为 `Recreate` 时 `rollingUpdate` MUST 继续静默忽略。

## 期望输入格式

<!-- 只填写用户明确指定的本次特殊限制。 -->

## 约束

- 分隔符只保留空格与逗号。
- 归一化只执行一次。
- 非法输入尽量中断。

## 非目标

- 不新增 `strategy` 子字段或新的字符串简写形态。
- 不处理 values Schema。
- 不新增示例与用户文档。

## 已知行为变化

- map 形态不再补出 `type: RollingUpdate`，改由 Kubernetes API 默认值生效。
- 字符串简写必须提供 `type`，原“省略 type”与“`type` 为显式空字符串”的写法改为中断。
- `:`、`/`、`|`、`*`、`^`、`@`、`#` 分隔符改为中断。
- `apps.deploymentStrategy` 返回空输出时由“中断”改为“省略 `strategy`”。

## 验收

- 字符串 `RollingUpdate 1 30%` 与 `RollingUpdate,1,30%` 渲染结果一致。
- 字符串 `1 30%`、`RollingUpdate:1`、`BlueGreen`、`RollingUpdate 1 30% 5` 中断渲染。
- map `{rollingUpdate: {maxSurge: 1}}` 只渲染 `rollingUpdate`，不再补出 `type`。
- map `{rollingUpdate: "bad"}` 在 `type` 不为 `Recreate` 时中断渲染。
- map `{}` 不渲染 `strategy` 且不中断。
- 字符串 `RollingUpdate "" 30%` 与 `RollingUpdate '' 30%` 均只渲染 `type` 与 `maxUnavailable`。
- 字符串 `RollingUpdate "" ""` 只渲染 `type`，不渲染 `rollingUpdate`。

## 开放问题

<!-- 无阻塞性开放问题。 -->
