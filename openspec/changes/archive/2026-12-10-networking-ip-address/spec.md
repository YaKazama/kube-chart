---
updated_at: "2026-12-10T08:57:16Z"
---

# networking.ipAddress 规格

## Purpose

为 Chart 增加渲染 Kubernetes `networking.k8s.io/v1` `IPAddress` 顶层资源及其 `IPAddressSpec` 字段片段的能力，并支持 `parentRef` 的字符串简写归一化。

## ADDED Requirements

### Requirement: 渲染 networking.k8s.io/v1 IPAddress

系统 MUST 通过 `networking.ipAddress` 渲染单个 `networking.k8s.io/v1` `IPAddress`。输出 MUST 依次包含 `apiVersion`、`kind`、`metadata`、`spec`；`apiVersion` MUST 为 `networking.k8s.io/v1`，`kind` MUST 为 `IPAddress`。`metadata` 与 `spec` MUST 非空，MUST NOT 输出 `status`，且 `metadata` MUST NOT 包含 `namespace`。

`metadata` 与 `spec` 子模板 MUST 接收当前上下文 `.`。

`metadata.name` MUST 存在且非空，MUST 按 `ip` 名称模式校验；`metadata` 的其他字段 MUST 沿用既有 metadata 渲染行为。

#### Scenario: 最小有效输入

- **WHEN** 传入合法 IP 的 `name` 与必填 `parentRef`
- **THEN** 输出依次包含 `apiVersion`、`kind`、非空 `metadata`、非空 `spec`，且不包含 `status` 与 `namespace`

#### Scenario: metadata 缺少名称

- **WHEN** `name` 缺失、为空或不是合法 IP 字面量
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

#### Scenario: 输入包含 namespace

- **WHEN** 输入包含 `namespace`
- **THEN** 输出中的 `metadata` 不包含 `namespace`

#### Scenario: spec 为空

- **WHEN** `parentRef` 缺失或为空白，导致 `spec` 为空
- **THEN** 渲染 MUST 以明确错误中止，不输出资源

### Requirement: 渲染 IPAddressSpec

系统 MUST 通过 `networking.ipAddressSpec` 从当前上下文 `.` 读取顶层 `parentRef` 并渲染 `IPAddressSpec` 字段片段，输出 MUST 只包含 `parentRef` 字段；MUST NOT 输出 `spec` 父键、`status` 或其他字段。

`parentRef` MUST 必填；缺失、为空或仅由空白组成时 MUST 中断并报错。

`parentRef` MUST 接受对象或字符串，其他类型 MUST 中断并报错。对象形态 MUST 直接交给 `ParentReference` 渲染；字符串形态 MUST 先按字符串简写归一化为对象，再交给 `ParentReference` 渲染。

#### Scenario: 对象形态

- **WHEN** `parentRef` 为包含 `resource` 与 `name` 的对象
- **THEN** 输出只包含 `parentRef`，且其内容按 `ParentReference` 规则渲染

#### Scenario: 字符串形态

- **WHEN** `parentRef` 为合法字符串简写
- **THEN** 输出 `parentRef` 为归一化后的对象

#### Scenario: parentRef 缺失或为空白

- **WHEN** `parentRef` 缺失、为空字符串或仅由空白组成
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: parentRef 类型非法

- **WHEN** `parentRef` 为数字、布尔或其他既非对象也非字符串的取值
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: parentRef 字符串简写归一化

字符串简写 MUST 恰好由四个以 `/` 分隔的段组成，依次为 `group`、`resource`、`namespace`、`name`；解析前 MUST 去除整体首尾空白。段内 MUST NOT 包含 `/` 或空白字符。

`resource` 与 `name` 段 MUST 非空；`group` 与 `namespace` 段 MUST 允许为空。空段 MUST 表示为归一化对象中省略对应的 `group` 或 `namespace` 键，MUST NOT 以空字符串输出。

段数不为 4、段内含 `/` 或空白、`resource` 为空段或 `name` 为空段时 MUST 中断并报错。

#### Scenario: 省略 group 与 namespace

- **WHEN** `parentRef` 为 `/services//web`
- **THEN** 归一化结果 MUST 只包含 `resource: services` 与 `name: web`

#### Scenario: 仅省略 group

- **WHEN** `parentRef` 为 `/services/default/web`
- **THEN** 归一化结果 MUST 包含 `resource: services`、`namespace: default` 与 `name: web`，且不包含 `group`

#### Scenario: 完整四段

- **WHEN** `parentRef` 为 `apps/statefulsets/default/db`
- **THEN** 归一化结果 MUST 依次包含 `group: apps`、`resource: statefulsets`、`namespace: default` 与 `name: db`

#### Scenario: 段数非法

- **WHEN** `parentRef` 为 `services/web` 或 `apps/services/default/web/extra`
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 段内含空白

- **WHEN** `parentRef` 的任一非空段包含空白字符
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 必填段为空

- **WHEN** `parentRef` 为 `apps//default/db` 或 `apps/services/default/`
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 渲染 ParentReference

系统 MUST 通过 `definitions.parentReference` 渲染 `ParentReference` 字段片段，输入 MUST 为归一化后的对象。输出字段顺序 MUST 为 `group`、`name`、`namespace`、`resource`。

`resource` 与 `name` MUST 必填；缺失、为空或仅由空白组成时 MUST 中断并报错。`group` 与 `namespace` MUST 可选，缺失或为空时 MUST NOT 输出。

所有字段 MUST 按 YAML 标量语义解码并去除首尾空白；字段值 MUST 为字符串标量，数字、布尔、对象、数组或其他非字符串取值 MUST 中断并报错。`name` 非空时 MUST 复用既有 RFC1035 标签名称规则校验，`namespace` 非空时 MUST 复用既有 RFC1123 标签名称规则校验；不匹配时 MUST 中断并报错。

输入中上述字段以外的键 MUST 静默忽略。

#### Scenario: 完整字段

- **WHEN** 输入为 `group: apps`、`resource: statefulsets`、`namespace: default`、`name: db`
- **THEN** 输出 MUST 按 `group`、`name`、`namespace`、`resource` 顺序包含全部四个字段

#### Scenario: 可选字段省略

- **WHEN** 输入只有 `resource: services` 与 `name: web`
- **THEN** 输出 MUST 只包含 `name` 与 `resource`，且 `name` 在 `resource` 之前

#### Scenario: 必填字段缺失

- **WHEN** `resource` 或 `name` 缺失、为空或仅由空白组成
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: name 不符合 RFC1035

- **WHEN** `name` 包含大写字符、下划线或以下划线开头
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: namespace 不符合 RFC1123

- **WHEN** `namespace` 包含大写字符或下划线
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 未知键忽略

- **WHEN** 输入包含 `group`、`name`、`namespace`、`resource` 以外的未知键
- **THEN** 输出 MUST NOT 包含该键

#### Scenario: 非字符串标量

- **WHEN** `name` 为整数标量
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: 对象或数组字段

- **WHEN** 任一字段为对象或数组
- **THEN** 渲染 MUST 以明确错误中止

### Requirement: 名称校验的 ip 模式

系统 MUST 为既有名称校验能力新增 `ip` 模式。`ip` 模式 MUST 先去除首尾空白并转小写，再按标准 IPv4 或标准 IPv6 字面量校验；校验通过时 MUST 返回该小写值。

IPv4 MUST 为点分十进制四段，每段取值 0–255 且不含前导零。IPv6 MUST 覆盖压缩与非压缩形式、IPv4-mapped 与 IPv4 混合形式。含 `%` 的取值 MUST 视为不合法。

不匹配或包含 `%` 时 MUST 中断并报错。其他名称模式的可观察行为 MUST 保持不变；未知模式的失败消息 MUST 包含合法模式集合，且集合 MUST 包含 `ip`。

#### Scenario: IPv4 名称

- **WHEN** 以 `ip` 模式校验 `192.0.2.10`
- **THEN** 返回 MUST 为 `192.0.2.10`

#### Scenario: IPv6 名称

- **WHEN** 以 `ip` 模式校验 `2001:DB8::1`
- **THEN** 返回 MUST 为 `2001:db8::1`

#### Scenario: 首尾空白

- **WHEN** 以 `ip` 模式校验带首尾空白的合法 IP
- **THEN** 返回 MUST 为去除首尾空白后的小写 IP

#### Scenario: 非法 IP

- **WHEN** 以 `ip` 模式校验 `192.0.2.256`、`192.0.02.1`、`demo-app` 或空字符串
- **THEN** 渲染 MUST 以明确错误中止

#### Scenario: zone 后缀

- **WHEN** 以 `ip` 模式校验 `fe80::1%eth0`
- **THEN** 渲染 MUST 以明确错误中止

## MODIFIED Requirements

### Requirement: definitions.objectMeta 对 IPAddress 的 namespace 与名称校验

系统 MUST 在 `definitions.objectMeta` 的有效资源身份为 `IPAddress` 时省略 `namespace` 字段，并使用 `ip` 名称模式校验名称。其他资源身份的 namespace 与名称行为 MUST 保持不变。

#### Scenario: IPAddress 名称

- **WHEN** `_pkind` 为空、`_kind` 为 `IPAddress`，`name` 为 `2001:DB8::1`，且输入包含 `namespace`
- **THEN** `definitions.objectMeta` 输出 `name: 2001:db8::1`，且不输出 `namespace`

#### Scenario: IPAddress 名称非法

- **WHEN** `_kind` 为 `IPAddress` 且 `name` 为 `demo-app`
- **THEN** `definitions.objectMeta` MUST 以明确错误中止

#### Scenario: 其他资源身份

- **WHEN** `_pkind` 为空、`_kind` 为 `Deployment`，`name` 为 `demo-deploy`，且输入包含合法 `namespace`
- **THEN** `definitions.objectMeta` 按既有行为输出 `name` 与 `namespace`

## 非目标

- 不新增或修改其他 Networking 资源模板。
- 不输出 `status`。
- 不修改既有模板的可观察行为与用户文档。
