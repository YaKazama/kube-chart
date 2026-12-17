---
updated_at: "2026-12-17T08:18:40Z"
---

# 修复公共模板违反「只处理数据、不渲染结果」原则规格

## NO SPEC DELTA

本 change 只把违反「只处理数据、不渲染结果」原则的公共模板改为仅返回处理后的数据（字符串），字段生效判断与 `base.field` 渲染移回消费方；同时将原则写入 Helm 模板规则。不改变任何用户可见渲染输出、字段顺序、失败触发条件与失败消息。

受影响能力（均为内部公共 helper，不直接构成用户可见行为）：

- `core.persistentVolumeSpec`：`core.persistentVolumeSpec.source` 改为返回卷源数据，字段仍由 `core.persistentVolumeSpec` 渲染。
- `definitions.endpointSubset`：`definitions.endpointSubset.array` 改为返回数组数据，字段仍由 `definitions.endpointSubset` 渲染。
- `definitions.probe`：`definitions.probe.render` 与 `definitions.probe.integer` 改为返回数据，字段仍由 `definitions.probe` 渲染。
- `definitions.container`：`definitions.container.array` 与 `definitions.container.struct` 改为返回数据，字段仍由 `definitions.container` 渲染。
- `definitions.securityContext`：`definitions.securityContext.struct` 改为返回数据，字段仍由 `definitions.securityContext` 渲染。
- `definitions.podSecurityContext`：`definitions.podSecurityContext.struct` 改为返回数据，字段仍由 `definitions.podSecurityContext` 渲染。
- `definitions.limitRangeItem`：`definitions.limitRangeItem.field` 改为返回数据，字段仍由 `definitions.limitRangeItem` 渲染。
- `definitions.csiPersistentVolumeSource`：`definitions.csiPersistentVolumeSource.secretRef` 改为返回数据，字段仍由 `definitions.csiPersistentVolumeSource` 渲染。
- `definitions.resourceRequirements`：`definitions.resourceRequirements.field` 改为返回数据，字段仍由 `definitions.resourceRequirements` 渲染。

理由：抽取后的公共模板只返回处理结果字符串，最终字段仍由各父模板调用 `base.field` 渲染；输入形态、输出 YAML、字段顺序、失败触发条件与消息前缀均不变。

## 非目标

- 不改变 Kubernetes API 字段集合、默认值、字段顺序或渲染结果。
- 不新增或删除公共模板名称。
- 不处理无调用方的其他内部重构或死代码。
