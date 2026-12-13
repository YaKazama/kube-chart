---
change-id: networking-ingress-class
updated_at: "2026-12-13T09:21:11Z"
---

# networking.ingressClass 顶层模板

## 目标

- 新增顶层模板 `networking.ingressClass`，以当前上下文 `.` 渲染 IngressClass。
- 一并新增 `networking.ingressClassSpec` 与 `definitions.ingressClassParametersReference`。
- 在已存在的 `definitions.objectMeta` 中按既有集群级资源模式处理 `IngressClass` 的 namespace。

## 需求

### 顶层模板 `networking.ingressClass`

- `apiVersion` 固定为 `networking.k8s.io/v1`，`kind` 固定为 `IngressClass`。
- 按官方字段顺序输出 `metadata` 与 `spec`，两者均以 `.` 透传上下文渲染；不输出 `status` 或其他字段。
- `metadata` 以 `.` 直接委托 `definitions.objectMeta`，由该模板按 `IngressClass` 身份省略 `namespace`；本层不做 `omit`。
- 校验 `metadata` 的 YAML 解析错误、空输出与 `name` 是否存在；`spec` 校验解析错误与空输出，为空时中断渲染。

### `definitions.objectMeta`（修改）

- 在集群级排除列表中新增 `IngressClass`，与 `Namespace`、`ClusterRole`、`ClusterRoleBinding`、`CertificateSigningRequest`、`ClusterTrustBundle`、`IPAddress` 同列，省略 `namespace`。
- 同步更新模板头部行为说明。
- `IngressClass` 名称使用默认 `name` 模式（RFC1035、最多 63 字符），不新增专用模式。

### `networking.ingressClassSpec`

- `controller`：必填非空字符串，以带引号标量输出；不额外校验 `<domain>/<path>` 形式或 250 字符上限。
- `parameters`：可选；缺失或 null 时不输出 `parameters` 块。
- 承担唯一归一层：原生 map 与抽象 string 统一归一化为 map，完成类型校验、`scope` 大小写规范化与 `namespace`/`scope` 规则校验后，以 map 委托 `definitions.ingressClassParametersReference`。
- 显式空串或纯空白串、空 map 中断渲染；`parameters` 为 string/map 以外的类型中断渲染。

### `definitions.ingressClassParametersReference`

- 只接受 map，按官方字段顺序输出 `apiGroup`、`kind`、`name`、`namespace`、`scope`。
- `name`、`kind` 必填；五字段中任一取值非 string 中断渲染。
- `apiGroup` 可选，为空时不输出。
- `scope` 取值仅 `cluster` / `namespace`（大小写不敏感），输出统一规范化为 `Cluster` / `Namespace`；缺失时不输出 `scope`（由 API 服务端默认 `Cluster`）。
- `scope` 为 `Namespace` 时 `namespace` 必填；`scope` 为 `Cluster` 或未提供 `scope` 时 `namespace` 必须不设置；违反时中断渲染。
- `apiGroup`、`namespace`、`scope` 显式空串或纯空白时中断渲染；缺失或 null 视为未设置。
- 忽略五个字段以外的未知键，不输出、不中断。

### 抽象 string 解析

- 分隔符为逗号或空格，等价且可混用，按 `[\s,]+` 切分。
- token 数必须为 2 至 5；少于 2（`name`、`kind` 必填）或多于 5 中断渲染。
- 位置消歧：第 3 个 token 大小写不敏感匹配 `cluster|namespace` 时即为 `scope`，第 4 个为 `namespace`，第 5 个必须不存在；否则第 3 个为 `apiGroup`，第 4 个必须匹配 `scope`，第 5 个为 `namespace`。
- 未出现的字段取空字符串，之后按上述字段规则校验。

## 期望输入格式

### 原生 map

```yaml
controller: string
parameters:
  apiGroup: string
  kind: string
  name: string
  namespace: string
  scope: string
```

### 抽象格式

```yaml
controller: string
parameters: string
```

## 约束

- 父模板负责归一化：`parameters` 的 string/map 形态差异不得下推到 `definitions.ingressClassParametersReference`。
- 新模板位于 `templates/api-resources/` 下，命名空间与目录名一致：`Networking/_IngressClass.tpl`、`Networking/_IngressClassSpec.tpl`、`Definitions/_IngressClassParametersReference.tpl`。

## 非目标

- 不修改 `definitions.objectMeta` 中 `IngressClass` 以外的既有行为。
- 不输出 `status`，不做服务端默认值的本地补全。

## 验收

- 三个新模板存在，`networking.ingressClass` 以 `.` 上下文调用 `definitions.objectMeta` 与 `networking.ingressClassSpec`。
- 渲染结果包含固定 `apiVersion`、`kind`，以及 `metadata`（无 `namespace`）与 `spec`。
- `definitions.objectMeta` 在 `IngressClass` 身份下省略 `namespace`，其他资源身份不受影响。
- `parameters` 同时接受原生 map 与抽象 string，且两种形态产生等价 map 输入。
- 抽象 string 支持空格、逗号及混合分隔符，并能解析 `name`、`kind`、`apiGroup`、`scope`、`namespace`。
- `scope` 为 `Namespace` 缺少 `namespace`、`scope` 为 `Cluster` 或缺失却提供 `namespace`、显式空串、空 map、非法 token 数均导致渲染失败。

## 开放问题

- 无。
