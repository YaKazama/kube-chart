---
updated_at: "2026-12-05T16:32:18Z"
---

# core.secret 规格

## Purpose

新增 `core.secret` 能力，将根上下文中的 Secret 配置渲染为单个 Kubernetes `core/v1 Secret`。

## ADDED Requirements

### Requirement: 固定资源身份与字段顺序

系统 MUST 将输入上下文渲染为单个 `core/v1 Secret`，固定输出 `apiVersion: "v1"` 与 `kind: "Secret"`，并设置内部身份字段 `_kind`、`_rkind` 为 `Secret`。内部身份控制字段 MUST NOT 进入输出。输入 MUST 为根上下文平面字段；`name`、`fullname`、`generateName`、`labels`、`annotations`、`namespace`、`type`、`data`、`stringData`、`dataFileRefs`、`stringDataFileRefs`、`immutable` 位于根层。输出字段顺序 MUST 为 `apiVersion → kind → data → immutable → metadata → stringData → type`。

#### Scenario: 最小输入

- **WHEN** 输入仅包含 `name`
- **THEN** 输出包含 `apiVersion: "v1"`、`kind: "Secret"`、`metadata.name` 和 `type: "Opaque"`

#### Scenario: 完整字段顺序

- **WHEN** 输入同时提供 `data`、`immutable`、metadata 字段、`stringData` 和 `type`
- **THEN** 输出字段按 `apiVersion → kind → data → immutable → metadata → stringData → type` 排列

#### Scenario: 控制字段不输出

- **WHEN** 输入包含内部身份控制字段
- **THEN** 输出不包含这些控制字段，且 metadata 仍由共享 ObjectMeta 规则处理

### Requirement: metadata 与名称

系统 MUST 将 `name`、`fullname`、`generateName`、`labels`、`annotations`、`namespace` 等 metadata 字段委托给 `definitions.objectMeta`。`metadata.name` 必填语义 MUST 与 `core.configMap` 一致；`name`、`fullname`、`generateName` 均无法生成名称时 MUST 中断。共享能力返回非法 YAML 或空输出时 MUST 中断。

#### Scenario: name

- **WHEN** 输入提供 `name`
- **THEN** 输出对应的 `metadata.name`

#### Scenario: fullname

- **WHEN** 输入提供 `fullname` 且未提供 `name`
- **THEN** 输出由共享名称规则生成的 `metadata.name`

#### Scenario: 名称缺失

- **WHEN** `name`、`fullname`、`generateName` 均缺失或无法生成有效名称
- **THEN** 渲染中断

#### Scenario: metadata 非法

- **WHEN** `labels`、`annotations` 等 metadata 字段类型非法，或共享 ObjectMeta 能力返回非法 YAML 或空输出
- **THEN** 渲染中断

### Requirement: type 选择与校验

系统 MUST 支持以下 8 个内置 `type` 值：`Opaque`、`kubernetes.io/service-account-token`、`kubernetes.io/dockercfg`、`kubernetes.io/dockerconfigjson`、`kubernetes.io/basic-auth`、`kubernetes.io/ssh-auth`、`kubernetes.io/tls`、`bootstrap.kubernetes.io/token`。`type` 缺失时 MUST 显式输出 `type: "Opaque"`。`type` 一旦提供，MUST 按大小写不敏感归一化为 8 个官方拼写之一；空字符串、`null`、非 string 值，或归一化后仍不在集合内的字符串 MUST 中断。同一个 Secret MUST 只应用一种 `type` 的规则。

#### Scenario: 缺省 type

- **WHEN** 输入未提供 `type`
- **THEN** 输出 `type: "Opaque"`

#### Scenario: 合法 type 与大小写变体

- **WHEN** 输入 `type` 为 8 个值之一或其大小写变体
- **THEN** 输出对应的官方拼写

#### Scenario: 非法 type

- **WHEN** 输入 `type` 为空字符串、`null`、非 string，或归一化后仍不在 8 个值内
- **THEN** 渲染中断

### Requirement: data 与 stringData 来源和条目校验

系统 MUST 支持可选的 `data`、`stringData` object，以及 `dataFileRefs`、`stringDataFileRefs` array 或 map。`data` 与 `stringData` 的键和值 MUST 为 string；键 MUST 匹配 Kubernetes Secret 键字符集（ASCII 字母、数字、`-`、`_`、`.`）；`.`、`..` 及 `..foo` 等仅由允许字符组成的键 MUST 被接受；`data` 的值 MUST 在最终渲染时统一 Base64 编码，`stringData` 的值 MUST 按明文输出；`stringData` MUST 对所有 `type` 可用。文件引用条目 MUST 使用 `filePath` / `fieldPaths` 语义，与 containers 的 `*FileRefs` 一致；同类文件引用有有效结果时 MUST 取代对应内联字段，无有效结果时 MUST 回退内联字段。缺失、`null` 或空字符串 MUST 按未提供处理；空对象 MUST 不输出。文件引用返回空对象时 MUST 视为有效结果并省略字段，不回退内联字段。`data` 与 `stringData` 出现同名键时 MUST 中断。非 object 来源、非 string 键或值、非法键或非法文件引用 MUST 中断。

#### Scenario: 内联 data 与 stringData

- **WHEN** 输入提供 `data` 和 `stringData` 且键不重叠
- **THEN** `data` 值以 Base64 输出，`stringData` 值以明文输出

#### Scenario: 文件引用优先与回退

- **WHEN** 同类 `*FileRefs` 有有效结果，或没有有效结果
- **THEN** 有有效结果时取代内联字段，无有效结果时回退内联字段

#### Scenario: 空对象省略

- **WHEN** `data` 或 `stringData` 为空对象、缺失、`null` 或空字符串
- **THEN** 不输出对应字段；文件引用返回空对象时不回退内联字段

#### Scenario: 同名键

- **WHEN** `data` 与 `stringData` 包含同名键
- **THEN** 渲染中断

#### Scenario: 条目非法

- **WHEN** 来源不是 object、键或值不是 string、键不匹配 Secret 键字符集，或文件引用失败
- **THEN** 渲染中断

### Requirement: type 专属必需键

系统 MUST 按所选 `type` 校验必需键。数据类必需键可位于 `data` 或 `stringData`，校验 MUST 按两者合并后的键集合进行；`kubernetes.io/service-account-token` 的 annotation 约束单独校验。额外键 MUST 保留，不因 type 不同而拒绝。

| type | 必需键或约束 |
|---|---|
| `Opaque` | 无 |
| `kubernetes.io/service-account-token` | `metadata.annotations["kubernetes.io/service-account.name"]` 必填；`token` 由控制器填充 |
| `kubernetes.io/dockercfg` | `.dockercfg` |
| `kubernetes.io/dockerconfigjson` | `.dockerconfigjson` |
| `kubernetes.io/basic-auth` | `username`、`password` 至少一个 |
| `kubernetes.io/ssh-auth` | `ssh-privatekey` |
| `kubernetes.io/tls` | `tls.crt`、`tls.key` |
| `bootstrap.kubernetes.io/token` | `token-id`、`token-secret`；可选 `description`、`expiration`、`auth-extra-groups`、`usage-bootstrap-*` |

#### Scenario: Opaque

- **WHEN** `type` 为 `Opaque`
- **THEN** 不要求任何 type 专属数据键

#### Scenario: Docker config

- **WHEN** `type` 为 `kubernetes.io/dockercfg` 或 `kubernetes.io/dockerconfigjson`
- **THEN** 对应 `.dockercfg` 或 `.dockerconfigjson` 必须存在，可由 `data` / `stringData` 提供或由 `dockerRegistry` 生成

#### Scenario: basic-auth

- **WHEN** `type` 为 `kubernetes.io/basic-auth`
- **THEN** `username`、`password` 至少一个必须存在

#### Scenario: ssh-auth 与 tls

- **WHEN** `type` 为 `kubernetes.io/ssh-auth` 或 `kubernetes.io/tls`
- **THEN** `ssh-privatekey` 或 `tls.crt`、`tls.key` 必须存在

#### Scenario: bootstrap token

- **WHEN** `type` 为 `bootstrap.kubernetes.io/token`
- **THEN** `token-id`、`token-secret` 必须存在

#### Scenario: service-account-token

- **WHEN** `type` 为 `kubernetes.io/service-account-token`
- **THEN** `metadata.annotations["kubernetes.io/service-account.name"]` 必须存在且为非空 string

#### Scenario: 必需键缺失

- **WHEN** 所选 type 的任一必需键缺失
- **THEN** 渲染中断

### Requirement: dockerRegistry 凭据简写

系统 MUST 支持可选的根级 `dockerRegistry` object，仅在 `type` 为 `kubernetes.io/dockercfg` 或 `kubernetes.io/dockerconfigjson` 时生效；其他 `type` MUST 忽略该字段，且该字段本身 MUST NOT 进入输出。`dockerRegistry` 缺失、为 `null`、空字符串或空对象时 MUST 按未提供处理。

`registry`、`username`、`password` MUST 为非空 string；`email` MUST 为可选 string，缺失时 MUST 使用空字符串。字符串值 MUST 按 YAML 标量语义解码；`registry`、`username`、`email` MUST 去除首尾空白后使用，`password` MUST 保留原值。在生效的 `type` 下，`dockerRegistry` 非 object、缺少 `registry` / `username` / `password`、必填字段为空或任意字段非 string 时 MUST 中断。

系统 MUST 以 Base64 编码的 `username:password` 生成 `auth`。`kubernetes.io/dockercfg` MUST 生成 `.dockercfg`，其值为以 registry 为键、包含 `username` / `password` / `email` / `auth` 的凭据 map，不包含 `auths` 外层；`kubernetes.io/dockerconfigjson` MUST 生成 `.dockerconfigjson`，其值为 `auths` 包裹的同一凭据 map。生成值 MUST 写入 `data` 并随 `data` 统一 Base64 编码；同一 `data` 中的其他键 MUST 保留，生成键 MUST 满足对应 type 的必需键校验。

`dockerRegistry` MUST 与 `.dockercfg`、`.dockerconfigjson` 互斥；任一默认键出现在 `data` 或 `stringData` 时 MUST 中断。

#### Scenario: dockerconfigjson 生成

- **WHEN** `type` 为 `kubernetes.io/dockerconfigjson` 且提供 `dockerRegistry`
- **THEN** `.dockerconfigjson` 以 Base64 编码输出，解码后包含 `auths` 和对应 registry 的 `username`、`password`、`email`、`auth`

#### Scenario: dockercfg 生成

- **WHEN** `type` 为 `kubernetes.io/dockercfg` 且提供 `dockerRegistry`
- **THEN** `.dockercfg` 以 Base64 编码输出，解码后为以 registry 为键的凭据 map，不包含 `auths`

#### Scenario: email 默认

- **WHEN** `dockerRegistry` 未提供 `email`
- **THEN** 生成 JSON 中的 `email` 为空字符串

#### Scenario: 与默认键互斥

- **WHEN** `type` 为 `kubernetes.io/dockercfg` 或 `kubernetes.io/dockerconfigjson`，且 `dockerRegistry` 与 `.dockercfg` 或 `.dockerconfigjson` 同时出现
- **THEN** 渲染中断

#### Scenario: 结构非法

- **WHEN** `type` 为 `kubernetes.io/dockercfg` 或 `kubernetes.io/dockerconfigjson`，且 `dockerRegistry` 不是 object，或 `registry`、`username`、`password` 缺失、为空或不是 string
- **THEN** 渲染中断

#### Scenario: 其他 type

- **WHEN** `type` 不是 `kubernetes.io/dockercfg` 或 `kubernetes.io/dockerconfigjson` 且提供 `dockerRegistry`
- **THEN** `dockerRegistry` 被忽略，不产生输出

### Requirement: immutable

系统 MUST 支持可选 boolean `immutable`。显式 `false` MUST 输出 `immutable: false`；非 boolean 或非 `true`/`false` 字符串 MUST 中断。

#### Scenario: true 与 false

- **WHEN** 输入 `immutable` 为 `true` 或 `false`
- **THEN** 输出对应布尔值

#### Scenario: 非法 immutable

- **WHEN** 输入 `immutable` 不是 boolean 或 `true`/`false` 字符串
- **THEN** 渲染中断

## 非目标

- 不创建或校验集群中的 Secret。
- 不校验 Secret 在 Pod、Volume 或 env 中的消费方式。
- 不校验用户提供的 `.dockercfg` / `.dockerconfigjson` JSON 内容、TLS 证书与私钥匹配、bootstrap token 的 expiration/usage 值格式。
- 不校验 `dockerRegistry` 生成的 JSON 语义、registry 可达性或凭据有效性。
- 不校验 1MiB 大小限制。
- 不处理服务端 apply 的 `stringData` 合并语义。
- 不采用旧模板的 `data.serviceAccount`、`kubernetes.io/service-account-name` 快捷输入，也不采用 `data.server` / `data.username` / `data.password` / `data.email` 内联凭据；凭据简写仅支持根级 `dockerRegistry`。
- 不引入配置级 `key` 语义；文件引用固定使用 `filePath` / `fieldPaths`。
- 不对额外键做 type 白名单限制。
- 不输出 status、文档分隔符或其他资源。
