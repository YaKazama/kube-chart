---
change-id: apps-daemon-set-spec
updated_at: "2026-12-01T11:15:29Z"
---

# DaemonSet spec 字段补全

## 目标

- 使 `apps.daemonSetSpec` 完整渲染 Kubernetes `apps/v1` DaemonSetSpec 的官方字段，补齐当前仅支持 selector 与 template 的实现。

## 需求

- 上下文为原生 map，由父模板 `apps.daemonSet` 直接透传，模板不改变入参形态。
- 字段按官方定义与顺序处理：minReadySeconds、revisionHistoryLimit、selector、template、updateStrategy。
- `minReadySeconds`、`revisionHistoryLimit` 为可选整数：允许显式 `0` 并渲染 0；负数或非法值中断报错。
- `minReadySeconds`、`revisionHistoryLimit` 接受既有整数字段上界约定：`values.yaml` 来源的浮点整数上限为 `999999`，`1000000` 及以上中断；模板内原生整数上限为 `2147483647`，超过时中断。
- `selector` 必填，复用 `definitions.labelSelector`，保留现有基础标签合并行为。
- `template` 必填，复用 `core.podTemplateSpec`；其余字段可选。
- `updateStrategy` 接受原生 map 或 string 抽象正则表达式，行为参考 `apps.deploymentSpec` 的 `strategy` 及其子模板/孙模板。
- `updateStrategy` 字符串简写为 `<type>[ maxSurge][ maxUnavailable]`。
- `updateStrategy` 字符串简写沿用 deployment 的分隔规则：位置值之间为一个或多个空白或逗号，分隔符不可省略；`""` 与 `''` 作为跳过该位置的占位写法；段数超过 3 或不匹配时中断。
- `updateStrategy` 的 type 按官方枚举 `RollingUpdate`、`OnDelete` 大小写不敏感归一化与校验；type 为空时不输出 type 字段，由 Kubernetes API 采用默认值 `RollingUpdate`。
- `updateStrategy` 为 `OnDelete` 时静默忽略 `rollingUpdate`，不校验其类型与内容。
- `rollingUpdate` 的 `maxSurge` 按非负整数或无上限百分比处理，`maxUnavailable` 按非负整数或 `0%` 至 `100%` 百分比处理；两者同时为 0 时省略整个 `rollingUpdate`，由 API 默认值生效。
- 允许在本 change 一并创建并处理子模板 `definitions.daemonSetUpdateStrategy` 与 `apps.rollingUpdateDaemonSet`。

## 期望输入格式

- `updateStrategy` 字符串简写：`<type>[ maxSurge][ maxUnavailable]`，位置值之间为一个或多个空白或逗号，`""` 与 `''` 表示跳过该位置。

## 约束

- 渲染与错误处理风格对齐 `apps.deploymentSpec` 的 `strategy`、`apps.deploymentStrategy` 与 `apps.rollingUpdateDeployment`。
- 现有 selector 基础标签合并与 template 必填校验保持不变。
- 子模板命名由用户指定为 `definitions.daemonSetUpdateStrategy` 与 `apps.rollingUpdateDaemonSet`，不因 `Definitions` 复用性规则改名。
- `minReadySeconds`、`revisionHistoryLimit` 沿用项目整数字段约定：接受整数或纯整数字符串，按 int32 上限 2147483647 校验。
- 不修改 `apps.deploymentSpec`、`apps.deploymentStrategy`、`apps.rollingUpdateDeployment` 的既有行为。

## 非目标

- 不修改 `apps.daemonSet` 的 metadata/spec 委派结构。
- 不处理 DaemonSet 的 status 或其他资源类型。
- 不处理 values Schema，不新增示例与用户文档。

## 验收

- 仅提供 selector 与 template 时渲染出不含其他字段的 spec。
- `minReadySeconds: 0` 与 `revisionHistoryLimit: 0` 均显式渲染为 0。
- 上述两个字段为负数、非整数或其他非法值时中断并给出字段级错误。
- `updateStrategy` 以 map 传入时可渲染 type 与 rollingUpdate。
- `updateStrategy` 以符合语法的 string 传入时可捕获并归一化 type、maxSurge、maxUnavailable。
- `updateStrategy` 字符串不符合语法时中断并给出字段级错误。
- `updateStrategy` 字符串 `RollingUpdate "" ""` 只渲染 type；`OnDelete 1` 只渲染 `type: OnDelete`。
- `updateStrategy` 的 `maxSurge: 0` 与 `maxUnavailable: 0` 同时出现时省略 `rollingUpdate`。
- `values.yaml` 来源的 `minReadySeconds: 999999` 渲染原值，`1000000` 中断；模板内原生整数 `2147483647` 渲染原值。

## 开放问题

- 无
