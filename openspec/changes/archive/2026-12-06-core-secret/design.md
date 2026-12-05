# core.secret 设计

## 技术目标

- capability：`core.secret`
- artifact-type：Helm library template
- target：`templates/api-resources/Core/_Secret.tpl`

## 设计决策

### Decision: 根上下文与固定资源身份

- requirements：`固定资源身份与字段顺序`
- choice：新增 `core.secret`，直接消费可写根上下文；设置 `_kind`、`_rkind` 为 `Secret`，移除 `_pkind`；固定输出 `apiVersion`、`kind`、`data`、`immutable`、`metadata`、`stringData`、`type`。
- rationale：与 `core.configMap` 及现有资源模板一致；字段顺序由 draft 确认。

### Decision: metadata 委托

- requirements：`metadata 与名称`
- choice：委托 `definitions.objectMeta` 渲染 metadata；解析其 YAML 输出，错误或空输出中断；metadata 在 `immutable` 后、`stringData` 前输出。
- rationale：用户明确要求与 `core.configMap` 一致；名称、labels、annotations、namespace 规则由共享能力拥有。

### Decision: type 默认与归一化

- requirements：`type 选择与校验`
- choice：允许值固定为 8 个官方拼写；用根上下文 `type`/`typeAlias` 的存在性区分缺失与显式空值；缺失时使用 `Opaque`；存在时用 `base.get`、`base.string.normalize`、`base.string.enum` 归一化，空值、`null`、非 string 或未命中时中断；`type` 始终输出且位于字段末尾。
- rationale：项目枚举规则要求大小写不敏感归一化；用户确认该行为；显式空值按 draft 中断。

### Decision: data 与 stringData 来源和条目校验

- requirements：`data 与 stringData 来源和条目校验`
- choice：新增 `core.secret.entries` helper，按 `*FileRefs` > 内联字段解析来源；`*FileRefs` 有有效结果时取代内联字段，无结果时回退；空对象结果视为有效结果并省略字段，不回退内联字段；逐项校验键为 string 且匹配 `K8S.DATA_KEY`，值为 string；主模板在解析后检查 `data`/`stringData` 同名键。
- rationale：复用 `core.configMap.entries` 的来源处理模式；`K8S.DATA_KEY` 已存在并经测试匹配官方 Secret 键字符集；避免新增公共常量或修改 ConfigMap。

### Decision: data 编码与 stringData 明文

- requirements：`data 与 stringData 来源和条目校验`
- choice：`data` 在条目校验后调用 `base.map.b64enc`，再解析编码结果并用 `base.map` 渲染；`stringData` 直接使用 `base.map` 渲染。
- rationale：用户要求 `data` 值统一 Base64；`base.map.b64enc` 是现有共享编码能力，避免重复实现。

### Decision: type 专属必需键

- requirements：`type 专属必需键`
- choice：在 `data`/`stringData` 合并键集合上校验；`Opaque` 无要求；`dockercfg`、`dockerconfigjson`、`ssh-auth` 分别要求 `.dockercfg`、`.dockerconfigjson`、`ssh-privatekey`；`basic-auth` 要求 `username`/`password` 至少一个；`tls` 要求 `tls.crt`、`tls.key`；`bootstrap.kubernetes.io/token` 要求 `token-id`、`token-secret`；`service-account-token` 单独校验 `metadata.annotations["kubernetes.io/service-account.name"]`；额外键保留；`dockercfg` / `dockerconfigjson` 的必需键可由 `dockerRegistry` 生成。
- rationale：以 Kubernetes 1.36+ 官方文档为准；用户确认 type 互斥但额外键不拒绝。

### Decision: dockerRegistry 凭据简写

- requirements：`dockerRegistry 凭据简写`、`type 专属必需键`
- choice：仅在 `dockercfg` / `dockerconfigjson` 下处理根级 `dockerRegistry`；`base.get` + `fromYaml` 恢复，`base.string.normalize` 解码 `registry` / `username` / `password` / `email`，前三项空值中断，`email` 缺失取空字符串；`registry`、`username`、`email` trim，`password` 保留；`auth` 用 `b64enc (printf "%s:%s" ...)`；`toJson` 生成 `.dockercfg` 的 registry map 或 `.dockerconfigjson` 的 `auths` map；生成键写入 `data` 后统一走 `base.map.b64enc`；在合并键集合上与 `.dockercfg` / `.dockerconfigjson` 互斥；其他 type 忽略。
- rationale：用户确认字段结构、`email` 默认与互斥；`dockercfg` 使用 legacy 格式（不带 `auths`），`dockerconfigjson` 使用标准 `auths` 格式；复用 Helm 内置 `b64enc` / `toJson`，不新增公共模板。

### Decision: immutable

- requirements：`immutable`
- choice：用 `base.get` 读取原始值，经 `base.scalar.bool` 归一化后由 `base.field` + `base.bool` 输出；显式 `false` 也输出。
- rationale：与 `core.configMap` 的已实现行为一致，复用现有布尔归一化能力。

### Decision: 错误边界

- requirements：`type 选择与校验`、`data 与 stringData 来源和条目校验`、`type 专属必需键`、`dockerRegistry 凭据简写`、`immutable`、`metadata 与名称`
- choice：主模板错误使用 `[core.secret] <字段>: <原因>`；helper 错误使用 `[core.secret.entries] <字段>: <原因>`；依赖错误原样传播。
- rationale：遵循项目统一失败消息格式，便于定位字段和原因。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, 点分路径, 选项 dict]`；选项使用 `alias`、`required` 等既有键。
- output：YAML 字符串；可选路径缺失时输出空内容；非法选项或必填缺失时中断。
- ownership：取值与来源优先级由 `base.get` 负责；`core.secret` 负责字段默认值、空值语义和业务校验。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list [key, value, 渲染模板, 允许值列表]`。
- output：YAML 字段片段；渲染模板、枚举或类型非法时中断。
- ownership：字段渲染与枚举校验由 `base.field` 负责；调用方完成来源解析、空值判断和归一化。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：map。
- output：YAML map；非 map 时中断。
- ownership：map 类型门禁与 YAML 渲染；不负责键值业务语义。

### Dependency: `base.map.b64enc`

- availability：`existing`
- source：`templates/base/_collection.tpl`
- operation：`consume`
- input：map，值为 string、int、float64 或 bool。
- output：值为 Base64 字符串的 YAML map；非 map、nil、map/slice 值时中断。
- ownership：只负责值编码；`core.secret` 在调用前完成 string 校验和条目来源处理。

### Dependency: `base.fileRefs`

- availability：`existing`
- source：`templates/base/_fileRefs.tpl`
- operation：`consume`
- input：`list [上下文, *FileRefs 原始 YAML 字符串]`；条目支持 array 或 map，`filePath` 必填，`fieldPaths` 可选。
- output：合并后的 YAML 字符串；无有效项时为空内容；路径、文件内容、字段路径或合并失败时中断。
- ownership：文件读取、路径边界、字段提取和合并由 `base.fileRefs` 负责；`core.secret` 负责来源优先级、回退和字段级校验。

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：任意占位值。
- output：YAML 常量 Map。
- ownership：常量定义由 `base.env` 负责；本 change 复用 `K8S.DATA_KEY`，不新增常量。

### Dependency: `base.string.normalize`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：YAML 标量文本。
- output：解码后的 string；空输入返回空字符串；非 string 或非法标量时中断。
- ownership：YAML 标量解码；调用方负责 trim 和枚举归一化。

### Dependency: `base.string.enum`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`list [string, 允许值列表]`。
- output：允许值列表中的官方拼写；未命中或参数非法时中断。
- ownership：大小写不敏感枚举归一化；调用方负责先完成 YAML 解码和 trim。

### Dependency: `base.scalar.bool`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：raw string 或 `list [raw, insensitive]`。
- output：`true`/`false` 文本或空字符串；非法输入时中断。
- ownership：YAML 标量解码与布尔归一化；调用方负责字段生效判断。

### Dependency: `base.bool`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：bool 或字面量字符串 `true`/`false`。
- output：布尔文本；非法输入时中断。
- ownership：布尔类型门禁；通过 `base.field` 作为渲染模板使用。

### Dependency: `base.string`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：string。
- output：非空字符串；非法类型或空字符串时中断。
- ownership：字符串类型门禁；通过 `base.field` 作为 `type` 的渲染模板使用。

### Dependency: `base.isFromYamlError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` 返回值。
- output：错误 map 时返回 `true`，否则返回 `false`。
- ownership：只识别 Helm 的 YAML 错误形态，不解析错误内容。

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：上下文 map，包含 `_kind`/`_rkind`、`name`、`fullname`、`generateName`、`labels`、`annotations`、`namespace` 等。
- output：ObjectMeta YAML 字段片段；非法或空输出时由调用方中断。
- ownership：名称、labels、annotations、namespace 规则由共享能力负责；`core.secret` 负责错误处理、必填空输出检查和输出位置。

## 代码边界

### `templates/api-resources/Core/_Secret.tpl`

- access：`write`
- operations：`add` `core.secret`、`add` `core.secret.entries`
- writable-scopes：`define "core.secret"`、`define "core.secret.entries"`

### 读取边界

| 文件 | access | operations |
|---|---|---|
| `templates/base/_get.tpl` | `read` | `consume` `base.get` |
| `templates/base/_field.tpl` | `read` | `consume` `base.field` |
| `templates/base/_types.tpl` | `read` | `consume` `base.map`、`base.bool`、`base.string` |
| `templates/base/_collection.tpl` | `read` | `consume` `base.map.b64enc` |
| `templates/base/_fileRefs.tpl` | `read` | `consume` `base.fileRefs` |
| `templates/base/_env.tpl` | `read` | `consume` `base.env` 的 `K8S.DATA_KEY` |
| `templates/base/_convert.tpl` | `read` | `consume` `base.string.normalize`、`base.string.enum`、`base.isFromYamlError` |
| `templates/base/_scalar.tpl` | `read` | `consume` `base.scalar.bool` |
| `templates/api-resources/Definitions/_ObjectMeta.tpl` | `read` | `consume` `definitions.objectMeta` |

## 验证设计

- 最小有效输入：仅 `name`，验证固定 `apiVersion`/`kind`、`metadata.name`、默认 `type: "Opaque"` 和字段顺序。
- 较完整有效输入：8 种 `type` 的必需键、`data`/`stringData`、`immutable` true/false、labels/annotations/namespace、type 大小写变体、额外键保留。
- 文件引用：`dataFileRefs`/`stringDataFileRefs` 的 array/map、`filePath`/`fieldPaths`、有效结果优先、无结果回退、空对象省略。
- dockerRegistry：两种 docker type 的 JSON 形态、`auth`、`email` 默认空字符串、Base64 输出、与默认键互斥、非法结构、其他 type 忽略。
- 关键失败输入：非法 type（空字符串、null、非 string、未命中）、缺必需键、`data`/`stringData` 同名键、非法键、非 string 值、非 object 来源、非法 file refs、缺名称、非法 metadata、非法 immutable、`service-account-token` 缺少 annotation。
