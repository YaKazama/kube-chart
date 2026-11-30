---
updated_at: "2026-11-30T09:57:24Z"
---

# 收束 container 与 securityContext struct 逻辑同构规格

## NO SPEC DELTA

本 change 只抽取 `definitions.container`、`definitions.securityContext` 与 `definitions.podSecurityContext` 中委托结构字段的重复数据处理，不改变任何用户可见行为。

受影响能力：

- `definitions.container`：`lifecycle`、`livenessProbe`、`readinessProbe`、`resources`、`startupProbe` 的原始输出解析、空 map 跳过、`extra` 合并（注入值优先）、子模板委托、非空输出与失败消息保持不变。
- `definitions.securityContext`：`appArmorProfile`、`capabilities`、`seLinuxOptions`、`seccompProfile`、`windowsOptions` 的原始输出解析、空 map 跳过、子模板委托、非空输出与失败消息保持不变。
- `definitions.podSecurityContext`：`appArmorProfile`、`seLinuxOptions`、`seccompProfile`、`windowsOptions` 的原始输出解析、空 map 跳过、子模板委托、非空输出与失败消息保持不变。

理由：抽取后的公共逻辑只返回数据，最终字段仍由各父模板渲染；输入形态、输出 YAML、`extra` 合并方向、失败触发条件、消息前缀与字段路径均不变。

## 非目标

- 不处理 affinity、items、probe/lifecycle 等前两个 change 已收束的项。
- 不处理死代码、命名与风格等其他问题。
- 不改变 `definitions.container`、`definitions.securityContext`、`definitions.podSecurityContext` 的字段集合或默认值。
