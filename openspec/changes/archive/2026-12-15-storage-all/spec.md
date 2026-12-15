---
updated_at: "2026-12-15T10:45:05Z"
---

# 存储类资源模板规格

## Purpose

为 Helm library Chart 提供 StorageClass 与 VolumeAttributesClass 两个集群级资源的渲染能力，并提供可复用的 TopologySelectorTerm 与 TopologySelectorLabelRequirement 结构片段。

## ADDED Requirements

### Requirement: StorageClass 资源渲染

系统 MUST 通过 `storage.storageClass` 渲染单个 `storage.k8s.io/v1` 的集群级 StorageClass，固定 `apiVersion` 与 `kind`，`metadata` 透传当前上下文，并按 `apiVersion`、`kind`、`allowVolumeExpansion`、`allowedTopologies`、`metadata`、`mountOptions`、`parameters`、`provisioner`、`reclaimPolicy`、`volumeBindingMode` 的顺序输出已生效字段。

#### Scenario: 固定身份与字段顺序

- **WHEN** 提供 `metadata`（含 `name`）及所有可选字段的有效值
- **THEN** 输出以 `apiVersion: storage.k8s.io/v1`、`kind: StorageClass` 开头，其余字段按官方字段顺序输出，`metadata` 不包含 `namespace`

#### Scenario: provisioner 必填

- **WHEN** `provisioner` 缺失、为 `null` 或为空白字符串
- **THEN** 中断渲染；提供非空字符串时输出该字段

#### Scenario: allowVolumeExpansion 可选布尔

- **WHEN** `allowVolumeExpansion` 为 `false` 或字符串 `"false"`
- **THEN** 输出 `allowVolumeExpansion: false`

#### Scenario: allowVolumeExpansion 空值

- **WHEN** `allowVolumeExpansion` 缺失、为 `null` 或空白字符串
- **THEN** 不输出该字段

#### Scenario: allowVolumeExpansion 类型非法

- **WHEN** `allowVolumeExpansion` 不是布尔值或布尔字符串
- **THEN** 中断渲染

#### Scenario: 可选枚举字段归一化

- **WHEN** `reclaimPolicy` 或 `volumeBindingMode` 以任意大小写提供合法值
- **THEN** 分别归一化为 `Delete`、`Recycle`、`Retain` 或 `Immediate`、`WaitForFirstConsumer` 后输出

#### Scenario: 可选枚举字段缺失或空白

- **WHEN** `reclaimPolicy` 或 `volumeBindingMode` 缺失、为 `null` 或空白
- **THEN** 不输出对应字段

#### Scenario: 可选枚举字段非法

- **WHEN** `reclaimPolicy` 或 `volumeBindingMode` 的取值不在对应枚举范围内
- **THEN** 中断渲染

#### Scenario: mountOptions 仅接受 string array

- **WHEN** `mountOptions` 为字符串数组且包含重复项、空白项或元素首尾空白
- **THEN** 去除空白项、trim 元素并去重后，以数组输出非空结果；缺失、`null`、空数组或清洗后为空时不输出该字段

#### Scenario: mountOptions 类型非法

- **WHEN** `mountOptions` 不是数组，或任一元素不是字符串
- **THEN** 中断渲染

#### Scenario: parameters 键值类型校验

- **WHEN** `parameters` 为对象且键和值均为字符串
- **THEN** 非空对象按对象输出

#### Scenario: parameters 缺失或为空

- **WHEN** `parameters` 缺失、为 `null` 或为空对象
- **THEN** 不输出该字段

#### Scenario: parameters 类型非法

- **WHEN** `parameters` 不是对象，或任一键或值不是字符串
- **THEN** 中断渲染；`parameters` 不校验空键、条目数量与累计大小

#### Scenario: metadata 必填

- **WHEN** `metadata` 无法生成有效元数据
- **THEN** 中断渲染

### Requirement: StorageClass allowedTopologies 输入

系统 MUST 接受 `allowedTopologies` 为原生 TopologySelectorTerm 数组、字符串数组或两者条目混用的数组；每个条目独立识别，字符串条目按空格或逗号分隔，第 1 段为 key、其余内容为 values。

#### Scenario: allowedTopologies 为空或缺失

- **WHEN** `allowedTopologies` 缺失、为 `null`、为空数组，或清洗后没有有效 term
- **THEN** 不输出该字段

#### Scenario: 字符串数组生成单项 requirement 的 term

- **WHEN** `allowedTopologies` 包含字符串条目 `<key> <values ...>`，分隔符为空格或逗号
- **THEN** 每个字符串条目生成一个 TopologySelectorTerm，其 `matchLabelExpressions` 仅包含一个 TopologySelectorLabelRequirement，第 1 段为 key、其余段为 values

#### Scenario: 原生数组与字符串数组混用

- **WHEN** `allowedTopologies` 同时包含原生 TopologySelectorTerm 对象与字符串条目
- **THEN** 对象条目按 TopologySelectorTerm 渲染，字符串条目转换为对应 term，空条目被移除，重复 term 去重后以数组输出

#### Scenario: allowedTopologies 条目非法

- **WHEN** `allowedTopologies` 不是数组，条目类型不是对象或字符串，或字符串条目缺少 values 段
- **THEN** 中断渲染

### Requirement: VolumeAttributesClass 资源渲染

系统 MUST 通过 `storage.volumeAttributesClass` 渲染单个 `storage.k8s.io/v1` 的集群级 VolumeAttributesClass，固定 `apiVersion` 与 `kind`，`metadata` 透传当前上下文，并按 `apiVersion`、`kind`、`driverName`、`metadata`、`parameters` 的顺序输出已生效字段。

#### Scenario: 固定身份与字段顺序

- **WHEN** 提供 `metadata`（含 `name`）、`driverName` 与非空 `parameters`
- **THEN** 输出以 `apiVersion: storage.k8s.io/v1`、`kind: VolumeAttributesClass` 开头，其余字段按 `driverName`、`metadata`、`parameters` 顺序输出，`metadata` 不包含 `namespace`

#### Scenario: driverName 必填

- **WHEN** `driverName` 缺失、为 `null` 或 trim 后为空
- **THEN** 中断渲染；提供非空字符串时输出该字段，且不额外校验驱动名格式

#### Scenario: parameters 必填与类型

- **WHEN** `parameters` 缺失、为 `null`、为空对象，或键值不是字符串
- **THEN** 中断渲染

#### Scenario: parameters 键约束

- **WHEN** `parameters` 包含空键或仅空白键
- **THEN** 中断渲染

#### Scenario: parameters 空值

- **WHEN** `parameters` 的字符串值为空字符串
- **THEN** 允许输出该键值对

#### Scenario: parameters 数量与大小超限

- **WHEN** `parameters` 条目数超过 512，或所有键与值的 UTF-8 字节长度累计超过 262144
- **THEN** 中断渲染

#### Scenario: parameters 达到上限

- **WHEN** `parameters` 条目数等于 512，且所有键与值的 UTF-8 字节长度累计等于 262144
- **THEN** 允许输出

#### Scenario: metadata 必填

- **WHEN** `metadata` 无法生成有效元数据
- **THEN** 中断渲染

### Requirement: TopologySelectorLabelRequirement 渲染

系统 MUST 通过 `definitions.topologySelectorLabelRequirement` 只接收 map 上下文（不解析字符串简写，父模板负责清洗），并按 `key`、`values` 顺序渲染 TopologySelectorLabelRequirement 字段片段。

#### Scenario: 必填字段有效

- **WHEN** 提供非空 `key` 与非空字符串数组 `values`
- **THEN** `key` 经 trim 后由 `base.labelKey` 按 Kubernetes 标签键语法校验并输出，`values` 元素经 trim、去空与去重后输出

#### Scenario: key 缺失或非法

- **WHEN** `key` 缺失、为 `null`、trim 后为空，或不符合 Kubernetes 标签键语法
- **THEN** 中断渲染

#### Scenario: values 必填且类型合法

- **WHEN** `values` 缺失、为 `null`、不是数组，或任一元素不是字符串
- **THEN** 中断渲染

#### Scenario: values 清洗后为空

- **WHEN** `values` 为空数组，或仅包含空字符串或空白字符串
- **THEN** 中断渲染；不额外校验标签值语法

### Requirement: TopologySelectorTerm 渲染

系统 MUST 通过 `definitions.topologySelectorTerm` 只接收 map 上下文（不解析字符串简写，父模板负责清洗），并在存在有效 `matchLabelExpressions` 时渲染该字段片段。

#### Scenario: matchLabelExpressions 缺失或为空

- **WHEN** `matchLabelExpressions` 缺失、为 `null`、为空数组，或清洗后没有有效 requirement
- **THEN** 不输出 `matchLabelExpressions`，整个 term 返回空输出

#### Scenario: matchLabelExpressions 清洗与委托

- **WHEN** `matchLabelExpressions` 为对象数组，包含 `null`、空对象、重复项或有效 TopologySelectorLabelRequirement
- **THEN** 移除 `null` 与空对象，去重后逐项按 TopologySelectorLabelRequirement 渲染并输出非空 `matchLabelExpressions` 数组

#### Scenario: matchLabelExpressions 类型非法

- **WHEN** `matchLabelExpressions` 不是数组，或包含非对象且非 `null` 的条目
- **THEN** 中断渲染

#### Scenario: requirement 字段非法

- **WHEN** 任一非空 requirement 对象缺少合法 `key` 或 `values`
- **THEN** 中断渲染

### Requirement: 集群级资源 metadata 不渲染 namespace

系统 MUST 在使用 `definitions.objectMeta` 渲染 StorageClass 与 VolumeAttributesClass 身份的对象元数据时省略 `namespace`。

#### Scenario: StorageClass 与 VolumeAttributesClass 省略 namespace

- **WHEN** 以 StorageClass 或 VolumeAttributesClass 身份向 `definitions.objectMeta` 传入包含 `namespace` 的上下文
- **THEN** 输出的 metadata 不包含 `namespace`，其余有效元数据字段保持原有渲染行为

## 非目标

- 不更新 `values.yaml`、`values.schema.yaml`、示例和用户文档。
- 不新增 StorageClass、VolumeAttributesClass、TopologySelectorTerm、TopologySelectorLabelRequirement 以外的资源或字段。
