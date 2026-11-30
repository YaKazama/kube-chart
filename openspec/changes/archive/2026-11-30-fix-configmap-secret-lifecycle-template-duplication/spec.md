---
updated_at: "2026-11-30T08:55:28Z"
---

# 收束 ConfigMap/Secret items 与 Probe/Lifecycle 动作解析规格

## NO SPEC DELTA

本 change 只抽取 `items` 字符串归一化与 httpGet/tcpSocket 字符串解析的重复实现，不改变任何用户可见行为。

受影响能力：

- `definitions.configMapVolumeSource`：items 的 string/map 元素、空白元素跳过、`definitions.keyToPath` 委托、空子输出中断与失败消息保持不变。
- `definitions.secretVolumeSource`：items 的 string/map 元素、空白元素跳过、`definitions.keyToPath` 委托、空结果剔除、完全重复项去重与失败消息保持不变。
- `definitions.probe`：exec/grpc/httpGet/tcpSocket 动作集合、httpGet/tcpSocket 字符串解析、headers 传递与失败消息保持不变。
- `definitions.lifecycleHandler`：exec/httpGet/sleep/tcpSocket 动作集合、httpGet/tcpSocket 字符串解析、headers 传递与失败消息保持不变。

理由：抽取后的 helper 只返回数据，`items` 与动作字段的渲染仍由原 VolumeSource、Probe、LifecycleHandler 主模板完成；输入形态、输出 YAML、失败触发条件与消息前缀均不变。

## 非目标

- 不处理 `definitions.container.struct` 与 securityContext/podSecurityContext 的同构项。
- 不改变 `base.env` 正则匹配范围或 `definitions.keyToPath`、`definitions.httpGetAction`、`definitions.tcpSocketAction` 的公开契约。
- 不新增或修改 Kubernetes API 字段、短键或默认值。
