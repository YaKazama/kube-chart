---
change-id: core-secret
updated_at: "2026-12-05T16:32:27Z"
---

# core.secret

## 目标

- 新增 `core.secret`，渲染 Kubernetes `core/v1 Secret`。
- 覆盖 8 种内置 `type`，按所选 type 校验 `data` / `stringData` 的必需键。

## 需求

- 上下文为 `.`，能力直接消费根上下文。
- `metadata.name` 必填；名称规则与 `core.configMap` 一致，完全委托 `definitions.objectMeta`，底层使用 `base.name`，`fullname` 自动处理；`name`、`fullname`、`generateName` 均无法生成名称时中断。
- `apiVersion` 固定为 `v1`，`kind` 固定为 `Secret`；设置 `_kind` 与 `_rkind` 为 `Secret`。
- 除名称外其余字段可选；`labels`、`annotations`、`namespace` 等 metadata 字段由 `definitions.objectMeta` 处理。
- `type` 为可选 string，只接受 8 个内置值；缺失时显式渲染 `type: "Opaque"`：
  - `Opaque`
  - `kubernetes.io/service-account-token`
  - `kubernetes.io/dockercfg`
  - `kubernetes.io/dockerconfigjson`
  - `kubernetes.io/basic-auth`
  - `kubernetes.io/ssh-auth`
  - `kubernetes.io/tls`
  - `bootstrap.kubernetes.io/token`
- 只要提供 `type`，就必须是上述 8 个值之一；空字符串、`null`、非 string 和任何其他字符串（包括自定义 type）都中断报错。
- 同一个 Secret 只能使用一种 `type`；不同 type 的规则互斥，只应用所选 type 的必需键规则。
- `data` 为可选 object：键、值都必须是 string；键必须匹配 Secret 键字符集；值在最终渲染时统一 Base64 编码。
- `stringData` 为可选 object：键、值都必须是 string；键必须匹配 Secret 键字符集；值按明文输出。
- `data` 与 `stringData` 出现同名键时中断。
- `dataFileRefs`、`stringDataFileRefs` 为可选 array 或 map，条目使用 containers `*FileRefs` 的 `filePath` / `fieldPaths` 语义；有效结果优先于同名内联字段，无有效结果时回退内联字段。
- 类型要求的数据键按 `data` 与 `stringData` 合并后的键集合校验；两个字段可分别提供部分必需键。
- `kubernetes.io/service-account-token` 的 annotation 约束单独校验，不属于 `data` / `stringData` 键集合。
- `dockerRegistry` 为可选 object，仅在 `type` 为 `kubernetes.io/dockercfg` 或 `kubernetes.io/dockerconfigjson` 时生效；`registry`、`username`、`password` 为必填非空 string，`email` 为可选 string，缺失时使用 `""`。
- `dockerRegistry` 生成对应 `data` 键：`dockercfg` 使用 `.dockercfg`（legacy registry map），`dockerconfigjson` 使用 `.dockerconfigjson`（`auths` 包裹）；`auth` 为 `base64(username:password)`；生成值随 `data` 统一 Base64 编码。
- `dockerRegistry` 与 `.dockercfg`、`.dockerconfigjson` 互斥；同时出现时中断。其他 `type` 下忽略 `dockerRegistry`。
- 输出字段顺序固定为：`apiVersion → kind → data → immutable → metadata → stringData → type`。
- 非法 `type`、非法字段类型、非法键、非法 file refs、缺失类型必需键、`data`/`stringData` 同名键都中断渲染并给出明确错误。
- 额外键不因 type 不同而拒绝；只校验所选 type 的必需键。

## 期望输入格式

- 根上下文平面字段；`name`、`fullname`、`generateName`、`labels`、`annotations`、`namespace`、`type`、`data`、`stringData`、`dataFileRefs`、`stringDataFileRefs`、`dockerRegistry`、`immutable` 均位于根层。
- `data` / `stringData` 为 object；`dataFileRefs` / `stringDataFileRefs` 为 array 或 map。
- `dockerRegistry` 为 object，可含 `registry`、`username`、`password`、`email`；`email` 可省略。

## 约束

- `type` 只接受 8 个内置值；空字符串、`null`、非 string 和任何自定义 type 字符串都中断，不回退 `Opaque`。
- 键校验复用 `K8S.DATA_KEY`；已用 `helm template` 验证其匹配官方 Secret 键字符集 `^[-._a-zA-Z0-9]+$`，并拒绝空键、空格、`/` 与非 ASCII 字符；不新增正则。
- `K8S.DATA_KEY` 允许 `.`、`..`、`..foo` 等字符集内键；官方 Secret 文档未禁止这些键。
- `*FileRefs` 使用 containers 的 `filePath` / `fieldPaths` 语义，不复用旧模板的 `key` 语义。
- `data` 值统一 Base64 编码；`stringData` 值不编码。
- `immutable` 为可选 boolean；显式 `false` 也按布尔值输出，与 `core.configMap` 保持一致。
- `data` / `stringData` 缺失、为 null 或空字符串时按未提供处理；空对象不输出。
- `dockerRegistry` 缺失、为 null、空字符串或空对象时按未提供处理。
- `dockerRegistry` 的 `registry`、`username`、`email` 去除首尾空白后使用，`password` 保留原值；非 string 值中断。
- 非法输入直接中断，不自动修正、忽略或降级。

## 类型必需键

| type | 必需键或约束 | 额外键 |
|---|---|---|
| `Opaque` | 无 | 允许 |
| `kubernetes.io/service-account-token` | `metadata.annotations["kubernetes.io/service-account.name"]` 必填；`token` 由控制器填充 | 允许 |
| `kubernetes.io/dockercfg` | `.dockercfg` | 允许 |
| `kubernetes.io/dockerconfigjson` | `.dockerconfigjson` | 允许 |
| `kubernetes.io/basic-auth` | `username`、`password` 至少一个 | 允许 |
| `kubernetes.io/ssh-auth` | `ssh-privatekey` | 允许 |
| `kubernetes.io/tls` | `tls.crt`、`tls.key` | 允许 |
| `bootstrap.kubernetes.io/token` | `token-id`、`token-secret`；可选 `description`、`expiration`、`auth-extra-groups`、`usage-bootstrap-*` | 允许 |

- 数据类必需键可在 `data` 或 `stringData` 中提供，校验按两者合并后的键集合进行。
- `dockercfg` / `dockerconfigjson` 的必需键也可由 `dockerRegistry` 生成。
- `stringData` 对所有 type 均允许；不沿用旧模板只允许三种 type 的限制。

## 非目标

- 不创建或校验集群中的 Secret。
- 不校验 Secret 在 Pod、Volume 或 env 中的消费方式。
- 不校验用户提供的 `.dockercfg` / `.dockerconfigjson` JSON 内容、TLS 证书与私钥匹配、bootstrap token 的 expiration/usage 值格式。
- 不校验 `dockerRegistry` 生成的 JSON 语义、registry 可达性或凭据有效性。
- 不校验 1MiB 大小限制。
- 不处理服务端 apply 的 `stringData` 合并语义。
- 不采用旧模板的 `data.serviceAccount`、`kubernetes.io/service-account-name` 快捷输入，也不采用 `data.server` / `data.username` / `data.password` / `data.email` 内联凭据；凭据简写仅支持根级 `dockerRegistry`。
- 不对额外键做 type 白名单限制。
- 不输出 status、文档分隔符或其他资源。

## 验收

- 8 种 `type` 在提供各自必需键时渲染通过；缺必需键、非法键、非法值类型时失败。
- `type` 缺失时输出 `type: "Opaque"`；提供空字符串、`null`、非 string 或 8 个内置值之外的字符串时失败。
- `data` 值完成 Base64 编码；`stringData` 值保持明文。
- `data` 与 `stringData` 同名键时失败。
- `dataFileRefs` / `stringDataFileRefs` 的 `filePath` / `fieldPaths` 行为与 containers 一致。
- 输出字段顺序固定为 `apiVersion → kind → data → immutable → metadata → stringData → type`。
- `apiVersion`、`kind` 固定；`_kind`、`_rkind` 均为 `Secret` 且不进入输出。
- metadata 名称规则与 `core.configMap` 一致；`name`、`fullname`、`generateName` 均无法生成名称时失败。
- `kubernetes.io/service-account-token` 缺少 `kubernetes.io/service-account.name` annotation 时失败。
- `dockerRegistry` 在两种 docker type 下生成正确 JSON 与 Base64；`email` 缺省为 `""`；与默认键同时出现时失败；其他 type 下不生效。
- 额外键原样保留。

## 参考

- Secret 类型与必需键：<https://kubernetes.io/docs/concepts/configuration/secret/#secret-types>
- Secret API 字段顺序：<https://kubernetes.io/docs/reference/kubernetes-api/config-and-storage-resources/secret-v1/>
- 旧 v1.34 实现：<https://git.12334.host/kazama/kube-chart/src/branch/release/v1.34/templates/api-resources/ConfigStorage/_Secret.tpl>

## 已确认决策

- 字段顺序：`apiVersion → kind → data → immutable → metadata → stringData → type`。
- type 规则：以 Kubernetes 1.36+ 官方文档为准；同一个 Secret 只能使用一种 type；不同 type 只校验各自的必需键。
- 键正则：复用 `K8S.DATA_KEY`，不新增。
- `data` / `stringData` 同名键：中断报错。
- 缺省 type：仅缺失时显式渲染 `Opaque`；提供空字符串、`null`、非 string 或 8 个内置值之外的字符串都中断。
- metadata.name：委托 `definitions.objectMeta`，与 `core.configMap` 一致。
- 控制字段：同时设置 `_kind` 与 `_rkind` 为 `Secret`。
- 空值处理：`data` / `stringData` 缺失、null 或空字符串按未提供处理；空对象不输出。
- `immutable`：显式 `false` 也输出。
- `dockerRegistry`：确认字段结构、`email` 默认空字符串和与 `.dockercfg` / `.dockerconfigjson` 互斥；`auth` 与 JSON 形态按 Kubernetes 对应格式生成。
- 非目标：不校验 JSON 内容、TLS 匹配、bootstrap token 值格式、1MiB 限制和 server-side apply 合并语义。
