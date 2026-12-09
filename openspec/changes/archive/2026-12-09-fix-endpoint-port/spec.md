---
updated_at: "2026-12-09T11:24:22Z"
---

# 迁移 endpointPort 到 old 结构层规格

## RENAMED Requirements

### Requirement: EndpointPort 结构渲染能力

- **FROM**: `definitions.endpointPort`，由 `templates/api-resources/Definitions/_EndpointPort.tpl` 提供
- **TO**: `old.endpointPort`，由 `templates/api-resources/Old/_EndpointPort.tpl` 提供

系统 MUST 以 `old.endpointPort` 渲染 core/v1 `EndpointPort` 字段片段，按 `appProtocol`、`name`、`port`、`protocol` 顺序输出。字段输入形态、取值归一化、生效条件与失败条件 MUST 与迁移前一致：`port` 必填并校验 1 至 65535；`name` 非空时按 RFC1123 标签校验；`protocol` 大小写不敏感归一化为 `SCTP`、`TCP`、`UDP`；`appProtocol` 非空时按 Kubernetes label 语法校验，带 `/` 前缀时总长不超过 253 字符；可选字段缺失或为空时不输出。本模板自身产生的失败消息前缀 MUST 为 `[old.endpointPort]`，被委托 `base.*` 模板产生的失败消息保留其自身前缀。

#### Scenario: 渲染完整端口

- **WHEN** 调用 `old.endpointPort` 并传入 `port`、`name`、`protocol`、`appProtocol`
- **THEN** 按 `appProtocol`、`name`、`port`、`protocol` 顺序输出对应 YAML 字段

#### Scenario: 协议大小写归一化

- **WHEN** `protocol` 为小写 `tcp`
- **THEN** 输出 `protocol: TCP`

#### Scenario: 可选字段缺失

- **WHEN** 只传入必填 `port`
- **THEN** 只输出 `port`，不输出 `appProtocol`、`name`、`protocol`

#### Scenario: 缺少必填端口

- **WHEN** `port` 缺失
- **THEN** 渲染中断，失败消息以 `[base.get]` 为前缀

#### Scenario: 端口为空白字符串

- **WHEN** `port` 为仅空白字符串
- **THEN** 渲染中断，失败消息以 `[old.endpointPort]` 为前缀

#### Scenario: 非法字段值

- **WHEN** `port` 越界、`name` 不符合 RFC1123、`protocol` 不在枚举内，或 `appProtocol` 不符合 label 语法或前缀超长
- **THEN** 渲染中断；`port` 越界、`protocol` 非法、`name` 非法分别以 `[base.port]`、`[base.string.enum]`、`[base.rfc]` 为前缀，`appProtocol` 非法以 `[old.endpointPort]` 为前缀

#### Scenario: 旧名称不可用

- **WHEN** 调用方仍以 `definitions.endpointPort` 调用
- **THEN** 渲染中断，项目不再提供该命名模板

#### Scenario: EndpointSubset 端口委托

- **WHEN** `definitions.endpointSubset` 处理 `ports`，元素为原生 map 或端口字符串简写
- **THEN** 每个元素归一化后委托 `old.endpointPort` 渲染，输出内容、顺序和去重结果与迁移前一致

## 非目标

- 不迁移 `definitions.endpointSubset`、`definitions.endpointAddress`、`definitions.objectReference`，其命名、输入和输出保持不变。
- 不改变 `EndpointPort` 的字段顺序、校验规则、类型归一化和失败条件。
- 不调整其他 `definitions.*` 或 `old.*` 模板。
