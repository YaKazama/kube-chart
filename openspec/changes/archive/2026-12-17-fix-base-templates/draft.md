---
change-id: fix-base-templates
updated_at: "2026-12-17T09:05:17Z"
---

# 修复公共模板违反「只处理数据、不渲染结果」原则

## 目标

- 检查公共模板是否遵守「只处理数据、不渲染结果」原则，修复不符合的模板及其引用。
- 公共模板范围包括 `base.*` 基础能力模板，以及任意目录下命名超过 2 段（如 `x.x.x`）的模板。

## 需求

- 公共模板只处理数据，仅返回处理后的结果数据（字符串），不渲染结果；渲染由消费方负责。
- 不符合原则的公共模板需要修复，并同步修复其引用。
- 该原则需要落实到 openspec 规则中。
- 该原则写入 `openspec/rules/helm-templates.md`，作为公共模板的约束条款。
- 修复后保持现有可观察渲染输出不变。

## 约束

- 公共模板不应像其他模板一样调用 `base.field` 做字段的渲染处理。
- 公共模板范围：`base.*` 基础能力模板，以及任意目录下命名超过 2 段（如 `x.x.x`）的模板。

## 现状

- 代码检查发现 11 个公共模板调用了 `base.field`：
  - `templates/api-resources/Core/_PersistentVolumeSpec.tpl`：`core.persistentVolumeSpec.source`
  - `templates/api-resources/Definitions/_EndpointSubset.tpl`：`definitions.endpointSubset.array`
  - `templates/api-resources/Definitions/_Probe.tpl`：`definitions.probe.render`、`definitions.probe.integer`
  - `templates/api-resources/Definitions/_Container.tpl`：`definitions.container.array`、`definitions.container.struct`
  - `templates/api-resources/Definitions/_SecurityContext.tpl`：`definitions.securityContext.struct`
  - `templates/api-resources/Definitions/_LimitRangeItem.tpl`：`definitions.limitRangeItem.field`
  - `templates/api-resources/Definitions/_CSIPersistentVolumeSource.tpl`：`definitions.csiPersistentVolumeSource.secretRef`
  - `templates/api-resources/Definitions/_PodSecurityContext.tpl`：`definitions.podSecurityContext.struct`
  - `templates/api-resources/Definitions/_ResourceRequirements.tpl`：`definitions.resourceRequirements.field`

## 期望输入格式

## 非目标

## 验收

- `base.*` 基础能力模板与任意目录下命名超过 2 段的公共模板均只处理数据、不渲染结果，不调用 `base.field`。
- 所有引用这些公共模板的模板同步更新，且渲染结果保持原有行为。

## 开放问题
