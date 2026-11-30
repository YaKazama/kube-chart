---
change-id: fix-configmap-secret-lifecycle-template-duplication
updated_at: "2026-11-30T08:50:57Z"
---

# 收束 ConfigMap/Secret 卷 items 与 Probe/Lifecycle 动作解析的重复

## 目标

- 消除 `definitions.configMapVolumeSource` 与 `definitions.secretVolumeSource` 中重复的 `items` 循环。
- 消除 `definitions.probe` 与 `definitions.lifecycleHandler` 中重复的 httpGet/tcpSocket 字符串解析。
- 只去重，不改变现有输出、失败触发条件和失败消息归属。

## 需求

- `items`：两个 VolumeSource 的 string 元素 `<key> <path> [mode]` 归一化、`definitions.keyToPath` 委托与错误保护只保留一份实现；保留 Secret 对完全重复项去重、ConfigMap 对子模板空输出直接中断的现有差异。
- httpGet/tcpSocket：`definitions.probe` 与 `definitions.lifecycleHandler` 的字符串解析、host/port/path/scheme/headers 拆分与 `definitions.httpGetAction` / `definitions.tcpSocketAction` 委托只保留一份实现；各自动作集合与互斥规则仍由父模板负责。
- 失败消息继续使用各自 owner 模板名并保留字段路径；现有成功输出与失败触发条件不变。

## 约束

- 公共 helper 只处理数据，不直接渲染字段；最终字段由 `definitions.*` 消费方调用 `base.field` 渲染。

## 非目标

- 不处理 affinity 相关 helper（已由上一 change 收束）。
- `definitions.container.struct` 与 `definitions.securityContext.struct` / `definitions.podSecurityContext.struct` 的同构项不在本次处理，后续单独 change。
- 不处理死代码、命名与风格等其他问题。
- 不改变 `base.env` 中 `K8S.VOLUME.KEY_TO_PATH_ITEM`、`K8S.LIFECYCLE_HANDLER.*` 的匹配范围，也不改变 `_KeyToPath.tpl`、`_HTTPGetAction.tpl`、`_TCPSocketAction.tpl` 的公开契约。
- 不新增或修改 Kubernetes API 字段、短键或默认值。

## 验收

- ConfigMapVolumeSource 与 SecretVolumeSource 的 `items` 成功/失败场景输出与收束前一致，Secret 去重与 ConfigMap 空输出中断保持不变。
- Probe 与 LifecycleHandler 的 httpGet/tcpSocket 字符串成功/失败场景输出与收束前一致。
- 两类重复各只剩一份实现。
- 在最小 application Chart 中通过 `helm template`。

## 开放问题

- 无。
