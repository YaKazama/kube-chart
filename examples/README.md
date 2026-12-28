# 稳定样例

本目录保存已实现、已验证的稳定样例与结构参考。

## 公共说明

- 取值顺序由 `base.get` 统一维护：上下文自身 > `.Context` > `.Values` > `.Values.global`；同一数据源内，`_alias` 映射表项 > 非空 `<key>Alias` > `<key>`，空别名回退规范键，别名不跨数据源。`_alias` 声明在数据源根（对象 map）内，键为相对该根的规范点分路径，值为候选路径 `<path>` 或列表 `[<path>, ...]`，候选按顺序取首个非空值且单跳解析。因此任意字段都可放在 `.Values` 或 `.Values.global`，只是优先级更低。

```yaml
# 资源根或容器等对象 map 内声明显式别名：name 优先读取 releaseName；replicas 依次尝试 desiredReplicas、scale.replicas。
_alias:
  name: releaseName
  replicas:
    - desiredReplicas
    - scale.replicas
```

- 结构参考文件只声明每个键的可用类型（如 `<string>`、`<integer>`、`"<string | object>"`），不写具体取值，因此不能直接作为 values 渲染；渲染验证使用等价的具体取值。
- 注释按统一约定描述：值位置写类型；抽象字符串或数组用 `<占位> [可选占位]`，并写明分隔符、枚举与示例；校验只写结论（如 RFC1035、≤ 63），不写正则。
- 所有 boolean 字段遵循统一规则：接受原生 boolean 或任意大小写字符串 `true` / `false`，归一化为小写布尔值；显式 `false` 也输出；缺失、`null`、空字符串与仅空白字符串视为未设置并省略；其他取值、类型或非法字符串中断。

## `chart.render`

`chart.render` 是特殊入口模板，按目标模板名称调用命名模板，并在调用前把调用方传入的值原样注入 `.Context`。

### 调用方式

入参为 list：目标模板名称（非空 string）、上下文（map）、可选值；允许 2 或 3 项。

```gotemplate
{{- include "chart.render" (list "apps.deployment" . .Values.Deployment) -}}
```

### 注意事项

- 值存在且非 `nil` 时原样写入 `.Context`，保持原生类型；`false`、`0`、空字符串、空集合等假值也会注入。值省略或为 `nil` 时不写入 `.Context`，保留上下文原有状态。
- 值支持任意类型，直传使用，不做路径解析或二次取值；省略值适用于上下文已具备所需字段或目标模板本身不依赖 `.Context` 的场景。
- 参数非法（非 slice、项数不是 2 或 3、目标模板名非 string 或为空、上下文非 map）时中断渲染，失败信息带 `[chart.render]` 前缀。
- 不拷贝上下文，直接作用于传入的上下文；独立模板文件之间 `.` 不共享，同一模板文件内重复调用时请分别使用独立上下文或避免依赖上一次写入的 `.Context` 残留状态。

## `apps.deployment`

[`Deployment.yaml`](k8s/Deployment.yaml) 是 `apps.deployment` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Deployment`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.Deployment -}}
{{- include "apps.deployment" . -}}
```

### 注意事项

- 容器等嵌套结构也会回退到 `.Context`、`.Values` 取值，Pod 级同名字段（如 `securityContext`、`restartPolicy`、`resources`）会成为容器级默认值；不需要继承时请在容器内显式定义。
- 注释标注了每个键的优先级与枚举值；抽象字符串与字符串数组按公共约定描述写法。
- 不包含原生 Kubernetes Deployment map，不需要 `apiVersion`、`kind`、`metadata`、`spec`、`template` 外层包装。

## `apps.daemonSet`

[`DaemonSet.yaml`](k8s/DaemonSet.yaml) 是 `apps.daemonSet` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.DaemonSet`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.DaemonSet -}}
{{- include "apps.daemonSet" . -}}
```

### 注意事项

- 容器等嵌套结构也会回退到 `.Context`、`.Values` 取值，Pod 级同名字段（如 `securityContext`、`restartPolicy`、`resources`）会成为容器级默认值；不需要继承时请在容器内显式定义。
- 注释标注了每个键的优先级与枚举值；抽象字符串与字符串数组按公共约定描述写法。
- `updateStrategy` 支持字符串简写与原生对象；`type` 取值为 `RollingUpdate` 或 `OnDelete`，`type` 为 `OnDelete` 时忽略 `rollingUpdate`。
- 不包含原生 Kubernetes DaemonSet map，不需要 `apiVersion`、`kind`、`metadata`、`spec`、`template` 外层包装。

## `apps.replicaSet`

[`ReplicaSet.yaml`](k8s/ReplicaSet.yaml) 是 `apps.replicaSet` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ReplicaSet`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.ReplicaSet -}}
{{- include "apps.replicaSet" . -}}
```

### 注意事项

- 容器等嵌套结构也会回退到 `.Context`、`.Values` 取值，Pod 级同名字段（如 `securityContext`、`restartPolicy`、`resources`）会成为容器级默认值；不需要继承时请在容器内显式定义。
- `minReadySeconds` 与 `replicas` 的显式 `0` 均保留。
- 不包含原生 Kubernetes ReplicaSet map，不需要 `apiVersion`、`kind`、`metadata`、`spec`、`template` 外层包装。

## `apps.statefulSet`

[`StatefulSet.yaml`](k8s/StatefulSet.yaml) 是 `apps.statefulSet` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.StatefulSet`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.StatefulSet -}}
{{- include "apps.statefulSet" . -}}
```

### 注意事项

- 容器等嵌套结构也会回退到 `.Context`、`.Values` 取值，Pod 级同名字段（如 `securityContext`、`restartPolicy`、`resources`）会成为容器级默认值；不需要继承时请在容器内显式定义。
- `serviceName` 必填；`ordinals` 支持 integer 与 `{start: <integer>}` 两种形态，`start` 不得大于 `replicas`（缺失时按 1）。
- `persistentVolumeClaimRetentionPolicy` 与 `updateStrategy` 支持字符串简写与原生对象；`updateStrategy.type` 为 `OnDelete` 时忽略 `rollingUpdate`。
- `volumeClaimTemplates` 每个元素以父模板嵌入形态渲染，只输出 `metadata` 与 `spec`；`metadata` 必填且只接受 `name`、`pvcAnnotations`、`pvcLabels`，其余字段忽略；`spec` 只识别 `PersistentVolumeClaimSpec` 的九个字段，全部无有效输出时中断。
- 不包含原生 Kubernetes StatefulSet map，不需要 `apiVersion`、`kind`、`metadata`、`spec`、`template` 外层包装。

## `apiregistration.apiService`

[`APIService.yaml`](k8s/APIService.yaml) 是 `apiregistration.apiService` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.APIService`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.APIService -}}
{{- include "apiregistration.apiService" . -}}
```

### 注意事项

- 不包含原生 Kubernetes APIService map，不需要 `apiVersion`、`kind`、`metadata`、`spec` 外层包装。
- `spec` 必填，`group`、`groupPriorityMinimum`、`version`、`versionPriority` 为必填字段；`caBundle`、`insecureSkipTLSVerify`、`service` 缺失或为空时不输出；`insecureSkipTLSVerify` 为 boolean，显式 `false` 也输出，大小写不敏感归一化为小写布尔值。
- `name` 支持点分小写名称；名称含 `.` 时必须显式提供 `labels`，否则默认 name 标签不符合 RFC1035。
- `service` 支持原生对象与字符串简写 `<name> [namespace] [port]`，两种写法等价且二选一，不能混用；`namespace` 归一化为小写，缺失时不回退为 `default`。
- `metadata.namespace` 缺失或为空时按 `default` 输出；APIService 通常为集群级资源，一般省略该字段。

## `autoscaling.horizontalPodAutoscaler`

[`HorizontalPodAutoscaler.yaml`](k8s/HorizontalPodAutoscaler.yaml) 是 `autoscaling.horizontalPodAutoscaler` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.HorizontalPodAutoscaler`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.HorizontalPodAutoscaler -}}
{{- include "autoscaling.horizontalPodAutoscaler" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `behavior`、`maxReplicas`、`metrics`、`minReplicas`、`scaleTargetRef` 同层书写，不需要 `metadata`、`spec` 外层包装；`autoscaling.horizontalPodAutoscalerSpec` 也从同一层读取这五个字段，`spec` 嵌套写法不被读取。
- `metadata.name` 必填：`fullname` 与 `name` 均缺失或为空时中断；仅提供 `generateName` 无法渲染。名称按 RFC1035 标签校验，大写转为小写，下划线中断；HorizontalPodAutoscaler 为命名空间级资源，`namespace` 缺失或为空时输出 `default`。
- `behavior` 仅接受 object，缺失、`null` 或空对象时不输出，空字符串、仅空白字符串或非 object 中断；`scaleDown`、`scaleUp` 支持原生对象与抽象字符串 `<stabilizationWindowSeconds> <selectPolicy> [tolerance] policies (<type> <value> <periodSeconds>, ...)`，缺失、`null`、空对象、空字符串或仅空白字符串时不输出对应字段，非 object 非 string 中断；`policies` 关键字大小写不敏感，外层分隔符为空白或逗号，小括号内以逗号划分元素，括号内为空或格式非法时中断。
- `maxReplicas` 必填，为 1..2147483647 的整数；`minReplicas` 可选，为 0..2147483647 的整数，显式 `0` 保留，显式空字符串或仅空白字符串时中断，超过 `maxReplicas` 时中断；整数字段接受整数、无小数整数浮点与无符号十进制整数字符串，不截断小数。
- `metrics` 仅接受 object/null 数组，非数组（含空字符串、仅空白字符串）时中断；`null`、空对象与渲染为空内容的元素丢弃，清洗后为空时不输出；`type` 与五个来源字段严格一一对应，来源互斥且恰提供一个；`resource` 与 `containerResource` 支持 `<name> target <type> <值>` 与 `<container> <name> <type> <值>` 字符串简写，`external`、`object`、`pods` 仅接受原生对象。
- `scaleTargetRef` 必填，支持原生对象与 `<name> <kind> [apiVersion]` 字符串简写；`object.describedObject` 同样支持该字符串简写；`metricIdentifier.selector` 缺失、`null` 或空对象时省略，非空对象委托 `definitions.labelSelector`，`matchLabels` 必填且不得为空。
- `metricTarget` 的 `type` 与 `averageUtilization`、`averageValue`、`value` 严格对应且恰提供一个；`value`、`averageValue` 与 `tolerance` 按 Kubernetes Quantity 语法校验并保留去首尾空白后的原文，不做 canonical form、单位换算或前导零折叠。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`metadata` 内为 `annotations → generateName → labels → name → namespace`；`spec` 内为 `behavior → maxReplicas → metrics → minReplicas → scaleTargetRef`；不输出 `status`、文档分隔符或其他资源。

## `certificates.certificateSigningRequest`

[`CertificateSigningRequest.yaml`](k8s/CertificateSigningRequest.yaml) 是 `certificates.certificateSigningRequest` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.CertificateSigningRequest`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.CertificateSigningRequest -}}
{{- include "certificates.certificateSigningRequest" . -}}
```

### 注意事项

- CertificateSigningRequest 为集群级资源，模板不输出 `namespace`；输入该字段不会生效。
- `request` 与 `signerName` 必填；`request` 只校验非空字符串并原样透传，不解析 base64/PEM/ASN.1；`signerName` 按 domain-prefixed path 校验。
- `expirationSeconds` 可选，整数且 ≥ 600；缺失或 null 时不输出。
- `usages` 可选，元素按 23 个官方 KeyUsage 值大小写不敏感归一化；空数组不输出。
- 不输出 `status`，也不需要原生 Kubernetes CertificateSigningRequest map 的 `apiVersion`、`kind`、`metadata`、`spec` 外层包装。

## `certificates.clusterTrustBundle`

[`ClusterTrustBundle.yaml`](k8s/ClusterTrustBundle.yaml) 是 `certificates.clusterTrustBundle` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ClusterTrustBundle`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.ClusterTrustBundle -}}
{{- include "certificates.clusterTrustBundle" . -}}
```

### 注意事项

- ClusterTrustBundle 为集群级资源，模板不输出 `namespace`；输入该字段不会生效。
- `trustBundle` 必填，只校验非空字符串并原样透传，不解析 PEM/X.509/CA 结构。
- `signerName` 可选，非空时按 domain-prefixed path 校验，并要求 `name`/`fullname` 以其 `/` 转 `:` 形式为前缀。
- `name` 使用冒号分隔的 RFC1123 子域名序列，≤ 253，拒绝大写、下划线、内部空格与空冒号段；首尾空白会被去除。
- 不输出 `status`，也不需要原生 Kubernetes ClusterTrustBundle map 的 `apiVersion`、`kind`、`metadata`、`spec` 外层包装。

## `certificates.podCertificateRequest`

[`PodCertificateRequest.yaml`](k8s/PodCertificateRequest.yaml) 是 `certificates.podCertificateRequest` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.PodCertificateRequest`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.PodCertificateRequest -}}
{{- include "certificates.podCertificateRequest" . -}}
```

### 注意事项

- PodCertificateRequest 为命名空间级资源；`namespace` 缺失或为空时按 `default` 输出。
- `nodeName`、`nodeUID`、`podName`、`podUID`、`serviceAccountName`、`serviceAccountUID`、`signerName`、`stubPKCS10Request` 必填；UID 字段只校验非空字符串，不校验 UUID 格式。
- `signerName` 按 domain-prefixed path 校验；`stubPKCS10Request` 原样透传，不解析 base64/DER/ASN.1。
- `maxExpirationSeconds` 可选，整数区间 3600–7862400；缺失或 null 时不输出。
- `unverifiedUserAnnotations` 可选，key 必须为 domain-prefixed，value 必须为 string；空对象不输出。
- `pkixPublicKey`、`proofOfPossession` 与 `status` 不渲染；不需要原生 Kubernetes PodCertificateRequest map 的 `apiVersion`、`kind`、`metadata`、`spec` 外层包装。

## `core.configMap`

[`ConfigMap.yaml`](k8s/ConfigMap.yaml) 是 `core.configMap` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ConfigMap`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.ConfigMap -}}
{{- include "core.configMap" . -}}
```

### 注意事项

- `data` 明文输出，`binaryData` 每个值统一 Base64；两者都只接受 `object<string,string>`。
- `data` / `binaryData` 的键非空，仅 ASCII 字母、数字、`-`、`_`、`.`，且不得以 `..` 开头；不校验两者键是否重叠。
- `dataFileRefs` / `binaryDataFileRefs` 支持 array 或 map，`filePath` 相对 Chart 根目录，`fieldPaths` 缺省取文件名去掉最后一个扩展名；FileRefs 向原生字段合并，原生键优先，合并后为空时省略字段。
- `immutable` 为 boolean：接受原生 boolean 或任意大小写字符串 `true` / `false`，归一化为小写布尔值；显式 `false` 也输出；缺失、`null`、空字符串与仅空白字符串时省略。
- 输出顺序为 `apiVersion → kind → binaryData → data → immutable → metadata`；不输出 `status`。

## `core.endpoints`

[`Endpoints.yaml`](k8s/Endpoints.yaml) 是 `core.endpoints` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Endpoints`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.Endpoints -}}
{{- include "core.endpoints" . -}}
```

### 注意事项

- `metadata.name` 必须与 Service 资源同名；该约束仅写入模板注释，不做校验。
- `subsets` 支持原生对象数组、字符串数组及对象/字符串混排；`addresses` 与 `notReadyAddresses` 使用地址简写，`ports` 使用端口简写。
- 地址简写为 `<ip>[,hostname][@nodeName] [target ([apiVersion][:kind][:namespace][/name][<逗号或空格>uid][<逗号或空格>resourceVersion][<逗号或空格>fieldPath])]`；端口简写为 `<port>[/protocol][#name][@appProtocol]`。
- `addresses`、`notReadyAddresses`、`ports` 缺失、null 或空数组时不输出；非法 IP、loopback、link-local、端口越界、未知协议/分隔符或非法 name/appProtocol 中断。
- `subsets` 回收后去重、去空，并保持首次出现顺序；输出顺序为 `apiVersion → kind → metadata → subsets`。

## `core.limitRange`

[`LimitRange.yaml`](k8s/LimitRange.yaml) 是 `core.limitRange` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.LimitRange`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.LimitRange -}}
{{- include "core.limitRange" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `limits` 同层书写，不需要 `metadata`、`spec` 外层包装。
- `name` 与 `fullname` 至少提供一个；`name` 为空且提供 `generateName` 时输出 `generateName` 并跳过名称输出，此时必须同时提供非空 `labels` 或启用 `helmLabels`。
- `namespace` 按 RFC1123 标签校验，缺失时输出 `default`。
- `limits` 必填；每项按输入顺序渲染，丢弃空结果后按整体内容去重并保持首次出现顺序；缺失、非数组、元素非对象或最终无有效项时中断。
- 每项的 `type` 必填，取值为 `Container`、`Pod`、`PersistentVolumeClaim`（大小写不敏感，输出官方拼写）。
- 资源字段 `default`、`defaultRequest`、`max`、`maxLimitRequestRatio`、`min` 只接受 object；资源键支持 `cpu`、`memory`、`ephemeral-storage`、`storage` 与 `<prefix>/<name>` 扩展资源键，其他键静默忽略；某字段的键全部被忽略时不输出该字段。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`spec` 内固定为 `limits`；不输出 `status`。

## `core.namespace`

[`Namespace.yaml`](k8s/Namespace.yaml) 是 `core.namespace` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Namespace`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.Namespace -}}
{{- include "core.namespace" . -}}
```

### 注意事项

- 名称候选按 `namespace` > `fullname` > `name` 取值；三者均缺失或为空时中断。
- `namespace` 是 Namespace 对象名称候选，不是 `metadata.namespace`；模板不输出 `metadata.namespace`。
- `base.get` 会回退到 `.Context`、`.Values` 与 `.Values.global`；其中的通用 `namespace` 也会成为名称候选并优先于 `fullname` / `name`。
- 最终名称按 RFC1123 DNS Label 校验：小写字母、数字与中划线，首尾为字母或数字，≤ 63；`default` 与 `kube-*` 前缀中断。
- `labels`、`annotations` 等 metadata 字段由 `definitions.objectMeta` 处理；`labels` 为空时按既有规则派生 `name` 标签。
- 输出顺序为 `apiVersion → kind → metadata`；不输出 `spec` 与 `status`。

## `core.node`

[`Node.yaml`](k8s/Node.yaml) 是 `core.node` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Node`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.Node -}}
{{- include "core.node" . -}}
```

### 注意事项

- Node 为集群级资源；`namespace` 会按 RFC1123 标签校验，但不进入 `metadata` 输出，通常省略。
- 名称优先级为 `fullname` > `name`；仅提供 `generateName` 时需同时提供非空 `labels` 或启用 `helmLabels`；最终名称按 RFC1035 标签校验。
- spec 字段与 metadata 字段同层书写；NodeSpec 只支持 `podCIDR`、`podCIDRs`、`providerID`、`taints`、`unschedulable`，其余字段（如 `configSource`、`externalID`）静默忽略。
- `podCIDRs` 的元素必须为 string，按逗号拆分、去空并去重后输出，去重后最多 2 个元素。
- `taints` 每项为 Taint 对象：`effect`、`key` 必填，`value`、`timeAdded` 可选；`effect` 枚举为 `NoExecute`、`NoSchedule`、`PreferNoSchedule`；重复污点按完整结构去重。
- `unschedulable` 为 boolean：显式 `false` 同样输出，大小写不敏感归一化为小写布尔值，缺失、`null`、空字符串与仅空白字符串时省略；spec 无任何有效字段时中断渲染。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`metadata` 输出不含 `namespace`。

## `core.persistentVolume`

[`PersistentVolume.yaml`](k8s/PersistentVolume.yaml) 是 `core.persistentVolume` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.PersistentVolume`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.PersistentVolume -}}
{{- include "core.persistentVolume" . -}}
```

### 注意事项

- PersistentVolume 为集群级资源；`namespace` 会按 RFC1123 标签校验，但不进入 `metadata` 输出，通常省略。
- 名称优先级为 `fullname` > `name`；仅提供 `generateName` 时需同时提供非空 `labels` 或启用 `helmLabels`；最终名称按 RFC1035 标签校验。
- `accessModes` 与 `capacity` 必填；`capacity` 只支持 `storage` 键，按存储类 Quantity 规则校验并归一化。
- `csi` 只接受原生 map；`fc`、`hostPath`、`iscsi`、`nfs`、`local` 支持原生 map 或 string 简写，简写语法见字段注释。
- `mountOptions` 仅在提供 `csi`、`iscsi` 或 `nfs` 时输出；`local` 仅在 `volumeMode` 为 `Filesystem` 或缺省时输出。
- `claimRef` 支持 map 与 `[apiVersion][:kind][:namespace][/name][<逗号或空格>uid][<逗号或空格>resourceVersion][<逗号或空格>fieldPath]` string；`nodeAffinity.required` 支持 NodeSelector map、非空 NodeSelectorTerm array 与 string。
- 多个卷源同时出现时全部渲染，模板不做互斥取舍；互斥由 values schema 承担。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`metadata` 输出不含 `namespace`。

## `core.persistentVolumeClaim`

[`PersistentVolumeClaim.yaml`](k8s/PersistentVolumeClaim.yaml) 是 `core.persistentVolumeClaim` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.PersistentVolumeClaim`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.PersistentVolumeClaim -}}
{{- include "core.persistentVolumeClaim" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 PersistentVolumeClaimSpec 字段同层书写，不需要 `metadata`、`spec` 外层包装。
- 名称优先级为 `fullname` > `name`，最终名称按 RFC1035 标签校验。
- `name` 为空且提供 `generateName` 时输出 `generateName` 并跳过名称输出，此时 `fullname` 被忽略；仅使用 `generateName` 时必须同时提供非空 `labels` 或启用 `helmLabels`。
- `metadata` 只输出 `annotations`、`generateName`、`labels`、`name`、`namespace` 白名单字段；`finalizers`、`ownerReferences` 等静默忽略。
- 顶层注解唯一来源为 `annotations`；`pvcAnnotations`、`pvcLabels` 仅供 `apps.statefulSetSpec.volumeClaimTemplates` 嵌入形态使用，顶层静默忽略且不中断。
- `namespace` 按 RFC1123 标签校验，缺失时输出 `default`。
- `spec` 至少提供一个 `PersistentVolumeClaimSpec` 字段，全部无有效输出时中断；`resources` 只接受 `limits` / `requests`，同一资源键上请求不得超过上限。
- `selector.matchLabels` 必填；`matchExpressions` 支持字符串简写与原生对象。
- `dataSource` 只接受原生 map；`dataSourceRef` 支持 `namespace`；`storageClassName`、`volumeAttributesClassName`、`volumeName` 去除首尾空白后非空才输出。
- 输出顺序为 `apiVersion → kind → metadata → spec`；输入中的 `apiVersion`、`kind` 与 `status` 不参与输出，不输出 `status`。

## `core.secret`

[`Secret.yaml`](k8s/Secret.yaml) 是 `core.secret` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Secret`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.Secret -}}
{{- include "core.secret" . -}}
```

### 注意事项

- `type` 只接受 8 个内置值，缺失时输出 `Opaque`；空字符串、null、非 string 或自定义值中断。
- `data` 值统一 Base64，`stringData` 明文；两者只接受 `object<string,string>`，同名键中断。
- 键非空，仅 ASCII 字母、数字、`-`、`_`、`.`；`.`、`..`、`..foo` 等字符集内键合法。
- 类型必需键按 `data` / `stringData` 合并键集合校验；额外键保留。
- `dockerRegistry` 仅在 `dockercfg` / `dockerconfigjson` 下生效，生成 `.dockercfg` / `.dockerconfigjson`；`registry`、`username`、`password` 必填非空 string，`email` 默认 `""`；与两个默认键互斥；其他 type 忽略。
- `dataFileRefs` / `stringDataFileRefs` 的 array/map、`filePath` / `fieldPaths` 与合并语义同 ConfigMap。
- 输出顺序为 `apiVersion → kind → data → immutable → metadata → stringData → type`；不输出 `status`。

## `core.service`

[`Service.yaml`](k8s/Service.yaml) 是 `core.service` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Service`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.Service -}}
{{- include "core.service" . -}}
```

Deployment 等资源一并定义 Service 时，把 Service 字段放在 `.Values.<资源>.service`，再把整个上下文交给 `core.service`，由模板先归一化。

### 注意事项

- 支持两种调用形态：完整上下文 `.`（服务字段位于上下文自身或 `.Context`），以及服务字段 map 直接作为 `.`。
- `.Context` 存在时，非空 `.Context.service` 覆盖合并进 `.Context` 深拷贝并写回根上下文的 `Context` 键；同名键由 `service` 覆盖，嵌套 map 递归合并；`_alias` 表项优先于 `serviceAlias`，`serviceAlias` 优先于 `service`；缺失或为空不合并，存在但不是 map 时中断。
- 合并只替换根上下文的 `Context` 键，不修改来源 `.Context` 对象与 `.Values`；归一化后保留的 `service` 子键与无关字段不进入输出。
- `name` 与 `fullname` 至少提供一个；`namespace` 缺失时输出 `default`；仅使用 `generateName` 时必须提供非空 `labels` 或启用 `helmLabels`。
- `spec` 委托 `core.serviceSpec` 渲染，按官方字段顺序输出 ServiceSpec 字段，全部字段为空时中断；`ports` 支持对象与字符串简写混排，`sessionAffinityConfig` 支持整数简写。
- 输出顺序为 `apiVersion → kind → metadata → spec`；不输出 `status`。

## `core.serviceAccount`

[`ServiceAccount.yaml`](k8s/ServiceAccount.yaml) 是 `core.serviceAccount` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ServiceAccount`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.ServiceAccount -}}
{{- include "core.serviceAccount" . -}}
```

### 注意事项

- `metadata` 必须包含 `name`；仅提供 `generateName` 会以 `required field 'name' is missing` 中断，与其他顶层模板不同。
- `name` 与 `fullname` 至少提供一个；`namespace` 缺失时输出 `default`。
- `automountServiceAccountToken` 为 boolean：接受原生 boolean 或任意大小写字符串 `true` / `false`，归一化为小写布尔值；显式 `false` 也输出；缺失、`null`、空字符串与仅空白字符串时省略。
- `imagePullSecrets` 兼容字符串与对象两种元素：字符串归一化为只含 `name` 的引用；空结果丢弃，渲染后按整体去重。
- `secrets` 已弃用，不读取、不输出、不校验；输入时静默忽略。
- 输出顺序为 `apiVersion → kind → automountServiceAccountToken → imagePullSecrets → metadata`；不输出 `status`。

## `discovery.endpointSlice`

[`EndpointSlice.yaml`](k8s/EndpointSlice.yaml) 是 `discovery.endpointSlice` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.EndpointSlice`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.EndpointSlice -}}
{{- include "discovery.endpointSlice" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `addressType`、`endpoints`、`ports` 同层书写，不需要 `metadata`、`spec` 外层包装。
- `addressType` 必填，取值为 `IPv4`、`IPv6` 或 `FQDN`（大小写不敏感，输出官方拼写）；缺失、为空或非法时中断。
- `endpoints` 必填；元素为 Endpoint map，委托 `definitions.endpoint`。缺失、`null` 或空数组时输出 `[]`；回收后去空、按整体内容去重并保持首次出现顺序；超过 1000 项或元素非 object 时中断。
- Endpoint 的 `addresses` 必填且为 string array，清洗后保留 1–100 项并校验 IPv4/IPv6；`conditions` 的三个字段为 boolean，显式 `false` 也输出，大小写不敏感归一化为小写布尔值，缺失、`null`、空字符串与仅空白字符串时省略；`deprecatedTopology` 非空 map 原样渲染；`hints` 的 `forNodes`/`forZones` 支持 string 或 map 元素，空 `name` 省略、重复 `name` 去重、最多 8 项；`hostname` 校验为小写 RFC1123 DNS Label；`nodeName`、`zone` 只校验非空 string；`targetRef` 支持 map 与 claimRef 格式 string。
- `ports` 可选；元素为 EndpointPort map 或 `<port>[/protocol][#name][@appProtocol]` 简写。`port` 必填且为 1–65535；`protocol` 为 `SCTP`/`TCP`/`UDP`；`name` 为 DNS_LABEL；`appProtocol` 为 Kubernetes label 语法；超过 100 项时中断；为空时不输出。
- 输出顺序为 `apiVersion → kind → addressType → endpoints → metadata → ports`；Endpoint 内固定为 `addresses → conditions → deprecatedTopology → hints → hostname → nodeName → targetRef → zone`；EndpointPort 内固定为 `appProtocol → name → port → protocol`；不输出 `status`。

## `gateway-api.infrastructure.gateway`

[`Gateway.yaml`](gateway-api/Gateway.yaml) 是 `gateway-api.infrastructure.gateway` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Gateway`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.Gateway -}}
{{- include "gateway-api.infrastructure.gateway" $ctx -}}
```

### 注意事项

- 顶层形态：ObjectMeta 字段与 `gatewayClassName`、`listeners`、`addresses`、`infrastructure`、`allowedListeners`、`tls`、`defaultScope` 同层书写，不需要 `metadata`、`spec` 外层包装；模板固定输出 `gateway.networking.k8s.io/v1` `Gateway`，忽略输入中的 `status` 和未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，缺少 `name` 时可用 `generateName`；Gateway 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；元数据非法或为空时中断。
- Gateway 资源只接受原生对象与数组结构，不提供任何字段的字符串简写或抽象输入格式；对象或数组字段收到字符串（如 `listeners` 元素、`infrastructure`、`tls`、`allowedRoutes`、`selector`、`externalAuth`、`extensionRef`、`caCertificateRefs`）时中断。
- `gatewayClassName` 必填，1～253 字符，保留原拼写；缺失、为空或超长时中断。
- `listeners` 必填，只接受对象数组，1～64 项并保持输入顺序；元素必须是 Listener 对象，元素为字符串、空对象或 `null` 时中断；`name` 在 Gateway 内唯一（输入转小写后比较）。
- Listener 字段：`name` 必填（1～253 字符 DNS 子域名，输入转小写）；`hostname` 可选（最长 253 字符，输入转小写，支持精确域名或单个通配符首标签，拒绝 IP 地址）；`port` 必填（1～65535）；`protocol` 必填（1～255 字符；`HTTP` | `HTTPS` | `TLS` | `TCP` | `UDP` 忽略大小写归一化为官方大写，或自定义域名前缀协议如 `example.com/custom`，须包含斜杠后的路径）。
- Listener 的 `tls` 在 `protocol` 为 `HTTPS` 或 `TLS` 时必填，为 `HTTP`、`TCP` 或 `UDP` 时禁止，自定义协议可选；`mode` 可选（`Terminate` | `Passthrough`，忽略大小写归一化，省略时不输出，生效默认 `Terminate`）；生效 `mode` 为 `Terminate` 时 `certificateRefs` 至少 1 项，最多 64 项并保持输入顺序，`Passthrough` 时可省略；`options` 最多 16 项。
- SecretObjectReference 只接受对象（`certificateRefs`、`tls.backend.clientCertificateRef`）：`group` 可选并允许空字符串（核心 API 组）或 DNS 子域名，`kind` 可选（1～63 字符 Kind，默认 `Secret`），`name` 必填（1～253 字符），`namespace` 可选（1～63 字符单个 DNS 标签）；`group` 与 `namespace` 非空值转小写。
- Listener 的 `allowedRoutes` 可选，只接受对象：`namespaces.from` 可选 `All` | `Selector` | `Same`（忽略大小写归一化，省略时不输出，API 默认 `Same`），`from` 为 `Selector` 时必须提供原生 `selector`；`kinds` 最多 8 项并保持输入顺序，元素为对象，`group` 可选（允许空字符串，省略时不输出，API 默认 `gateway.networking.k8s.io`），`kind` 必填（1～63 字符 Kind）；`namespaces` 或 `allowedRoutes` 为空对象或 `null` 时省略。
- LabelSelector 只接受原生对象：`matchExpressions` 只接受对象数组，数组元素为字符串、空对象或 `null` 时中断，每项 `key` 必填（合法标签键）、`operator` 必填（`In` | `NotIn` | `Exists` | `DoesNotExist`，忽略大小写归一化）、`values` 可选字符串数组（`In` / `NotIn` 时须非空，`Exists` / `DoesNotExist` 时须为空或省略）；`matchLabels` 可选字符串键值映射；`selector` 为空对象时输出 `{}`。
- Listener 的 `filters` 可选（实验性），仅 `protocol` 为 `HTTP` 或 `HTTPS` 时允许：`requests` 最多 16 项并保持输入顺序，元素为 ListenerFilter 对象（元素为字符串、空对象或 `null` 时中断）；`type` 必填（`ExternalAuth` | `ExtensionRef`，忽略大小写归一化），`externalAuth` 与 `extensionRef` 互斥，且必须恰有一个与 `type` 对应。
- `externalAuth` 只接受原生 HTTPExternalAuthFilter 对象：`protocol` 必填（`HTTP` | `GRPC`，忽略大小写归一化）；`backendRef` 必填（核心组 Service 必须指定 `port`，1～65535）；`grpc` 与 `http` 互斥；`forwardBody` 可选；`backendRef`、`grpc`、`http`、`forwardBody` 均只接受对象，不接受字符串简写。`grpc.allowedHeaders`、`http.allowedHeaders`、`http.allowedResponseHeaders` 各最多 64 项；`http.path` 最长 1024 字符；`http.allowedResponseHeaders` 拒绝控制头；`forwardBody.maxSize` 为不小于 0 的整数且显式 `0` 保留。
- `extensionRef` 只接受 LocalObjectReference 对象：`group`、`kind`、`name` 均必填，`group` 允许空字符串（核心 API 组），非空 `group` 转小写。
- `addresses` 可选，只接受 GatewaySpecAddress 对象数组，最多 16 项并保持输入顺序；空对象项渲染为 `{}`；`type` 可选（`IPAddress` | `Hostname` | `NamedAddress` 忽略大小写归一化，或域名前缀自定义类型如 `acme.io/CustomAddressType`，最长 253 字符），`value` 可选（最长 253 字符），`routability` 可选（`Cluster` | `<dns-subdomain>/<suffix>`，最长 253 字符，前缀须为 DNS 子域名且不得为 `k8s.io` 或 `.k8s.io` 子域）。
- `infrastructure` 可选，空对象或 `null` 时省略：`labels` 最多 8 项（键为 1～253 字符 LabelKey，值为 0～63 字符 LabelValue）；`annotations` 最多 16 项（键为 1～253 字符 AnnotationKey，值为 0～4096 字符）；`parametersRef` 只接受原生 LocalParametersReference 对象（`group` 必填并允许空字符串，`kind` 必填，`name` 必填），不接受字符串简写；`labels`、`annotations` 空对象或 `null` 时省略。
- `allowedListeners` 可选，空对象或 `null` 时省略：`namespaces.from` 可选 `All` | `Selector` | `Same` | `None`（忽略大小写归一化，省略时不输出，API 默认 `None`），`from` 为 `Selector` 时必须提供原生 `selector`；LabelSelector 结构同 Listener 的 `allowedRoutes`。
- `tls` 可选，空对象或 `null` 时省略：`backend.clientCertificateRef` 为可选 SecretObjectReference；`frontend` 提供时 `default` 必填（TLSConfig 对象），`perPort` 最多 64 项并保持输入顺序且 `port` 必须唯一，每项 `port` 必填（1～65535）、`tls` 必填（TLSConfig 对象）；空 TLSConfig 对象（`default` 或 `perPort[].tls`）输出 `{}`。
- TLSConfig 的 `validation` 可选：`caCertificateRefs` 必填，1～16 项原生 ObjectReference 对象数组并保持输入顺序（`group` 必填并允许空字符串，`kind`、`name` 必填，`namespace` 可选）；`mode` 可选（`AllowValidOnly` | `AllowInsecureFallback`，忽略大小写归一化，省略时不输出，API 默认 `AllowValidOnly`）。
- `defaultScope` 可选（实验性），忽略大小写接受 `All` 或 `None` 并按官方拼写输出；缺失或 `null` 时省略，空字符串、仅空白字符串、其他非法枚举或无效类型中断。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`spec` 与嵌套对象按 map 键字典序输出（如 `spec` 内为 `addresses → allowedListeners → defaultScope → gatewayClassName → infrastructure → listeners → tls`）；数组保持输入顺序；不输出 `status`。

## `gateway-api.infrastructure.gatewayClass`

[`GatewayClass.yaml`](gateway-api/GatewayClass.yaml) 是 `gateway-api.infrastructure.gatewayClass` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.GatewayClass`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.GatewayClass -}}
{{- include "gateway-api.infrastructure.gatewayClass" $ctx -}}
```

### 注意事项

- 顶层形态：ObjectMeta 字段与 `controllerName`、`parametersRef`、`description` 同层书写，不需要 `metadata`、`spec` 外层包装；模板固定输出 `gateway.networking.k8s.io/v1` `GatewayClass`，不输出 `status`。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，缺少 `name` 时可用 `generateName`；元数据非法或为空时中断。
- GatewayClass 为集群级资源，`metadata` 不输出 `namespace`，输入 `namespace` 被忽略。
- `controllerName` 必填，去除首尾空白后须为 1～253 字符的域前缀路径（如 `example.net/gateway-controller`），保留原拼写；缺失、类型非法、为空、格式或长度不符时中断。
- `parametersRef` 可选，接受 ParametersReference 对象或 `<name>[#namespace]/<kind>/<group>` 字符串简写，二者等价且可任选；缺失、`null` 或仅空白字符串时省略，空对象、其他类型或简写格式不匹配时中断。
- `parametersRef` 字符串简写中 `group` 段必填，为空字符串（核心 API 组）时使用尾随空段（如 `params/ConfigMap/`），`#namespace` 可选（如 `params#infra/ConfigMap/`）。
- `ParametersReference` 字段遵循 Gateway API v1.7 约束：`group` 必填且允许空字符串或 DNS 子域名（最长 253 字符），非空值转小写；`kind` 必填，1～63 字符、字母开头且仅含字母、数字与内部连字符，保留原拼写；`name` 必填，1～253 字符，保留原拼写；`namespace` 可选，1～63 字符的单个 DNS 标签，非空值转小写；必填缺失、类型非法、超长或格式不符时中断。
- `description` 可选，去除首尾空白后最长 64 字符；缺失、`null`、空字符串或仅空白时省略，类型非法或超过 64 字符时中断。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`spec` 内按 map 键字典序输出（`controllerName → description → parametersRef`）；`parametersRef` 内为 `group → kind → name → namespace`；不输出 `status`。

## `gateway-api.infrastructure.listenerSet`

[`ListenerSet.yaml`](gateway-api/ListenerSet.yaml) 是 `gateway-api.infrastructure.listenerSet` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ListenerSet`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.ListenerSet -}}
{{- include "gateway-api.infrastructure.listenerSet" $ctx -}}
```

### 注意事项

- 顶层形态：ObjectMeta 字段与 `parentRef`、`listeners` 同层书写，不需要 `metadata`、`spec` 外层包装；模板固定输出 `gateway.networking.k8s.io/v1` `ListenerSet`，忽略输入中的 `status` 和未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，缺少 `name` 时可用 `generateName`；ListenerSet 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；元数据非法或为空时中断。
- `parentRef` 必填，接受原生 ParentGatewayReference 对象或抽象字符串简写 `<name>[@namespace][/kind][/group]`；缺失、`null`、空对象、空字符串以及非对象/非字符串类型中断。
- `parentRef` 原生对象只输出 `group`、`kind`、`name`、`namespace`，输入中的 `sectionName` 与 `port` 不被读取；`group` 可选（允许空字符串（核心 API 组）或 DNS 子域名，最长 253 字符，非空值转小写，省略或 `null` 时不输出，API 默认 `gateway.networking.k8s.io`）；`kind` 可选（1～63 字符、字母开头且仅含字母、数字与内部连字符，保留原拼写，省略或 `null` 时不输出，API 默认 `Gateway`）；`name` 必填（1～253 字符，保留原拼写）；`namespace` 可选（1～63 字符的单个 DNS 标签，非空值转小写，省略或 `null` 时不输出）。
- `parentRef` 抽象简写分隔符为不含空白的 `/`；`name` 必填（1～253 字符，不含空白与 `@`、`:`、`#`、`/`、`,`、`=`、`>`）；`@namespace` 可选（1～63 字符的单个 DNS 标签，转小写）；`/kind` 可选（保留原拼写）；`/group` 可选（转小写），`group` 允许空字符串，用 `/Kind/` 或 `//` 表示空组，`//group` 只指定 group；`/` 后缺少 kind（如 `edge/`）中断；不接受 `:port` 与 `#sectionName` 段（如 `edge:80`、`edge#web` 中断）；归一化后仅保留已提供的字段，不补全默认值。
- `listeners` 必填，只接受对象数组，1～64 项并保持输入顺序；元素必须是 ListenerEntry 对象，元素为字符串、空对象或 `null`，或 `listeners` 不是数组时中断；`listeners` 缺失、`null` 或空数组时中断；每个 listener 的 `name` 在 ListenerSet 内唯一（输入转小写后比较）。
- ListenerEntry 只接受原生对象，字段集合与校验与 Listener 相同（`name`、`hostname`、`port`、`protocol`、`tls`、`allowedRoutes`、`filters`），字段说明见 `gateway-api.infrastructure.gateway`：`name` 必填（1～253 字符 DNS 子域名，输入转小写）；`hostname` 可选（最长 253 字符，输入转小写，支持精确域名或单个通配符首标签，拒绝 IP 地址）；`port` 必填（1～65535）；`protocol` 必填（`HTTP` | `HTTPS` | `TLS` | `TCP` | `UDP` 忽略大小写归一化为官方大写，或自定义域名前缀协议如 `example.com/custom`）；`tls` 在 `protocol` 为 `HTTPS` 或 `TLS` 时必填、`HTTP`/`TCP`/`UDP` 时禁止，`tls.certificateRefs` 最多 64 项且生效 `mode` 为 `Terminate` 时至少 1 项，`tls.options` 最多 16 项；`allowedRoutes.kinds` 最多 8 项；`filters` 仅 `protocol` 为 `HTTP` 或 `HTTPS` 时允许且 `filters.requests` 最多 16 项。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata`、`spec` 与嵌套对象按 map 键字典序输出（如 `spec` 内为 `listeners → parentRef`，listener 内为 `allowedRoutes → filters → hostname → name → port → protocol → tls`）；数组保持输入顺序；不输出 `status`。

## `gateway-api.policySecurity.backendTLSPolicy`

[`BackendTLSPolicy.yaml`](gateway-api/BackendTLSPolicy.yaml) 是 `gateway-api.policySecurity.backendTLSPolicy` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.BackendTLSPolicy`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.BackendTLSPolicy -}}
{{- include "gateway-api.policySecurity.backendTLSPolicy" $ctx -}}
```

### 注意事项

- 顶层形态：ObjectMeta 字段与 `targetRefs`、`validation`、`options` 同层书写，不需要 `metadata`、`spec` 外层包装；模板固定输出 `gateway.networking.k8s.io/v1` `BackendTLSPolicy`，不输出 `status`。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，缺少 `name` 时可用 `generateName`；元数据非法或为空时中断。
- `targetRefs` 必填，只接受数组，1～16 项；每项为 LocalPolicyTargetReferenceWithSectionName 对象或 `<name>[#sectionName]/<kind>/<group>` 字符串简写，二者可混写；`group`、`kind`、`name` 必填，`group` 允许显式空字符串并用尾随空段（如 `backend/Service/`）表示核心 API 组，`sectionName` 可选。
- `targetRefs` 归一化后丢弃空白字符串、空对象与 `null` 元素，按归一化结果去重并保留首次出现；去空去重后为空或超过 16 项时中断；同一 target（`group`、`kind`、`name` 相同）混用整资源与 `sectionName` 选择时中断，同一 target 的不同 `sectionName` 可并存。
- `validation` 必填，接受 BackendTLSPolicyValidation 对象或两种字符串简写 `<hostname>[@wellKnownCACertificates][ subject (<type>:<hostname|uri>, ...)]`、`<hostname>@(<group>/<kind>/<name>, ...)[ subject (<type>:<hostname|uri>, ...)]`；`@System` 映射到 `wellKnownCACertificates`，`@(...)` 映射到 `caCertificateRefs`；`subject` 为固定界定词且前后以空白分隔，映射到 `subjectAltNames`。
- `validation.wellKnownCACertificates` 与 `caCertificateRefs` 互斥必填，恰有一个生效，均缺失或同时提供时中断；`wellKnownCACertificates` 大小写不敏感只接受 `System` 并按官方拼写输出；`caCertificateRefs` 只接受 LocalObjectReference 对象数组，空项丢弃并去重，空结果省略，非空时最多 8 项；`hostname` 必填且为 1～253 字符精确主机名，不接受 IP 地址或通配符。
- `validation.caCertificateRefs` 的字符串简写项为 `<group>/<kind>/<name>`，`group` 用空首段（如 `/ConfigMap/ca`）表示核心 API 组；数组写法中的元素必须为对象，不读取字符串简写元素。
- `validation.subjectAltNames` 可选，最多 5 项，只接受对象数组；`type` 必填并大小写不敏感归一化为 `Hostname` 或 `URI`；`type` 为 `Hostname` 时 `hostname` 必填并忽略 `uri`，`type` 为 `URI` 时 `uri` 必填并忽略 `hostname`；空项丢弃并去重，空结果省略。
- `options` 可选，字符串键值对象，最多 16 项；空对象、`null` 或未提供时省略；键为 1～253 字符 AnnotationKey，值为不超过 4096 字符的字符串（允许空字符串）。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`spec` 与嵌套对象按 map 键字典序输出（如 `options → targetRefs → validation`；`validation` 内为 `caCertificateRefs → hostname → subjectAltNames → wellKnownCACertificates`）；不输出 `status`。

## `gateway-api.policySecurity.referenceGrant`

[`ReferenceGrant.yaml`](gateway-api/ReferenceGrant.yaml) 是 `gateway-api.policySecurity.referenceGrant` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ReferenceGrant`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.ReferenceGrant -}}
{{- include "gateway-api.policySecurity.referenceGrant" $ctx -}}
```

### 注意事项

- 顶层形态：ObjectMeta 字段与 `from`、`to` 同层书写，不需要 `metadata`、`spec` 外层包装；模板固定输出 `gateway.networking.k8s.io/v1` `ReferenceGrant`，不输出 `status`。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，缺少 `name` 时可用 `generateName`；元数据非法或为空时中断。
- `from` 必填，只接受数组，1～16 项；每项为 ReferenceGrantFrom 对象或 `<group>/<kind>/<namespace>` 字符串简写，二者可混写；`group`、`kind`、`namespace` 均必填，`group` 允许显式空字符串并用空首段（如 `/HTTPRoute/default`）表示核心 API 组。
- `to` 必填，只接受数组，1～16 项；每项为 ReferenceGrantTo 对象或 `<group>/<kind>[/<name>]` 字符串简写，二者可混写；`group`、`kind` 必填，`name` 可选，`group` 允许显式空字符串并用空首段（如 `/Service`、`/Service/backend`）表示核心 API 组。
- 字符串简写分隔符为不含空白的 `/`，捕获值不含分隔符；`group` 为 DNS 子域名（最长 253 字符）并转小写，`kind` 为 1～63 字符、字母开头且仅含字母、数字与内部连字符并保留原拼写，`namespace` 为 1～63 字符的单个 DNS 标签并转小写，`name` 为 1～253 字符并保留原拼写。
- `from` 与 `to` 在归一化后丢弃空白字符串、空对象与 `null` 元素，按归一化结果去重并保留首次出现；去空去重后为空或超过 16 项时中断。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`spec` 内固定为 `from → to`；`from` 内为 `group → kind → namespace`，`to` 内为 `group → kind → name`；不输出 `status`。

## `gateway-api.routing.grpcRoute`

[`GRPCRoute.yaml`](gateway-api/GRPCRoute.yaml) 是 `gateway-api.routing.grpcRoute` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.GRPCRoute`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.GRPCRoute -}}
{{- include "gateway-api.routing.grpcRoute" $ctx -}}
```

### 注意事项

- 顶层形态：ObjectMeta 字段与 `parentRefs`、`useDefaultGateways`、`hostnames`、`rules` 同层书写，不需要 `metadata`、`spec` 外层包装，`spec` 嵌套写法不被读取；模板固定输出 `gateway.networking.k8s.io/v1` `GRPCRoute`，不输出 `status`。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，缺少 `name` 时可用 `generateName`；元数据非法或为空时中断。
- `parentRefs` 可选，只接受数组，最多 32 项；每项为 ParentReference 对象或 `<name>[@namespace][:port][#sectionName][/kind][/group]` 字符串简写，二者可混写；同一父资源的多次引用须使用相同的选择字段，且选择值组合不得重复；空白字符串、空对象与 `null` 丢弃，空结果省略。
- `useDefaultGateways` 可选，大小写不敏感接受 `All` 或 `None` 并按官方拼写输出；缺失或 `null` 时省略，空字符串、仅空白字符串或非法枚举中断。
- `hostnames` 可选，只接受字符串数组，最多 16 项；元素去除首尾空白并转小写，支持精确域名或单个通配符首标签（如 `*.example.com`），最长 253 字符，不接受 IP 地址；`null`、空字符串与重复项丢弃，空结果省略。
- `rules` 可选，只接受对象数组，最多 16 项；数组元素必须为对象，字符串元素或字符串输入中断；`name` 可选，转小写并校验 1～253 字符 SectionName，同一 GRPCRoute 内规则名称须唯一。
- `rules[].matches` 可选，只接受对象数组，最多 64 项；`method` 可选，接受对象或字符串简写 `[type] [service] [method]`，分隔符为空白或逗号，首段为 `Exact` / `RegularExpression`（忽略大小写）时视为 `type`，带 `type` 最多 3 段、否则最多 2 段；`type` 枚举为 `Exact` | `RegularExpression`（忽略大小写归一化，缺失时不补默认值）；`service` 与 `method` 各自最长 1024 字符且至少一个非空。
- `rules[].matches[].headers` 可选，最多 16 项；元素为对象或字符串简写 `[type] <name=value>`，二者可混写；分隔符为空白或逗号，`=` 分隔 name 与 value；`type` 枚举为 `Exact` | `RegularExpression`（忽略大小写归一化，缺失时不补默认值）；`name` 必填，1～256 字符合法 header 名称；`value` 必填，1～4096 字符。
- `rules[].filters` 与 `backendRefs[].filters` 可选，只接受数组，各自最多 16 项；元素为 GRPCRouteFilter 对象或字符串简写，二者可混写；原生对象 `type` 必填（`RequestHeaderModifier` | `ResponseHeaderModifier` | `RequestMirror` | `ExtensionRef`，忽略大小写归一化），且 `requestHeaderModifier`、`responseHeaderModifier`、`requestMirror`、`extensionRef` 四者必须恰有一个有值并与 `type` 对应。
- `requestHeaderModifier` 与 `responseHeaderModifier` 的 `set`、`add` 为 HTTPHeader 对象数组（`name` 必填 1～256 字符合法 header 名称、`value` 必填 1～4096 字符），`remove` 为 header 名称字符串数组；每个动作数组最多 16 项；同一 HTTPHeaderFilter 内同一 header 名称（忽略大小写）只能在 `set`/`add`/`remove` 中出现一次，重复或跨动作冲突时中断。
- `requestMirror` 的 `backendRef` 必填（核心组 Service 必须指定 `port`，其余字段同 BackendObjectReference），`percent` 为 0～100 整数，`fraction` 的 `numerator` 必填（≥ 0）、`denominator` 可选（≥ 1，省略时不输出）；`percent` 与 `fraction` 互斥，两者都不提供时合法。
- `extensionRef` 为 LocalObjectReference：`group` 必填且允许空字符串，`kind`、`name` 必填。
- 过滤器字符串简写：`<type> -> set|add|remove (<name=value>|[name] ...)` 对应 header modifier（括号内条目仅空白分隔，至少一项，remove 条目可写作 `name` 或 `[name]`）；`<type> -> <name>[@namespace][:port][/kind][/group][#percent|#numerator/denominator]` 对应 `requestMirror`（无 `#` 后缀时不设置 `percent` 与 `fraction`）；`<type> -> <group>/<kind>/<name>` 对应 `extensionRef`（核心 API 组写作 `/<kind>/<name>`）。
- `rules[].backendRefs` 可选，最多 16 项，元素为对象或字符串简写，二者可混写；基础引用字段同 BackendRef（核心组 Service 必须指定 `port`，`port` 1～65535，`weight` 0～1000000 且显式 0 保留）；字符串简写 `<name>[@namespace][:port][#weight][/kind][/group][ filters (<filter>, ...)]` 的 `filters` 括号内最多 4 组，组间以 `,` 分隔；引用后缀规则与 `parentRefs` 相同。
- `rules[].sessionPersistence` 可选，接受对象或字符串简写；缺失、`null`、空白字符串或归一化后无字段时省略；原生对象 `type` 可选（`Cookie` | `Header`，忽略大小写归一化，缺失时不补默认值），`cookie` 与 `header` 互斥但可同时省略，原生对象不要求 `type` 与 `cookie`/`header` 匹配；`cookie.name` 为 1～256 字符合法 CookieName、`cookie.path` 最长 1024 字符、`cookie.lifetimeType` 为 `Permanent` | `Session`（忽略大小写归一化，`Permanent` 时必须提供 `absoluteTimeout`），`header.name` 必填 1～256 字符合法 HeaderName；`absoluteTimeout` 须匹配 Duration 格式（1～4 段数字+单位 `h`/`m`/`s`/`ms`）；字符串简写 `Cookie -> [lifetime][:name][:path][#absoluteTimeout]` 与 `Header -> <name>[#absoluteTimeout]`。
- 所有数组字段在归一化后丢弃 `null`、空对象、空白字符串与重复项再计算上限；清洗后为空的可选数组省略。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`spec` 与嵌套对象按 map 键字典序输出（如 `spec` 内为 `hostnames → parentRefs → rules → useDefaultGateways`，`rules` 内为 `backendRefs → filters → matches → name → sessionPersistence`）；不输出 `status`。

## `gateway-api.routing.httpRoute`

[`HTTPRoute.yaml`](gateway-api/HTTPRoute.yaml) 是 `gateway-api.routing.httpRoute` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.HTTPRoute`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.HTTPRoute -}}
{{- include "gateway-api.routing.httpRoute" $ctx -}}
```

### 注意事项

- 顶层形态：ObjectMeta 字段与 `parentRefs`、`useDefaultGateways`、`hostnames`、`rules` 同层书写，不需要 `metadata`、`spec` 外层包装，`spec` 嵌套写法不被读取；模板固定输出 `gateway.networking.k8s.io/v1` `HTTPRoute`，不输出 `status`。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，缺少 `name` 时可用 `generateName`；元数据非法或为空时中断。
- `parentRefs` 可选，只接受数组，最多 32 项；每项为 ParentReference 对象或 `<name>[@namespace][:port][#sectionName][/kind][/group]` 字符串简写，二者可混写；同一父资源的多次引用须使用相同的选择字段，且选择值组合不得重复；空白字符串、空对象与 `null` 中断，重复项折叠，空结果省略。
- `useDefaultGateways` 可选，大小写不敏感接受 `All` 或 `None` 并按官方拼写输出；缺失或 `null` 时省略，空字符串、仅空白字符串或非法枚举中断。
- `hostnames` 可选，只接受字符串数组，最多 16 项；元素去除首尾空白并转小写，支持精确域名或单个通配符首标签（如 `*.example.com`），最长 253 字符，不接受 IP 地址；空白字符串、非字符串、`null` 或重复项按归一化结果折叠，空结果省略。
- `rules` 可选，只接受对象数组，最多 16 项；数组元素必须为对象，字符串元素或字符串输入中断；`name` 可选，转小写并校验 1～253 字符 SectionName，同一 HTTPRoute 内规则名称须唯一。
- `rules[].matches` 可选，只接受对象数组，最多 64 项；`path` 可选，接受对象或字符串简写 `[type] [value]`，分隔符为空白或逗号，首段为 `Exact` / `PathPrefix` / `RegularExpression`（忽略大小写）时视为 `type`（带 `type` 最多 2 段，否则最多 1 段），`type` 省略时不补默认值；`type` 枚举为 `Exact` | `PathPrefix` | `RegularExpression`（忽略大小写归一化），`value` 最长 1024 字符，未指定 `type` 或 `type` 为 `Exact` / `PathPrefix` 时须以 `/` 开头且不得包含连续 `//`；空对象或无字段时省略。
- `rules[].matches[].headers` 与 `queryParams` 各自可选，最多 16 项；元素为对象或字符串简写 `[type] <name=value>`，二者可混写；分隔符为空白或逗号，`=` 分隔 name 与 value；`type` 枚举为 `Exact` | `RegularExpression`（忽略大小写归一化，缺失时不补默认值）；`name` 必填，1～256 字符合法 header/query 参数名称；`headers` 的 `value` 必填且 1～4096 字符，`queryParams` 的 `value` 必填且 1～1024 字符。
- `rules[].matches[].method` 可选，大小写不敏感匹配 `GET`、`HEAD`、`POST`、`PUT`、`DELETE`、`CONNECT`、`OPTIONS`、`TRACE` 或 `PATCH` 并输出官方大写；空白省略，非法枚举或非字符串中断。
- `rules[].filters` 与 `backendRefs[].filters` 可选，只接受数组，各自最多 16 项；元素为 HTTPRouteFilter 对象或字符串简写，二者可混写；原生对象 `type` 必填（`RequestHeaderModifier` | `ResponseHeaderModifier` | `RequestMirror` | `RequestRedirect` | `URLRewrite` | `CORS` | `ExternalAuth` | `ExtensionRef`，忽略大小写归一化），且 `requestHeaderModifier`、`responseHeaderModifier`、`requestMirror`、`requestRedirect`、`urlRewrite`、`cors`、`externalAuth`、`extensionRef` 八者必须恰有一个有值并与 `type` 对应。
- 过滤器字符串简写：`<type> -> set|add|remove (<name=value>|[name] ...)` 对应 header modifier（括号内条目仅空白分隔，至少一项，remove 条目可写作 `name` 或 `[name]`）；`<type> -> <name>[@namespace][:port][/kind][/group][#percent|#numerator/denominator]` 对应 `requestMirror`（无 `#` 后缀时不设置 `percent` 与 `fraction`）；`<type> -> [scheme:][hostname][@<path type>[<value>]][:port][#statusCode]` 对应 `requestRedirect`；`<type> -> [hostname][@<path type>[<value>]]` 对应 `urlRewrite`；`<type> -> <group>/<kind>/<name>` 对应 `extensionRef`（核心 API 组写作 `/<kind>/<name>`）。`CORS` 与 `ExternalAuth` 不支持字符串简写，命中时显式中断。
- `requestHeaderModifier` 与 `responseHeaderModifier` 的 `set`、`add` 为 HTTPHeader 对象数组（`name` 必填 1～256 字符合法 header 名称、`value` 必填 1～4096 字符），`remove` 为 header 名称字符串数组；每个动作数组最多 16 项；同一 HTTPHeaderFilter 内同一 header 名称（忽略大小写）只能在 `set`/`add`/`remove` 中出现一次，重复或跨动作冲突时中断。
- `requestMirror` 的 `backendRef` 必填（核心组 Service 必须指定 `port`，其余字段同 BackendObjectReference），`percent` 为 0～100 整数，`fraction` 的 `numerator` 必填（≥ 0）、`denominator` 可选（≥ 1，省略时不输出）；`percent` 与 `fraction` 互斥，两者都不提供时合法。
- `requestRedirect` 的 `scheme` 只接受 `http` | `https`，`hostname` 为 1～253 字符 PreciseHostname 并转小写，`port` 为 1～65535，`statusCode` 为 `301` | `302` | `303` | `307` | `308`；`urlRewrite` 的 `hostname` 同样为 PreciseHostname 并转小写；两者的 `path` 均为 HTTPPathModifier，见下文。
- HTTPPathModifier 的 `type` 必填（`ReplaceFullPath` | `ReplacePrefixMatch`），`replaceFullPath` 与 `replacePrefixMatch` 可选且最长 1024 字符，两者互斥；原生对象不强制 `type` 与替换字段对应。简写 `@<type>[<value>]` 中 `type` 大小写不敏感归一化，空 `<value>` 不写入替换字段。
- `extensionRef` 为 LocalObjectReference：`group` 必填且允许空字符串，`kind`、`name` 必填。
- `cors` 的 `allowOrigins`（最多 64 项，每项 1～253 字符 CORSOrigin）、`allowMethods`（最多 9 项，`GET` | `HEAD` | `POST` | `PUT` | `DELETE` | `CONNECT` | `OPTIONS` | `TRACE` | `PATCH` | `*`）、`allowHeaders` 与 `exposeHeaders`（各最多 64 项，1～256 字符合法 header 名称）均接受字符串数组或空格/逗号分隔字符串；`allowCredentials` 接受 boolean 且显式 `false` 输出；`maxAge` 为不小于 1 的整数；空白或空结果省略。
- `externalAuth` 的 `protocol` 必填（`HTTP` | `GRPC`），`backendRef` 必填（BackendObjectReference 对象或字符串简写，核心组 Service 必须指定 `port`，简写不接受 `#weight`）；`grpc` 接受对象或空格/逗号分隔字符串（映射为 `allowedHeaders`），`http` 仅接受对象；`grpc` 与 `http` 互斥。`grpc.allowedHeaders`、`http.allowedHeaders`、`http.allowedResponseHeaders` 各最多 64 项，接受字符串数组或空格/逗号分隔字符串；`http.path` 最长 1024 字符；`http.allowedResponseHeaders` 大小写不敏感拒绝 `Content-Length`、`Transfer-Encoding`、`TE`、`Connection`、`Keep-Alive`、`Upgrade`、`Proxy-Connection`、`Trailer`、`HTTP2-Settings`、`Expect`、`Host`、`Authority`、`:authority`、`Proxy-Authenticate` 与 `Proxy-Authorization`。`forwardBody` 接受对象或非负整数（映射为 `maxSize`），显式 0 输出，空对象、`null` 或空白省略。
- `rules[].backendRefs` 可选，最多 16 项，元素为对象或字符串简写，二者可混写；基础引用字段同 BackendRef（核心组 Service 必须指定 `port`，`port` 1～65535，`weight` 0～1000000 且显式 0 保留）；字符串简写 `<name>[@namespace][:port][#weight][/kind][/group][ filters (<filter>, ...)]` 的 `filters` 括号内最多 4 组，组间以 `,` 分隔；引用后缀规则与 `parentRefs` 相同。
- `rules[].timeouts` 可选，接受对象或字符串简写 `[request] [backendRequest]`（分隔符为空白或逗号，最多两段），Duration 匹配 1～4 段数字+单位 `h`/`m`/`s`/`ms`；`rules[].retry` 可选，接受对象或字符串简写 `[attempts] [backoff] codes (codes, ...)`，`codes` 为不区分大小写的固定界定词，括号内为 400～599 状态码整数列表，`attempts` 不小于 0 且显式 0 保留，`backoff` 同 Duration 格式。
- `rules[].sessionPersistence` 可选，接受对象或字符串简写；缺失、`null`、空白字符串或归一化后无字段时省略；原生对象 `type` 可选（`Cookie` | `Header`，忽略大小写归一化，缺失时不补默认值），`cookie` 与 `header` 互斥但可同时省略，原生对象不要求 `type` 与 `cookie`/`header` 匹配；`cookie.name` 为 1～256 字符合法 CookieName、`cookie.path` 最长 1024 字符、`cookie.lifetimeType` 为 `Permanent` | `Session`（忽略大小写归一化，`Permanent` 时必须提供 `absoluteTimeout`），`header.name` 必填 1～256 字符合法 HeaderName；`absoluteTimeout` 须匹配 Duration 格式；字符串简写 `Cookie -> [lifetime][:name][:path][#absoluteTimeout]` 与 `Header -> <name>[#absoluteTimeout]`。
- 所有数组字段在归一化后去重再计算上限；对象/字符串元素数组拒绝空白字符串、空对象与 `null`；清洗后为空的可选数组省略。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`spec` 与嵌套对象按 map 键字典序输出（如 `spec` 内为 `hostnames → parentRefs → rules → useDefaultGateways`，`rules` 内为 `backendRefs → filters → matches → name → retry → sessionPersistence → timeouts`）；不输出 `status`。

## `gateway-api.routing.tcpRoute`

[`TCPRoute.yaml`](gateway-api/TCPRoute.yaml) 是 `gateway-api.routing.tcpRoute` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.TCPRoute`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.TCPRoute -}}
{{- include "gateway-api.routing.tcpRoute" $ctx -}}
```

### 注意事项

- 顶层形态：ObjectMeta 字段与 `parentRefs`、`useDefaultGateways`、`rules` 同层书写，不需要 `metadata`、`spec` 外层包装，`spec` 嵌套写法不被读取；模板固定输出 `gateway.networking.k8s.io/v1` `TCPRoute`，不输出 `status`。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，缺少 `name` 时可用 `generateName`；元数据非法或为空时中断。
- `parentRefs` 可选，最多 32 项；每项为 ParentReference 对象或 `<name>[@namespace][:port][#sectionName][/kind][/group]` 字符串简写；缺失、`null` 或空集合时不输出；同一父资源按默认 `group=gateway.networking.k8s.io`、`kind=Gateway`、`namespace` 为 TCPRoute 所在命名空间归一化，选择字段组合须一致且选择值组合不得重复。
- `useDefaultGateways` 可选，大小写不敏感接受 `All` 或 `None` 并按官方拼写输出；缺失或 `null` 时省略，空字符串、仅空白字符串或非法枚举中断。
- `rules` 必填，接受字符串简写 `[<ruleName> -> ]<backend>[, <backend> ...]` 或恰好含一个对象的数组；规则 `name` 可选，去除首尾空白并转小写，须为 1～253 字符的 DNS 子域名。
- `rules[].backendRefs` 必填，1～16 项；字符串简写后端为 `<name>[@namespace][:port][#weight][/kind][/group]`，数组写法中的元素必须为对象。核心组 Service 未提供 `port`、端口不在 1～65535 或 `weight` 不在 0～1000000 时中断；`weight` 显式为 `0` 时保留。
- 父引用与后端引用支持后缀：`/Kind` 只指定 `kind`，`//group` 只指定 `group`，`/Kind/group` 同时指定两者，`/Kind/` 指定 `kind` 和空组；空组表示核心 API 组。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`spec` 与嵌套对象字段按 map 键字典序输出（如 `parentRefs → rules → useDefaultGateways`）；不输出 `status`。

## `gateway-api.routing.udpRoute`

[`UDPRoute.yaml`](gateway-api/UDPRoute.yaml) 是 `gateway-api.routing.udpRoute` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.UDPRoute`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.UDPRoute -}}
{{- include "gateway-api.routing.udpRoute" $ctx -}}
```

### 注意事项

- 顶层形态：ObjectMeta 字段与 `parentRefs`、`useDefaultGateways`、`rules` 同层书写，不需要 `metadata`、`spec` 外层包装，`spec` 嵌套写法不被读取；模板固定输出 `gateway.networking.k8s.io/v1` `UDPRoute`，不输出 `status`。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，缺少 `name` 时可用 `generateName`；元数据非法或为空时中断。
- `parentRefs` 可选，最多 32 项；每项为 ParentReference 对象或 `<name>[@namespace][:port][#sectionName][/kind][/group]` 字符串简写；缺失、`null` 或空集合时不输出；同一父资源按默认 `group=gateway.networking.k8s.io`、`kind=Gateway`、`namespace` 为 UDPRoute 所在命名空间归一化，选择字段组合须一致且选择值组合不得重复。
- `useDefaultGateways` 可选，大小写不敏感接受 `All` 或 `None` 并按官方拼写输出；缺失或 `null` 时省略，空字符串、仅空白字符串或非法枚举中断。
- `rules` 必填，接受字符串简写 `[<ruleName> -> ]<backend>[, <backend> ...]` 或恰好含一个对象的数组；规则 `name` 可选，去除首尾空白并转小写，须为 1～253 字符的 DNS 子域名。
- `rules[].backendRefs` 必填，1～16 项；字符串简写后端为 `<name>[@namespace][:port][#weight][/kind][/group]`，数组写法中的元素必须为对象。核心组 Service 未提供 `port`、端口不在 1～65535 或 `weight` 不在 0～1000000 时中断；`weight` 显式为 `0` 时保留。
- 父引用与后端引用支持后缀：`/Kind` 只指定 `kind`，`//group` 只指定 `group`，`/Kind/group` 同时指定两者，`/Kind/` 指定 `kind` 和空组；空组表示核心 API 组。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`spec` 与嵌套对象字段按 map 键字典序输出（如 `parentRefs → rules → useDefaultGateways`）；不输出 `status`。

## `gateway-api.routing.tlsRoute`

[`TLSRoute.yaml`](gateway-api/TLSRoute.yaml) 是 `gateway-api.routing.tlsRoute` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.TLSRoute`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.TLSRoute -}}
{{- include "gateway-api.routing.tlsRoute" $ctx -}}
```

### 注意事项

- 顶层形态：ObjectMeta 字段与 `parentRefs`、`useDefaultGateways`、`hostnames`、`rules` 同层书写，不需要 `metadata`、`spec` 外层包装，`spec` 嵌套写法不被读取；模板固定输出 `gateway.networking.k8s.io/v1` `TLSRoute`，不输出 `status`。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，缺少 `name` 时可用 `generateName`；元数据非法或为空时中断。
- `parentRefs` 可选，最多 32 项；每项为 ParentReference 对象或 `<name>[@namespace][:port][#sectionName][/kind][/group]` 字符串简写；缺失、`null` 或空集合时不输出；同一父资源按默认 `group=gateway.networking.k8s.io`、`kind=Gateway`、`namespace` 为 TLSRoute 所在命名空间归一化，选择字段组合须一致且选择值组合不得重复。
- `useDefaultGateways` 可选，大小写不敏感接受 `All` 或 `None` 并按官方拼写输出；缺失或 `null` 时省略，空字符串、仅空白字符串或非法枚举中断。
- `hostnames` 必填，为 1～1024 项 SNI 主机名字符串数组；元素去除首尾空白并转小写，按输入顺序输出；支持精确域名或单个通配符首标签（如 `*.example.com`），最长 253 字符，不接受 IP 地址、端口、空值、其他标点或非首/重复通配符。
- `rules` 必填，接受字符串简写 `[<ruleName> -> ]<backend>[, <backend> ...]` 或恰好含一个对象的数组；规则 `name` 可选，去除首尾空白并转小写，须为 1～253 字符的 DNS 子域名。
- `rules[].backendRefs` 必填，1～16 项；字符串简写后端为 `<name>[@namespace][:port][#weight][/kind][/group]`，数组写法中的元素必须为对象。核心组 Service 未提供 `port`、端口不在 1～65535 或 `weight` 不在 0～1000000 时中断；`weight` 显式为 `0` 时保留。
- 父引用与后端引用支持后缀：`/Kind` 只指定 `kind`，`//group` 只指定 `group`，`/Kind/group` 同时指定两者，`/Kind/` 指定 `kind` 和空组；空组表示核心 API 组。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`spec` 与嵌套对象字段按 map 键字典序输出（如 `hostnames → parentRefs → rules → useDefaultGateways`）；不输出 `status`。

## `networking.ingress`

[`Ingress.yaml`](k8s/Ingress.yaml) 是 `networking.ingress` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Ingress`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.Ingress -}}
{{- include "networking.ingress" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `defaultBackend`、`ingressClassName`、`rules`、`tls` 同层书写，不需要 `metadata`、`spec` 外层包装；`networking.ingressSpec` 也从同一层读取这四个字段，`spec` 嵌套写法不被读取。
- `metadata.name` 必填：`fullname` 与 `name` 均缺失或为空时中断；仅提供 `generateName` 无法渲染。名称按 RFC1035 标签校验，大写会被转为小写，下划线中断。
- `defaultBackend` 与 `rules` 至少提供一个，两者均缺失或为空时中断；同时提供时按 `defaultBackend → ingressClassName → rules → tls` 顺序并列输出。
- `defaultBackend` 接受 object 或 string；`rules` 接受 array 或 object；`tls` 只接受 array。类型不匹配时中断。
- `defaultBackend` 与每个 path 的 `backend` 中，`resource` 与 `service` 互斥必填，同时提供或均缺失时中断，不按官方字段顺序静默取其一。`resource` 委托 `definitions.typedLocalObjectReference`（`kind`、`name` 必填，`apiGroup` 可选）。
- `service.port` 的 `name` 与 `number` 互斥必填；`name` 为 ≤ 15 字符的 IANA 服务名且至少含一个字母，`number` 为 1–65535 的整数。
- `rules` 数组形态至少 1 个元素且元素必须为非空 object；object 形态以 host 为键，值必须是非空数组且元素全为 string，输出按 host 键字典序。`host` 允许 `*` 作为唯一最左标签，IP 地址中断。
- `rules` 与 `tls` 在渲染前去重、去空；`tls` 为空或 `[]` 时不输出该字段，元素可为 object 或 string 混排。
- `pathType` 取值为 `Exact`、`Prefix`、`ImplementationSpecific`（大小写不敏感，输出官方拼写）；`path` 可选，提供时必须以 `/` 开头。
- `defaultBackend` 字符串直接使用 `rules` 箭头右侧的后端简写。资源后端写作 `[apiGroup]/<kind>/<name>`，服务后端写作 `<name>:<name|number>`。忽略首尾空白，内部不允许空白。不得附加路径、路径类型或箭头。旧的空白或逗号分隔写法不再支持。
  - `/ConfigMap/CFG` 保留类型 `ConfigMap`，资源名转为 `cfg`，省略 `apiGroup`。指定组名时将其转为小写。
  - `WEB:80` 和 `WEB:HTTP` 均指向服务 `web`，分别输出数字端口 `80` 和命名端口 `http`。
- `tls` 元素简写为 `<secretName> [host, ...]`，使用逗号或空白分隔，连续分隔符折叠，空段丢弃。
- `rules` 对象以 host 为键，每个值是非空字符串数组。任一条目为空白、缺少必填字段或格式不符时中断渲染。
  - 资源后端使用 `[pathType:]<path> -> [apiGroup]/<kind>/<name>`。省略 `apiGroup` 时保留前导斜杠，如 `/API -> /ConfigMap/CFG`。输出保留 `ConfigMap`，资源名为 `cfg`，不输出 `apiGroup`。
  - 服务后端使用 `[pathType:]<path> -> <name:><name|number>`。服务名与端口之间必须有 `:`。例如 `/v1 -> WEB:HTTP` 指向服务 `web` 的命名端口 `http`，`/v1 -> web:80` 指向数字端口 `80`。
  - `path` 必须以 `/` 开头。`->` 两侧允许任意空白，字段分隔符 `:` 和 `/` 两侧不允许空白。
  - 匹配时忽略大小写。渲染时原样保留 `kind`、`path` 和 `host`，将提供的 `apiGroup`、资源名、服务名和端口名转为小写。`pathType` 归一为 `Exact`、`Prefix` 或 `ImplementationSpecific`，省略时显式输出 `Prefix`。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`metadata` 内固定为 `annotations → generateName → labels → name → namespace`；`spec` 内固定为 `defaultBackend → ingressClassName → rules → tls`；`resource` 内为 `apiGroup → kind → name`；`service` 内为 `name → port`；路径内为 `backend → path → pathType`；TLS 内为 `hosts → secretName`；不输出 `status`。

## `networking.ingressClass`

[`IngressClass.yaml`](k8s/IngressClass.yaml) 是 `networking.ingressClass` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.IngressClass`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.IngressClass -}}
{{- include "networking.ingressClass" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `controller`、`parameters` 同层书写，不需要 `metadata`、`spec` 外层包装；`networking.ingressClassSpec` 也从同一层读取这两个字段，`spec` 嵌套写法不被读取。
- `name` 必填：`fullname` 与 `name` 均缺失或为空时中断；名称按 RFC1035 标签校验，大写转为小写，下划线中断。仅提供 `generateName` 无法渲染，因为顶层模板要求 `metadata` 含 `name`；与 `name` 同时提供时 `generateName` 被忽略。
- IngressClass 为集群级资源，`metadata` 不输出 `namespace`，输入 `namespace` 被忽略。
- `controller` 必填，去首尾空白后判空；不做 `<domain>/<path>` 形式与 250 字符上限校验。
- `parameters` 可选，接受字符串或对象，两种写法等价且二选一；`parameters` 缺失或 `null` 时不输出该字段，显式空串、纯空白、空对象与其他类型中断。
- `parameters` 字符串为位置格式 `name kind [apiGroup] [scope] [namespace]`：分隔符为逗号或空白，两者等价可混用，连续分隔符折叠、空段丢弃，整体去首尾空白；段数必须为 2 至 5，超出时中断。
- 位置消歧：第 3 段大小写不敏感等于 `cluster` 或 `namespace` 时视为 `scope`，第 4 段为 `namespace`，此时不得存在第 5 段；否则第 3 段为 `apiGroup`，第 4 段为 `scope`，第 5 段为 `namespace`。未出现的段不写入输出。
- 对象形态下 `kind`、`name` 必填；`apiGroup`、`namespace`、`scope` 缺失或 `null` 时不输出，显式空串或纯空白时中断。五个字段以外的键静默忽略。
- `scope` 取值为 `Cluster` 或 `Namespace`（大小写不敏感，输出官方拼写），缺省时不输出、由 API 服务端默认 `Cluster`；其他取值中断。
- `scope` 与 `namespace` 互斥：`scope` 为 `Namespace` 时 `namespace` 必填；`scope` 为 `Cluster` 或未提供 `scope` 时禁止设置 `namespace`；违反时中断。
- `parameters` 内 `apiGroup`、`kind`、`name`、`namespace` 只校验非空 string，不做 RFC、长度或 API 组格式校验。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`metadata` 内为 `annotations → labels → name` 且不含 `namespace`；`spec` 内为 `controller → parameters`；`parameters` 内为 `apiGroup → kind → name → namespace → scope`；不输出 `status`。

## `networking.ipAddress`

[`IPAddress.yaml`](k8s/IPAddress.yaml) 是 `networking.ipAddress` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.IPAddress`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.IPAddress -}}
{{- include "networking.ipAddress" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `parentRef` 同层书写，不需要 `metadata`、`spec` 外层包装；`networking.ipAddressSpec` 也从同一层读取 `parentRef`，不接受 `spec` 嵌套写法。
- `name` 必填且必须是 IP 字面量：去首尾空白并转小写后校验 IPv4 或 IPv6，`192.0.2.10` 与 `2001:DB8::1` 通过；`192.0.2.256`、`192.0.02.1`、普通名称与含 `%` 的 zone 形式中断；无长度上限。仅提供 `generateName` 无法渲染。
- IPAddress 为集群级资源，`metadata` 不输出 `namespace`，输入 `namespace` 被忽略。
- `parentRef` 必填，接受字符串或对象。字符串固定四段 `group/resource/namespace/name`，以 `/` 分隔，整体去首尾空白，段内不得含 `/` 或空白；`group` 与 `namespace` 用空段表达省略（`/services//web`），省略的段不输出空字符串；`resource` 与 `name` 为空段时中断。
- 对象形态下 `resource` 与 `name` 必填，`group` 与 `namespace` 可选；`name` 复用 RFC1035、`namespace` 复用 RFC1123，`group` 与 `resource` 只校验非空 string。
- 字符串与对象两种写法等价且二选一；`parentRef` 缺失、为空、纯空白或类型非法时中断。
- `labels` 为空时按既有规则派生 `name` 标签：IPv4 名称可派生，IPv6 名称因含 `:` 无法派生；显式 `labels` 与 `helmLabels` 不受影响。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`metadata` 内为 `annotations → labels → name` 且不含 `namespace`；`spec` 内为 `parentRef`，其内固定为 `group → name → namespace → resource`；不输出 `status`。

## `networking.networkPolicy`

[`NetworkPolicy.yaml`](k8s/NetworkPolicy.yaml) 是 `networking.networkPolicy` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.NetworkPolicy`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.NetworkPolicy -}}
{{- include "networking.networkPolicy" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `egress`、`ingress`、`podSelector`、`policyTypes` 同层书写，不需要 `metadata`、`spec` 外层包装；`networking.networkPolicySpec` 也从同一层读取这四个字段，`spec` 嵌套写法不被读取。
- `metadata.name` 必填：`fullname` 与 `name` 均缺失或为空时中断；仅提供 `generateName` 无法渲染。名称按 RFC1035 标签校验，大写转为小写，下划线中断；NetworkPolicy 为命名空间级资源，`namespace` 缺失时输出 `default`。
- `spec` 只在有输出时渲染：`egress`、`ingress`、`podSelector`、`policyTypes` 全部缺失或为空时，模板只输出 `apiVersion`、`kind`、`metadata`，不输出 `spec` 键。
- `egress` 与 `ingress` 接受 `array<object|string>`：object 元素走原生规则结构，string 元素按抽象行归一化，两者可在同一数组混排，其他类型中断；规则按归一化结果整组去重，空结果不输出该字段。
- 原生规则对象中 `ports` 与 `to`（egress）或 `from`（ingress）至少提供一个，两者均缺失或为空数组时中断，避免把「允许全部」静默反转为「拒绝全部」。
- `NetworkPolicyPort` 的 `endPort`、`port`、`protocol` 至少提供一个；`endPort` 仅在 `port` 为整数端口时可用且必须 `>= port`；`port` 为纯数字（含纯数字字符串）时按 1–65535 输出整数，否则按命名端口校验（≤ 15 字符、小写字母/数字/非相邻中划线、至少含一个字母）；`protocol` 枚举为 `SCTP`、`TCP`、`UDP`（大小写不敏感，输出官方拼写）。
- `NetworkPolicyPeer` 的 `ipBlock`、`namespaceSelector`、`podSelector` 互斥且至少提供一个：全缺时中断，`ipBlock` 与任一 selector 并存时中断。`namespaceSelector` 与 `podSelector` 的空对象输出 `{}`，非空对象委托 `definitions.labelSelector`，其 `matchLabels` 必填。
- `ipBlock.cidr` 必填且必须带 `/prefix`：IPv4 前缀 0–32、IPv6 前缀 0–128，裸 IP、多个 `/`、含 `%zone` 或前缀越界时中断。`except` 元素允许单项内写多个 CIDR，按逗号或空白拆分后去重去空；与 `cidr` 地址族不同时中断，IPv4 下必须落在 `cidr` 内，IPv6 下本层不校验归属。
- `NetworkPolicySpec.podSelector` 缺失、为 `null` 或为空对象时不输出，由 API 服务端默认为空选择器（匹配命名空间内全部 Pod）；非 object 类型中断。
- `policyTypes` 元素允许把多个值写进单个字符串，按逗号或空白拆分；取值仅 `Ingress`、`Egress`（大小写不敏感，输出官方拼写），去重后固定按 `Ingress → Egress` 顺序输出，含其他取值时中断，为空时省略。
- 抽象行形式为 `<cidr> [except...] -> [port-endPort][/protocol] ...`：`->` 必须恰好出现一次；两侧按逗号或空白拆分，左侧第 1 段为 `cidr`、其余为 `except`，右侧每段只接受数字端口；两侧皆空的元素被丢弃。抽象行只表达 `ipBlock`，selector 与命名端口必须使用 object 元素。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`metadata` 内固定为 `annotations → generateName → labels → name → namespace`；`spec` 内固定为 `egress → ingress → podSelector → policyTypes`；出向规则内为 `ports → to`，入向规则内为 `from → ports`；peer 内为 `ipBlock → namespaceSelector → podSelector`；端口内为 `endPort → port → protocol`；网段内为 `cidr → except`；不输出 `status`。

## `networking.serviceCIDR`

[`ServiceCIDR.yaml`](k8s/ServiceCIDR.yaml) 是 `networking.serviceCIDR` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ServiceCIDR`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.ServiceCIDR -}}
{{- include "networking.serviceCIDR" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `cidrs` 同层书写，不需要 `metadata`、`spec` 外层包装；`networking.serviceCIDRSpec` 也同样从同一层读取 `cidrs`，`spec` 嵌套写法不被读取。
- `metadata.name` 必填：`fullname` 与 `name` 均缺失或为空时中断；仅提供 `generateName` 无法渲染。名称按 RFC1035 标签校验，大写转为小写，下划线中断。
- ServiceCIDR 为集群级资源，`metadata` 不输出 `namespace`，输入 `namespace` 被忽略。
- `cidrs` 必填且为 string array：缺失、`null`、空数组、非 array 或元素非 string 时中断；整体拆分并去除空段后无剩余 CIDR 时中断。
- 每个元素可写一个 CIDR，也可在单项内写多个 CIDR；分隔符为逗号或空白，两者等价且可混用，连续分隔符折叠、空段丢弃。
- 每个 CIDR 复用 `base.net.cidr`：必须恰好包含一个 `/`；地址必须为标准 IPv4 或 IPv6，IPv6 禁止 `%zone` 后缀；IPv4 前缀 0–32、IPv6 前缀 0–128，前缀必须为无符号十进制整数。裸 IP、多个 `/`、非 CIDR 文本与越界前缀中断。
- 输出统一为 `address/prefix`，地址保留原文（不压缩 IPv6、不改大小写），前缀输出十进制整数，如 `10.0.0.0/08` 输出 `10.0.0.0/8`。
- 拆分片段与规范化结果均按整项静默去重，保留首次出现位置；去重后必须为 1–2 项，且每种 IP 地址族最多 1 项（以是否含 `:` 区分 IPv6，含 IPv4-mapped），超过 2 项或同族重复时中断。数量判定发生在去重之后，「10.0.0.0/8」重复两次再加一个 IPv6 网段可正常输出 2 项。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`metadata` 内为 `annotations → labels → name` 且不含 `namespace`；`spec` 内固定为 `cidrs`；不输出 `status`。

## `policy.podDisruptionBudget`

[`PodDisruptionBudget.yaml`](k8s/PodDisruptionBudget.yaml) 是 `policy.podDisruptionBudget` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.PodDisruptionBudget`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.PodDisruptionBudget -}}
{{- include "policy.podDisruptionBudget" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `maxUnavailable`、`minAvailable`、`selector`、`unhealthyPodEvictionPolicy` 同层书写，不需要 `metadata`、`spec` 外层包装；`policy.podDisruptionBudgetSpec` 也从同一层读取这四个字段，`spec` 嵌套写法不被读取。
- `metadata.name` 必填：`fullname` 与 `name` 均缺失或为空时中断；仅提供 `generateName` 无法渲染。名称按 RFC1035 标签校验，大写转为小写，下划线中断；PodDisruptionBudget 为命名空间级资源，`namespace` 缺失时输出 `default`。
- `maxUnavailable` 与 `minAvailable` 为 IntOrString，恰好设置一个：两者皆缺失（含 `null` 或空字符串）时中断；两者同时设置时中断，不按官方顺序静默取其一。
- IntOrString 接受非负整数或 `0%`–`100%` 的整数百分比，含纯整数字符串写法（如 `"3"`）；负数、超过 `100%` 的百分比、小数与其他文本中断。数字输出为 integer，百分比保留原文本，省略时不补 API 默认值。
- `selector` 缺失、为 `null` 或为空字符串时不输出；非 object 类型中断。空对象语义仅对调用方上下文直接提供的 `selector: {}` 生效，输出空选择器表示选择命名空间内全部 Pod；仅置于 `.Values` 或通过 `selectorAlias` / `_alias` 提供的空对象视为未设置，不输出该字段。
- 非空 `selector` 委托 `definitions.labelSelector`，其 `matchLabels` 必填且不得为空；`matchExpressions` 支持字符串简写与原生对象，枚举为 `In`、`NotIn`、`Exists`、`DoesNotExist`。
- `unhealthyPodEvictionPolicy` 缺失、为 `null` 或为空字符串时不输出，由 API 采用 `IfHealthyBudget` 默认行为；输入大小写不敏感地归一化为 `AlwaysAllow` 或 `IfHealthyBudget`（输出官方拼写），其他取值与非 string 标量中断，失败信息列出允许值。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`metadata` 内固定为 `annotations → generateName → labels → name → namespace`；`spec` 内固定为 `maxUnavailable → minAvailable → selector → unhealthyPodEvictionPolicy`；`selector` 内为 `matchExpressions → matchLabels`；不输出 `status`。

## `rbac.clusterRole`

[`ClusterRole.yaml`](k8s/ClusterRole.yaml) 是 `rbac.clusterRole` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ClusterRole`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.ClusterRole -}}
{{- include "rbac.clusterRole" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `aggregationRule`、`rules` 同层书写，不需要 `metadata`、`spec` 外层包装；不支持抽象字符串简写。
- `metadata.name` 必填：`fullname` 与 `name` 均缺失或为空时中断；仅提供 `generateName` 无法渲染。名称按 RBAC 名称规则校验：去空白并保留大小写，字符仅限字母、数字与 `.` `_` `:` `-`，首尾必须为字母或数字，≤ 253。
- ClusterRole 为集群级资源，`metadata` 不输出 `namespace`，输入 `namespace` 被忽略。
- `aggregationRule` 可选：缺失、`null` 或空对象不输出；非 object 类型中断。非空时委托 `definitions.aggregationRule`，其 `clusterRoleSelectors` 缺失、`null` 或空数组时返回空内容，此时不输出 `aggregationRule`。
- `clusterRoleSelectors` 元素为空对象 `{}` 时保留并输出 `{}`（匹配所有对象，代表全部 ClusterRole），不得丢弃；非空元素委托 `definitions.labelSelector`，`matchLabels` 必填非空，`matchExpressions` 支持字符串简写与原生对象，枚举为 `In`、`NotIn`、`Exists`、`DoesNotExist`。选择器按渲染结果完全相等去重并保留首次出现顺序。
- `rules` 可选：非 array 或元素非 object 时中断；逐项委托 `definitions.policyRule`，空结果丢弃，按渲染结果去重并保持首次出现顺序，去重后为空时不输出 `rules`。
- `definitions.policyRule` 五个字段均可选：`apiGroups` 去首尾空白后保留显式空字符串 `""`（core API group）并去重，其余字段去空去重；非 array 或元素非 string 时中断。`nonResourceURLs` 与 `apiGroups`、`resourceNames`、`resources` 互斥；`*` 仅允许作为完整最后一段（元素等于 `*`，或以 `/*` 结尾且此前不含 `*`），非法位置中断。
- 输出顺序为 `apiVersion → kind → aggregationRule → metadata → rules`；`metadata` 内为 `annotations → generateName → labels → name` 且不含 `namespace`；`aggregationRule` 内为 `clusterRoleSelectors`；`rules` 元素内为 `apiGroups → nonResourceURLs → resourceNames → resources → verbs`；不输出 `status`。

## `rbac.clusterRoleBinding`

[`ClusterRoleBinding.yaml`](k8s/ClusterRoleBinding.yaml) 是 `rbac.clusterRoleBinding` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ClusterRoleBinding`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.ClusterRoleBinding -}}
{{- include "rbac.clusterRoleBinding" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `roleRef`、`subjects` 同层书写，不需要 `metadata` 外层包装；不支持抽象字符串简写。
- `metadata.name` 必填：`fullname` 与 `name` 均缺失或为空时中断；仅提供 `generateName` 无法渲染。名称按 RBAC 名称规则校验：去空白并保留大小写，字符仅限字母、数字与 `.` `_` `:` `-`，首尾必须为字母或数字，≤ 253。
- ClusterRoleBinding 为集群级资源，`metadata` 不输出 `namespace`，输入 `namespace` 被忽略。
- `roleRef` 必填：缺失、`null`、空对象或非 object 类型时中断并指出 `roleRef`；非空对象委托 `definitions.roleRef`，`kind` 与 `name` 必填，`apiGroup` 可选且不补默认值，也不校验格式。
- `subjects` 可选：非 array 或元素非 object 时中断；逐项委托 `old.subject`，按渲染结果完全相等去重并保留首次出现顺序，为空时不输出。`old.subject` 中 `kind` 与 `name` 必填，`kind` 大小写不敏感归一化为 `User`、`Group` 或 `ServiceAccount`；`ServiceAccount` 要求 `namespace` 非空且禁止非空 `apiGroup`，`User` 或 `Group` 禁止非空 `namespace`，且不自动补默认 `apiGroup`。
- 输出顺序为 `apiVersion → kind → metadata → roleRef → subjects`；`metadata` 内为 `annotations → generateName → labels → name` 且不含 `namespace`；`roleRef` 内为 `apiGroup → kind → name`；`subjects` 元素内为 `apiGroup → kind → name → namespace`；不输出 `status`。

## `rbac.rbacCluster`

[`RbacCluster.yaml`](k8s/RbacCluster.yaml) 是 `rbac.rbacCluster` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本组字段放在 `.Values.RbacCluster`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.RbacCluster -}}
{{- include "rbac.rbacCluster" . -}}
```

### 注意事项

- 一次输出 `ServiceAccount`、`ClusterRole`、`ClusterRoleBinding` 三个 YAML 文档，固定顺序、文档间以 `---` 分隔、首尾不输出 `---`；各资源 `apiVersion`、`kind` 固定，输入被忽略。
- 顶层形态使用扁平输入：ObjectMeta 通用字段与 `serviceAccount`、`role`、`roleBinding` 三个 map 同层书写，不需要 `metadata` 外层包装；子 map 缺失、`null` 或空对象 `{}` 按空 map 处理，非 object 类型时中断。
- 顶层通用元数据作为三个子 map 的继承默认值，按 `base.get` 四层来源与 `_alias` > 同级 `<key>Alias` 优先级解析；子 map 显式字段覆盖顶层继承值，`labels` / `annotations` 按子 map 键覆盖同名键并合并其余键；顶层 `name` / `fullname` 通过 `$roleName` 影响缺省 ClusterRole 与 ClusterRoleBinding 名称；渲染不修改调用方上下文。
- `serviceAccount` 委托 `core.serviceAccount`：显式提供 `name` / `fullname` 时不追加后缀；否则由顶层名称推导并追加 `-cluster` 后缀（追加后仍须满足 RFC1035 标签，≤ 63）；`$saName` 同时写入 `ServiceAccount.metadata.name` 与 `subjects`。
- 统一 namespace 优先级为 `serviceAccount.namespace` > 顶层继承 `namespace` > `default`；仅 `ServiceAccount` 与 subjects 使用，`ClusterRole` 与 `ClusterRoleBinding` 严禁输出 `namespace`，输入被忽略。
- `role` 委托 `rbac.clusterRole`：显式 `name` / `fullname` 覆盖顶层继承名称；未显式指定时取顶层名称作为 `$roleName`；`ClusterRoleBinding` 名称缺省等于 `$roleName`，显式值优先；`roleRef.name` 缺省取 `$roleName`。
- `roleBinding` 委托 `rbac.clusterRoleBinding`：`roleRef` 缺省补齐 `apiGroup: rbac.authorization.k8s.io`、`kind: ClusterRole` 与 `name: $roleName`；显式 `roleRef` 字段优先并受 `definitions.roleRef` 校验约束；`roleRef.kind` 仅接受 `Role` / `ClusterRole`（大小写不敏感，输出官方拼写），集群模式下设为 `Role` 时中断报错。
- `subjects` 缺失、`null` 或为空数组时自动生成单个 `ServiceAccount` subject（`name: $saName`、`namespace: 统一 namespace`、不输出 `apiGroup`）；显式提供时保留全部条目，仅补齐 `kind=ServiceAccount` 且缺失 `name` / `namespace` 的字段，User / Group 条目不受影响。
- 输出顺序为 `ServiceAccount → ClusterRole → ClusterRoleBinding`；`ClusterRole` 内为 `apiVersion → kind → aggregationRule → metadata → rules`，`ClusterRoleBinding` 内为 `apiVersion → kind → metadata → roleRef → subjects`；不输出 `status`。

## `rbac.rbacNsd`

[`RbacNsd.yaml`](k8s/RbacNsd.yaml) 是 `rbac.rbacNsd` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本组字段放在 `.Values.RbacNsd`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.RbacNsd -}}
{{- include "rbac.rbacNsd" . -}}
```

### 注意事项

- 一次输出 `ServiceAccount`、`Role`、`RoleBinding` 三个 YAML 文档，固定顺序、文档间以 `---` 分隔、首尾不输出 `---`；各资源 `apiVersion`、`kind` 固定，输入被忽略。
- 顶层形态使用扁平输入：ObjectMeta 通用字段与 `serviceAccount`、`role`、`roleBinding` 三个 map 同层书写，不需要 `metadata` 外层包装；子 map 缺失、`null` 或空对象 `{}` 按空 map 处理，非 object 类型时中断。
- 顶层通用元数据作为三个子 map 的继承默认值，按 `base.get` 四层来源与 `_alias` > 同级 `<key>Alias` 优先级解析；子 map 显式字段覆盖顶层继承值，`labels` / `annotations` 按子 map 键覆盖同名键并合并其余键；顶层 `name` / `fullname` 通过 `$roleName` 影响缺省 Role 与 RoleBinding 名称；渲染不修改调用方上下文。
- `serviceAccount` 委托 `core.serviceAccount`：显式提供 `name` / `fullname` 时不追加后缀；否则由顶层名称推导并追加 `-ns` 后缀（追加后仍须满足 RFC1035 标签，≤ 63）；`$saName` 同时写入 `ServiceAccount.metadata.name` 与 `subjects`。
- 统一 namespace 优先级为 `serviceAccount.namespace` > 顶层继承 `namespace` > `default`，写入三个资源的 `metadata.namespace` 与 subjects；`role` 或 `roleBinding` 显式 `namespace` 标准化后与统一值不一致时中断报错。
- `role` 委托 `rbac.role`：显式 `name` / `fullname` 覆盖顶层继承名称；未显式指定时取顶层名称作为 `$roleName`；`RoleBinding` 名称缺省等于 `$roleName`，显式值优先；`roleRef.name` 缺省取 `$roleName`。
- `roleBinding` 委托 `rbac.roleBinding`：`roleRef` 缺省补齐 `apiGroup: rbac.authorization.k8s.io`、`kind: Role` 与 `name: $roleName`；显式 `roleRef` 字段优先并受 `definitions.roleRef` 校验约束；命名空间级允许将 `roleRef.kind` 显式覆盖为 `ClusterRole`（跨级绑定），仅接受 `Role` / `ClusterRole`（大小写不敏感，输出官方拼写），其他值中断。
- `subjects` 缺失、`null` 或为空数组时自动生成单个 `ServiceAccount` subject（`name: $saName`、`namespace: 统一 namespace`、不输出 `apiGroup`）；显式提供时保留全部条目，仅补齐 `kind=ServiceAccount` 且缺失 `name` / `namespace` 的字段，User / Group 条目不受影响。
- 输出顺序为 `ServiceAccount → Role → RoleBinding`；`Role` 内为 `apiVersion → kind → metadata → rules`，`RoleBinding` 内为 `apiVersion → kind → metadata → roleRef → subjects`；不输出 `status`。

## `rbac.role`

[`Role.yaml`](k8s/Role.yaml) 是 `rbac.role` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Role`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.Role -}}
{{- include "rbac.role" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `rules` 同层书写，不需要 `metadata`、`spec` 外层包装；不支持抽象字符串简写。
- `metadata.name` 必填：`fullname` 与 `name` 均缺失或为空时中断；仅提供 `generateName` 无法渲染。名称按 RBAC 名称规则校验：去空白并保留大小写，字符仅限字母、数字与 `.` `_` `:` `-`，首尾必须为字母或数字，≤ 253；Role 为命名空间级资源，`namespace` 缺失时输出 `default`。
- `rules` 可选，处理规则与 `rbac.clusterRole` 相同：非 array 或元素非 object 时中断；逐项委托 `definitions.policyRule`，空结果丢弃，按渲染结果去重并保持首次出现顺序，去重后为空时不输出。
- `definitions.policyRule` 五个字段均可选：`apiGroups` 保留显式空字符串 `""` 并去重，其余字段去空去重；`nonResourceURLs` 与 `apiGroups`、`resourceNames`、`resources` 互斥；`*` 仅允许作为完整最后一段。
- 输出顺序为 `apiVersion → kind → metadata → rules`；`metadata` 内为 `annotations → generateName → labels → name → namespace`；`rules` 元素内为 `apiGroups → nonResourceURLs → resourceNames → resources → verbs`；不输出 `status`。

## `rbac.roleBinding`

[`RoleBinding.yaml`](k8s/RoleBinding.yaml) 是 `rbac.roleBinding` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.RoleBinding`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.RoleBinding -}}
{{- include "rbac.roleBinding" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `roleRef`、`subjects` 同层书写，不需要 `metadata` 外层包装；不支持抽象字符串简写。
- `metadata.name` 必填：`fullname` 与 `name` 均缺失或为空时中断；仅提供 `generateName` 无法渲染。名称按 RBAC 名称规则校验：去空白并保留大小写，字符仅限字母、数字与 `.` `_` `:` `-`，首尾必须为字母或数字，≤ 253；RoleBinding 为命名空间级资源，`namespace` 缺失时输出 `default`。
- `roleRef` 必填：缺失、`null`、空对象或非 object 类型时中断并指出 `roleRef`；非空对象委托 `definitions.roleRef`，`kind` 与 `name` 必填，`apiGroup` 可选且不补默认值，也不校验格式。
- `subjects` 可选：非 array 或元素非 object 时中断；逐项委托 `old.subject`，按渲染结果完全相等去重并保留首次出现顺序，为空时不输出。`old.subject` 中 `kind` 与 `name` 必填，`kind` 大小写不敏感归一化为 `User`、`Group` 或 `ServiceAccount`；`ServiceAccount` 要求 `namespace` 非空且禁止非空 `apiGroup`，`User` 或 `Group` 禁止非空 `namespace`，且不自动补默认 `apiGroup`。
- 输出顺序为 `apiVersion → kind → metadata → roleRef → subjects`；`metadata` 内为 `annotations → generateName → labels → name → namespace`；`roleRef` 内为 `apiGroup → kind → name`；`subjects` 元素内为 `apiGroup → kind → name → namespace`；不输出 `status`。

## `scheduling.priorityClass`

[`PriorityClass.yaml`](k8s/PriorityClass.yaml) 是 `scheduling.priorityClass` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.PriorityClass`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.PriorityClass -}}
{{- include "scheduling.priorityClass" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `description`、`globalDefault`、`preemptionPolicy`、`value` 同层书写，不需要 `metadata` 外层包装。
- `metadata.name` 必填：`fullname` 与 `name` 均缺失或为空时中断；仅提供 `generateName` 无法渲染。名称按 RFC1035 标签校验，大写转为小写，下划线中断。
- PriorityClass 为集群级资源，`metadata` 不输出 `namespace`，输入 `namespace` 被忽略。
- `description` 可选：按 YAML 标量语义解码并去除首尾空白，缺失、`null`、空字符串或仅空白时不输出；非 string 标量中断。
- `globalDefault` 可选：接受原生 boolean 或任意大小写字符串 `true` / `false`，归一化为小写布尔值，显式 `false` 也输出；缺失、`null`、空字符串与仅空白字符串时省略；无法归一化为布尔值时中断。
- `preemptionPolicy` 可选：大小写不敏感归一化为 `Never` 或 `PreemptLowerPriority`（输出官方拼写）；缺失、`null`、空字符串或仅空白时不输出，不补 API 默认值；其他取值与非 string 标量中断，失败信息列出允许值。
- `value` 必填：接受原生整数、无小数浮点与带正负号的纯数字字符串，经 `base.signedInt` 归一化后校验 `-2147483648` 到 `1000000000` 闭区间，输出 integer；越界、小数、非数字字符串与 bool/array/map 中断，缺失、`null`、空字符串或仅空白字符串同样中断。
- 输出顺序为 `apiVersion → kind → description → globalDefault → metadata → preemptionPolicy → value`；`metadata` 内为 `annotations → generateName → labels → name` 且不含 `namespace`；不输出 `status`。

## `storage.storageClass`

[`StorageClass.yaml`](k8s/StorageClass.yaml) 是 `storage.storageClass` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.StorageClass`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.StorageClass -}}
{{- include "storage.storageClass" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `allowVolumeExpansion`、`allowedTopologies`、`mountOptions`、`parameters`、`provisioner`、`reclaimPolicy`、`volumeBindingMode` 同层书写，不需要 `metadata` 外层包装。
- StorageClass 为集群级资源，`metadata` 不输出 `namespace`，输入 `namespace` 被忽略；`metadata` 必须可生成有效内容：`name` 或 `fullname` 至少提供一个，或仅提供 `generateName` 时同时提供有效 `labels` / `helmLabels`；名称按 RFC1035 标签校验，大写转为小写，下划线中断。
- `provisioner` 必填：缺失、`null`、空字符串或仅空白时中断；去除首尾空白后输出，不校验格式与长度。
- `allowVolumeExpansion` 可选：接受原生 boolean 或任意大小写字符串 `true` / `false`，归一化为小写布尔值，显式 `false` 也输出；缺失、`null`、空字符串或仅空白时不输出；其他取值或类型中断。
- `allowedTopologies` 可选：缺失、`null`、空数组或清洗后无有效 term 时不输出；非数组、元素既非 string 也非 object、字符串条目缺少 values 段时中断。字符串条目按逗号或空白拆分，第 1 段为 key、其余段为 values，每个字符串条目生成仅含单个 requirement 的 `TopologySelectorTerm`；对象条目按原生 `TopologySelectorTerm` 处理；空白字符串条目与空 term 被移除，结果去重后输出。
- `allowedTopologies` 的 `TopologySelectorLabelRequirement`：`key` 必填并按标签键语法校验；`values` 必填非空 string array，去首尾空白、去空去重后输出，不额外校验标签值语法。
- `mountOptions` 可选：只接受 string array，元素去首尾空白、去空并去重后非空时输出；非数组或元素非 string 时中断；不校验选项内容。
- `parameters` 可选：`map[string]string`，空对象不输出，非 object 或键值非 string 时中断；不限制空键、条目数量与累计大小。
- `reclaimPolicy` 可选：大小写不敏感归一化为 `Delete`、`Recycle` 或 `Retain`；缺失或空白时不输出，非法值中断。
- `volumeBindingMode` 可选：大小写不敏感归一化为 `Immediate` 或 `WaitForFirstConsumer`；缺失或空白时不输出，非法值中断。
- 输出顺序为 `apiVersion → kind → allowVolumeExpansion → allowedTopologies → metadata → mountOptions → parameters → provisioner → reclaimPolicy → volumeBindingMode`；`metadata` 内为 `annotations → generateName → labels → name` 且不含 `namespace`；不输出 `status`。

## `storage.volumeAttributesClass`

[`VolumeAttributesClass.yaml`](k8s/VolumeAttributesClass.yaml) 是 `storage.volumeAttributesClass` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.VolumeAttributesClass`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.VolumeAttributesClass -}}
{{- include "storage.volumeAttributesClass" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `driverName`、`parameters` 同层书写，不需要 `metadata` 外层包装。
- VolumeAttributesClass 为集群级资源，`metadata` 不输出 `namespace`，输入 `namespace` 被忽略；`metadata` 必须可生成有效内容：`name` 或 `fullname` 至少提供一个，或仅提供 `generateName` 时同时提供有效 `labels` / `helmLabels`；名称按 RFC1035 标签校验，大写转为小写，下划线中断。
- `driverName` 必填：缺失、`null`、空字符串或仅空白时中断；去除首尾空白后输出，不校验驱动名格式与长度。
- `parameters` 必填且为非空 `map[string]string`：缺失、`null`、空对象、非 object、空键（去首尾空白后为空）或键值非 string 时中断；值允许空字符串。
- `parameters` 条目数不超过 512，所有键与值的 UTF-8 字节长度累计不超过 262144；键名仅用于判空，输出保留原始键名与值。
- 输出顺序为 `apiVersion → kind → driverName → metadata → parameters`；`metadata` 内为 `annotations → generateName → labels → name` 且不含 `namespace`；不输出 `status`。

## `storagemigration.storageVersionMigration`

[`StorageVersionMigration.yaml`](k8s/StorageVersionMigration.yaml) 是 `storagemigration.storageVersionMigration` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.StorageVersionMigration`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.StorageVersionMigration -}}
{{- include "storagemigration.storageVersionMigration" . -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `resource` 同层书写，不需要 `metadata`、`spec` 外层包装；`storagemigration.storageVersionMigrationSpec` 也从同一层读取 `resource`，`spec` 嵌套写法不被读取。
- StorageVersionMigration 为集群级资源，`metadata` 不输出 `namespace`，输入 `namespace` 被忽略；`metadata` 必须可生成有效内容：`name` 或 `fullname` 至少提供一个，或仅提供 `generateName` 时同时提供有效 `labels` / `helmLabels`；名称按 RFC1035 标签校验，大写转为小写，下划线中断。
- `spec` 只在有输出时渲染：`resource` 缺失、`null`、空字符串或仅空白时，模板只输出 `apiVersion`、`kind`、`metadata`，不输出 `spec` 键。
- `resource` 可选，接受原生 `GroupResource` 对象或 `<resource> <group>` 抽象字符串；原生对象为空对象 `{}`、类型既非 object 也非 string 时中断；非 string 字段中断。
- `resource` 抽象字符串固定 2 段，资源在前、API group 在后；段间分隔符为一个或多个空格或逗号，两者等价且可混用，首尾空白忽略。
- 抽象字符串的空段必须显式写成 `""` 或 `''`（两段均为空值允许）；非空段必须为不含空格或逗号的裸 token，非空段带单引号或双引号时中断；段数不是 2、存在未加引号的空段（如 `pods,`、`,apps`）或无法分割为 2 段时中断。
- `GroupResource` 的 `group` 与 `resource` 均必填且为 string：缺失、`null` 或非 string 时中断；显式空字符串允许并渲染为 `""`；按 YAML 标量语义解码并去除首尾空白，空白值输出 `""`，非空值保留原文，两个字段始终以双引号标量输出；不校验名称格式与枚举。
- `GroupResource` 字段取值遵循四层来源优先级（上下文自身 > `.Context` > `.Values` > `.Values.global`）与 `_alias` > 同名 `<字段>Alias` 规则：同源内先取 `_alias` 表项，再取非空别名、空别名回退规范键、别名不跨来源；显式空字符串不阻止回退到低优先级非空值，低优先级空字符串按未提供处理；全部来源无取值但直接上下文存在非 `null` 的规范键或同级别名时输出 `""`，否则按必填缺失中断。
- 输出顺序为 `apiVersion → kind → metadata → spec`；`metadata` 内为 `annotations → generateName → labels → name` 且不含 `namespace`；`spec` 内为 `resource`，`resource` 内为 `group → resource`；不输出 `status`。

## `tencent.tke.serviceConfig.tkeServiceConfig`

[`TkeServiceConfig.yaml`](tencent/TkeServiceConfig.yaml) 是 `tencent.tke.serviceConfig.tkeServiceConfig` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.TkeServiceConfig`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.TkeServiceConfig -}}
{{- include "tencent.tke.serviceConfig.tkeServiceConfig" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `l7Listeners`、`l4Listeners` 同层书写，不需要 `metadata`、`spec` 或 `loadBalancer` 外层包装；`loadBalancer` 包装键不被读取。模板固定输出 `cloud.tencent.com/v1alpha1` 的 `TkeServiceConfig`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；TkeServiceConfig 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 为可选字符串键值映射，值必须为字符串，示例中显式列出。
- 示例末尾附带 Ingress 与 Service 引用示例，并分别列出 TKE Ingress / Service `annotations` 参考（含 `ingress.cloud.tencent.com/tke-service-config`、`service.cloud.tencent.com/tke-service-config` 与对应 `...-auto` 等全部可配置注解，只读注解不列出）；注释项按场景启用，互斥注解不要同时启用。
- 在 Ingress 中通过 `metadata.annotations` 显式引用 TkeServiceConfig：`ingress.cloud.tencent.com/tke-service-config: <config-name>`；自动创建使用 `ingress.cloud.tencent.com/tke-service-config-auto: "true"`，两个注解互斥。TkeServiceConfig 需与 Ingress 处于同一命名空间。Service 通过在 Service 的 `metadata.annotations` 中配置 `service.cloud.tencent.com/tke-service-config: <config-name>` 或 `service.cloud.tencent.com/tke-service-config-auto: "true"` 引用。
- `l7Listeners` 与 `l4Listeners` 至少提供一个非空数组，数组保持输入顺序；只接受原生对象数组，字符串简写、`null` 元素或空对象元素时中断。
- L7 Listener 只接受原生对象：`protocol` 必填（`HTTP` | `HTTPS`，忽略大小写归一化）；`port` 必填（1～65535）；`listenerName`、`defaultServer` 可选且非空时去除首尾空白；`keepaliveEnable` 可选整数；`snatEnable` 可选（显式 `false` 也输出，`keepaliveEnable` 为 `1` 时不能为 `false`）；`domains` 必填非空对象数组。Domain 的 `domain` 必填（显式空字符串表示使用 VIP，必须输出 `domain: ""`），`http2` 可选，`rules` 必填非空对象数组。DomainRule 的 `url` 必填非空；`forwardType` 可选（`HTTP` | `HTTPS` | `GRPC`）；`session`、`healthCheck` 可选原生对象；`scheduler` 可选（`WRR` | `LEAST_CONN` | `IP_HASH`）。
- L4 Listener 只接受原生对象：`protocol` 必填（`TCP` | `UDP` | `TCP_SSL` | `QUIC`，忽略大小写归一化）；`port` 必填（1～65535）；`listenerName` 可选；`snatEnable`、`deregisterTargetRst` 可选（显式 `false` 也输出）；`session`、`healthCheck`、`proxyProtocol` 可选原生对象；`scheduler` 可选（`WRR` | `LEAST_CONN`）；`idleConnectTimeout` 可选且仅 `TCP`/`UDP` 允许（10～1980）。
- `session` 的 `enable` 必填，`sessionExpireTime` 可选且为 30～3600 的整数。L7 `healthCheck` 的 `enable` 必填，`intervalTime` 同时提供时须大于 `timeout`，`httpCheckMethod` 为 `HEAD` | `GET`，`httpCode` 为 1～31，`sourceIpType` 为 `0` | `1`，`checkType` 为 `HTTP` | `HTTPS` | `TCP` | `GRPC`；`forwardType` 为 `HTTPS` 时 `checkType` 只能为 `TCP` 或 `HTTPS`，为 `GRPC` 时只能为 `TCP` 或 `GRPC`。
- L4 `healthCheck` 的 `enable` 必填，`checkType` 为 `TCP` | `HTTP` | `CUSTOM`，`intervalTime` 为 5～300，`healthNum`/`unHealthNum` 为 2～10，`timeout` 为 2～60 且小于 `intervalTime`，`httpCode` 为 1～31，`httpCheckDomain` 提供时不能为空，`httpVersion` 为 `HTTP/1.0` | `HTTP/1.1` 且 `checkType` 为 `HTTP` 时必填；`proxyProtocol.enable` 可选，空对象不输出该字段。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 内为 `annotations → labels → name → namespace`；`spec` 内为 `loadBalancer`，其下按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `gcp.gke.frontendConfig.frontendConfig`

[`FrontendConfig.yaml`](gcp/FrontendConfig.yaml) 是 `gcp.gke.frontendConfig.frontendConfig` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.FrontendConfig`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.FrontendConfig -}}
{{- include "gcp.gke.frontendConfig.frontendConfig" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `sslPolicy`、`redirectToHttps` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `networking.gke.io/v1beta1` 的 `FrontendConfig`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；FrontendConfig 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 为可选字符串键值映射，值必须为字符串，示例中显式列出。
- `sslPolicy` 可选且为 string：非空时去除首尾空白输出；缺失、`null`、空字符串或仅空白时省略。
- `redirectToHttps` 可选且只接受原生对象：缺失、`null`、空字符串、仅空白或空对象 `{}` 时省略；配置时 `enabled` 必填（缺失、`null`、空字符串或仅空白时中断；显式 `true`/`false` 输出）；`responseCodeName` 可选，枚举 `MOVED_PERMANENTLY_DEFAULT`、`FOUND`、`SEE_OTHER`、`TEMPORARY_REDIRECT`、`PERMANENT_REDIRECT`（忽略大小写归一化为官方拼写），非法值中断。
- 在 Ingress 中通过 `metadata.annotations` 引用：`networking.gke.io/v1beta1.FrontendConfig: <frontend-config-name>`；需与 FrontendConfig 处于同一命名空间。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；不输出 `status`。

## `gcp.gke.backendConfig.backendConfig`

[`BackendConfig.yaml`](gcp/BackendConfig.yaml) 是 `gcp.gke.backendConfig.backendConfig` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.BackendConfig`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.BackendConfig -}}
{{- include "gcp.gke.backendConfig.backendConfig" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `timeoutSec`、`cdn`、`connectionDraining`、`healthCheck`、`securityPolicy`、`logging`、`iap`、`sessionAffinity`、`customRequestHeaders`、`customResponseHeaders` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `cloud.google.com/v1` 的 `BackendConfig`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；BackendConfig 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）。
- 可选对象字段（`cdn`、`connectionDraining`、`healthCheck`、`securityPolicy`、`logging`、`iap`、`sessionAffinity`、`customRequestHeaders`、`customResponseHeaders`）缺失、`null`、空字符串、仅空白或空对象 `{}` 时省略；非对象类型中断。子结构不输出字段时省略该键。
- `timeoutSec` 与各嵌套 integer 字段接受 int/int64、无小数 float64 或纯整数字符串；缺失、`null`、空字符串或仅空白时省略，显式 `0` 输出；小数、布尔值与集合中断。
- `cdn.enabled` 与 `iap.enabled` 同时为 `true` 时中断；`cdn.cacheMode` 枚举 `CACHE_ALL_STATIC`、`USE_ORIGIN_HEADERS`、`FORCE_CACHE_ALL`；`cachePolicy.queryStringBlacklist` 与 `queryStringWhitelist` 同时设置为非空数组时中断，空数组省略。
- `connectionDraining.drainingTimeoutSec` 为 0～3600 的整数，越界或非法类型中断。`healthCheck.type` 必填（`HTTP`、`HTTP2`、`HTTPS`，忽略大小写归一化）；`healthCheck.timeoutSec` 不得大于生效的 `checkIntervalSec`（缺失时默认 5），违反时中断；`healthCheck.port` 为 1～65535。
- `securityPolicy.name` 必填 string，显式空字符串渲染为 `""`（移除已配置策略），缺失、`null`、仅空白或非字符串中断。`logging.enable` 必填；`logging.sampleRate` 为 0.0～1.0 的原生数值，配置时必须同时设置 `enable: true`，否则中断；显式 `0` 输出。`iap.oauthclientCredentials.secretName` 必填。
- `sessionAffinity.affinityType` 必填（`CLIENT_IP`、`GENERATED_COOKIE`，忽略大小写归一化）。`customRequestHeaders` / `customResponseHeaders` 的 `headers` 为非空字符串数组，逐项去除首尾空白后须匹配 `<header-name>:<header-value>` 且首个 `:` 前后均非空，数组保持输入顺序。
- 在 Service 中通过 `metadata.annotations` 引用：`cloud.google.com/backend-config: '{"default": "<backend-config-name>"}'`；需与 BackendConfig 处于同一命名空间。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata`、`spec` 及嵌套对象字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `gcp.gke.managedCertificate.managedCertificate`

[`ManagedCertificate.yaml`](gcp/ManagedCertificate.yaml) 是 `gcp.gke.managedCertificate.managedCertificate` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ManagedCertificate`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.ManagedCertificate -}}
{{- include "gcp.gke.managedCertificate.managedCertificate" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `domains` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `networking.gke.io/v1` 的 `ManagedCertificate`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；ManagedCertificate 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）。
- `domains` 必填且为非空字符串数组，保持输入顺序；逐项去除首尾空白后每项必须为完整限定域名（FQDN），即由 `.` 连接的合法域名标签且至少包含一个 `.`；缺失、`null`、空字符串、非数组、空数组、含非字符串元素或非法域名时中断。
- 在 Ingress 中通过 `metadata.annotations` 引用：`networking.gke.io/managed-certificates: <managed-certificate-name>`；需与 ManagedCertificate 处于同一命名空间。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `metallb.pools.ipAddressPool`

[`IPAddressPool.yaml`](metallb/IPAddressPool.yaml) 是 `metallb.pools.ipAddressPool` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.IPAddressPool`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.IPAddressPool -}}
{{- include "metallb.pools.ipAddressPool" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `addresses`、`autoAssign`、`avoidBuggyIPs`、`serviceAllocation` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `metallb.io/v1beta1` 的 `IPAddressPool`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；IPAddressPool 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `addresses` 必填且为非空 string 数组，缺失、`null`、空数组或非数组时中断；元素转为字符串，不校验地址段文本格式。
- `autoAssign`、`avoidBuggyIPs` 可选（显式 `false` 也输出）；缺失、`null`、空字符串与仅空白字符串视为未设置并省略，不注入默认值（API 默认分别为 `true`、`false`）。
- `serviceAllocation` 可选且只接受原生对象：缺失、`null`、空字符串、仅空白或空对象 `{}` 时省略，非对象中断。`priority` 为可选 int64 整数（显式 `0` 输出，空字符串与仅空白中断，不设业务范围）；`namespaces` 为可选 string 数组（空数组省略，元素转为字符串）；`namespaceSelectors`、`serviceSelectors` 为可选 LabelSelector 数组，每项只接受对象，`matchLabels` 必填且非空（值必须为字符串），`matchExpressions` 可选，元素 `operator` 为 `In`/`NotIn`/`Exists`/`DoesNotExist`（忽略大小写归一化），`In`/`NotIn` 必须提供非空 `values`，`Exists`/`DoesNotExist` 不得设置 `values`，非法选择器中断。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `metallb.l2.l2Advertisement`

[`L2Advertisement.yaml`](metallb/L2Advertisement.yaml) 是 `metallb.l2.l2Advertisement` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.L2Advertisement`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.L2Advertisement -}}
{{- include "metallb.l2.l2Advertisement" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `ipAddressPools`、`ipAddressPoolSelectors`、`nodeSelectors`、`preferredNodeSelectors`、`interfaces`、`serviceSelectors` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `metallb.io/v1beta1` 的 `L2Advertisement`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；L2Advertisement 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 全部字段可选，`spec` 无有效字段时省略 `spec`。`ipAddressPools` 与 `interfaces` 为 string 数组，缺失、`null` 或空数组时省略，非数组中断，元素转为字符串。
- `ipAddressPoolSelectors`、`nodeSelectors`、`serviceSelectors` 为 LabelSelector 数组，每项只接受对象，`matchLabels` 必填且非空（值必须为字符串），`matchExpressions` 可选，元素 `operator` 为 `In`/`NotIn`/`Exists`/`DoesNotExist`（忽略大小写归一化），`In`/`NotIn` 必须提供非空 `values`，`Exists`/`DoesNotExist` 不得设置 `values`，非法选择器中断。
- `preferredNodeSelectors` 为 PreferredNodeSelector 数组，每项只接受对象：`preference` 必填且为 LabelSelector 对象（`matchLabels` 必填且非空），`weight` 必填且为 1～100 的整数（缺失、越界、小数或非整数类型中断）。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `metallb.bgp.bgpAdvertisement`

[`BGPAdvertisement.yaml`](metallb/BGPAdvertisement.yaml) 是 `metallb.bgp.bgpAdvertisement` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.BGPAdvertisement`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.BGPAdvertisement -}}
{{- include "metallb.bgp.bgpAdvertisement" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `aggregationLength`、`communities`、`ipAddressPools`、`peers` 等同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `metallb.io/v1beta1` 的 `BGPAdvertisement`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；BGPAdvertisement 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 全部字段可选，`spec` 无有效字段时省略 `spec`，不注入默认值。整数字段接受 int/int64、无小数 float64 或纯整数字符串，缺失或 `null` 时省略，空字符串与仅空白中断，显式 `0` 输出：`aggregationLength` 最小 1（API 默认 32）、`aggregationLengthV6` 不设业务范围（API 默认 128）、`localPref` 不设业务范围、`asPathPrepend` 为 1～10；越界或非法类型中断。
- `communities`、`ipAddressPools`、`peers` 为 string 数组，缺失、`null` 或空数组时省略，非数组中断，元素转为字符串；不校验 community 值格式。`ipAddressPoolSelectors`、`nodeSelectors`、`serviceSelectors` 为 LabelSelector 数组，每项只接受对象，`matchLabels` 必填且非空（值必须为字符串），`matchExpressions` 可选，元素 `operator` 为 `In`/`NotIn`/`Exists`/`DoesNotExist`（忽略大小写归一化），`In`/`NotIn` 必须提供非空 `values`，`Exists`/`DoesNotExist` 不得设置 `values`，非法选择器中断。
- `serviceSelectors` 非空时，显式 `aggregationLength` 必须为 `32` 且显式 `aggregationLengthV6` 必须为 `128`；提供其他值或 `serviceSelectors` 非空时设置非默认聚合长度会中断。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `metallb.bgp.bgpPeer`

[`BGPPeer.yaml`](metallb/BGPPeer.yaml) 是 `metallb.bgp.bgpPeer` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.BGPPeer`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.BGPPeer -}}
{{- include "metallb.bgp.bgpPeer" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `myASN`、`peerASN`、`peerAddress` 等同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `metallb.io/v1beta2` 的 `BGPPeer`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；BGPPeer 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `myASN` 必填且为 0～4294967295 的整数，缺失或越界中断。`peerASN`（0～4294967295 的整数）与 `dynamicASN`（`internal` | `external`，忽略大小写归一化）互斥且恰好指定其一，同时指定或均缺失时中断。`localASN` 为 1～4294967295 的整数。整数字段缺失或 `null` 时省略（必填除外），空字符串与仅空白中断，显式 `0` 输出。
- `peerAddress` 与 `interface` 互斥且恰好指定其一，同时指定或均缺失时中断。`sourceAddress`、`routerID`、`password`、`bfdProfile`、`vrf` 为可选 string，空值省略，非空时去除首尾空白输出。`peerPort` 为 1～16384 的整数（API 默认 179，不注入默认值）。
- `holdTime`、`keepaliveTime` 接受 Go duration 字符串（如 `90s`、`1m30s`）或整数秒，经 `base.time` 归一化后输出；缺失或空值省略。`connectTime` 必须为整数秒形式（不接受毫秒与小数）且总时长在 1s～65535s 之间，越界或非整数秒中断。
- `nodeSelectors` 为 LabelSelector 数组，每项只接受对象，`matchLabels` 必填且非空（值必须为字符串），`matchExpressions` 可选，元素 `operator` 为 `In`/`NotIn`/`Exists`/`DoesNotExist`（忽略大小写归一化），`In`/`NotIn` 必须提供非空 `values`，`Exists`/`DoesNotExist` 不得设置 `values`，非法选择器中断。
- `passwordSecret` 可选且只接受原生对象：缺失、`null`、空字符串、仅空白或空对象 `{}` 时省略，非对象中断。`name` 必填并按 RFC1035 标签校验，`namespace` 可选并按 RFC1123 DNS Label 校验；引用的 Secret 类型须为 `kubernetes.io/basic-auth`，key 为 `password`，且与 MetalLB 同命名空间。
- `enableGracefulRestart`、`ebgpMultiHop`、`disableMP`、`dualStackAddressFamily` 可选（显式 `false` 也输出）；缺失、`null`、空字符串与仅空白字符串视为未设置并省略。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `metallb.bgp.bfdProfile`

[`BFDProfile.yaml`](metallb/BFDProfile.yaml) 是 `metallb.bgp.bfdProfile` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.BFDProfile`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.BFDProfile -}}
{{- include "metallb.bgp.bfdProfile" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `receiveInterval`、`echoMode` 等同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `metallb.io/v1beta1` 的 `BFDProfile`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；BFDProfile 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 全部字段可选，`spec` 无有效字段时省略 `spec`，不注入默认值（API 对间隔字段有默认值）。整数字段缺失或 `null` 时省略，空字符串与仅空白中断，显式 `0` 因越界中断：`receiveInterval`、`transmitInterval`、`echoInterval` 为 10～60000（毫秒），`detectMultiplier` 为 2～255，`minimumTtl` 为 1～254；越界或非法类型中断。
- `echoMode`、`passiveMode` 可选（显式 `false` 也输出）；缺失、`null`、空字符串与仅空白字符串视为未设置并省略。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `metallb.bgp.community`

[`Community.yaml`](metallb/Community.yaml) 是 `metallb.bgp.community` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Community`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.Community -}}
{{- include "metallb.bgp.community" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `communities` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `metallb.io/v1beta1` 的 `Community`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；Community 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `communities` 可选且为 CommunityAlias 数组：缺失、`null`、空数组或清洗后为空时省略，非数组或含非对象项时中断。每项 `name` 与 `value` 均可选，空值省略，两项均为空的对象项会被丢弃，其余非空 string 值去除首尾空白输出。
- `spec` 无有效字段时省略 `spec`；不校验 BGP community 值格式。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `cilium.loadBalancerIPPool`

[`CiliumLoadBalancerIPPool.yaml`](cilium/CiliumLoadBalancerIPPool.yaml) 是 `cilium.loadBalancerIPPool` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.CiliumLoadBalancerIPPool`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.CiliumLoadBalancerIPPool -}}
{{- include "cilium.loadBalancerIPPool" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `allowFirstLastIPs`、`blocks`、`disabled`、`serviceSelector` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `cilium.io/v2` 的 `CiliumLoadBalancerIPPool`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；CiliumLoadBalancerIPPool 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 至少提供一个有效 spec 字段，全部省略时中断渲染；不注入 API 默认值。`allowFirstLastIPs` 为枚举 `Yes`/`No`（忽略大小写归一化），`disabled` 为可选 boolean（显式 `false` 也输出，缺失、`null`、空字符串与仅空白字符串省略）。
- `blocks` 为可选 `CiliumLoadBalancerIPPoolIPBlock` 数组，元素可写为对象或字符串简写且可混写，缺失、`null`、空数组与空对象元素省略，非数组或元素非对象/字符串时中断。对象字段 `cidr`、`start`、`stop` 均可选：`cidr` 按 CIDR 校验并归一化前缀（IPv6 不接受 zone），`start`/`stop` 必须为 IPv4/IPv6（允许 IPv6 zone）。字符串简写为 `[cidr] [start] [stop]`，分隔符为空格或逗号，`cidr` 必填；不匹配或 IP/CIDR 非法时中断。
- `serviceSelector` 为可选 LabelSelector；`matchLabels` 必填且非空（值必须为字符串），`matchExpressions` 可选，支持字符串简写或原生对象，`operator` 为 `In`/`NotIn`/`Exists`/`DoesNotExist`（忽略大小写归一化），`In`/`NotIn` 必须提供非空 `values`，`Exists`/`DoesNotExist` 不得设置 `values`，非法选择器中断。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `cilium.l2AnnouncementPolicy`

[`CiliumL2AnnouncementPolicy.yaml`](cilium/CiliumL2AnnouncementPolicy.yaml) 是 `cilium.l2AnnouncementPolicy` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.CiliumL2AnnouncementPolicy`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.CiliumL2AnnouncementPolicy -}}
{{- include "cilium.l2AnnouncementPolicy" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `externalIPs`、`interfaces`、`loadBalancerIPs`、`nodeSelector`、`serviceSelector` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `cilium.io/v2alpha1` 的 `CiliumL2AnnouncementPolicy`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；CiliumL2AnnouncementPolicy 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 全部字段可选，`spec` 无有效字段时省略 `spec`，不注入 API 默认值。`externalIPs` 与 `loadBalancerIPs` 为可选 boolean（显式 `false` 也输出，缺失、`null`、空字符串与仅空白字符串省略）；`interfaces` 为可选 string 数组，缺失、`null` 或空数组省略，非数组或非字符串元素中断，不校验正则内容。
- `nodeSelector`、`serviceSelector` 为可选 LabelSelector；`matchLabels` 必填且非空（值必须为字符串），`matchExpressions` 可选，支持字符串简写或原生对象，`operator` 为 `In`/`NotIn`/`Exists`/`DoesNotExist`（忽略大小写归一化），`In`/`NotIn` 必须提供非空 `values`，`Exists`/`DoesNotExist` 不得设置 `values`，非法选择器中断。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `cilium.bgpClusterConfig`

[`CiliumBGPClusterConfig.yaml`](cilium/CiliumBGPClusterConfig.yaml) 是 `cilium.bgpClusterConfig` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.CiliumBGPClusterConfig`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.CiliumBGPClusterConfig -}}
{{- include "cilium.bgpClusterConfig" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `nodeSelector`、`bgpInstances` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `cilium.io/v2` 的 `CiliumBGPClusterConfig`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；CiliumBGPClusterConfig 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `nodeSelector` 为可选 LabelSelector：`matchLabels` 必填且非空（值必须为字符串），`matchExpressions` 可选，支持字符串简写或原生对象，`operator` 为 `In`/`NotIn`/`Exists`/`DoesNotExist`（忽略大小写归一化），`In`/`NotIn` 必须提供非空 `values`，`Exists`/`DoesNotExist` 不得设置 `values`，非法选择器中断。
- `bgpInstances` 必填且为 1～16 项数组，缺失、`null`、空数组、超过 16 项或元素非对象/字符串时中断；不注入 API 默认值。`bgpInstances` 与 `peers` 数组元素均支持原生对象与字符串简写且可混写。
- 实例对象字段：`name` 必填（1～255 字符）；`localASN` 闭区间 1～4294967295；`localPort` 闭区间 1～65535；`peers` 为可选数组。实例字符串简写为 `<name>[:localPort][#localASN] peers (<peer>, ...)`，`peers` 为固定小写关键字且其后段必填，小括号内至少一个条目，条目之间以空格或逗号分隔（可混用，连续分隔符折叠，`->` 前后允许任意数量空格），数值范围与对象字段相同。
- peer 对象字段：`name` 必填（1～255 字符）；`peerASN` 闭区间 0～4294967295；`peerAddress` 必须为 IPv4/IPv6（允许 IPv6 zone）；`peerConfigRef.name` 必填且非空；`autoDiscovery` 为可选对象。`peerAddress` 与 `autoDiscovery` 严格二选一，同时设置或同时缺失时中断。
- `autoDiscovery` 对象：`mode` 必填（`DefaultGateway` | `Unnumbered`，忽略大小写归一化）；`mode` 为 `DefaultGateway` 时必须且仅可设置 `defaultGateway.addressFamily`（`ipv4` | `ipv6`，忽略大小写归一化）；`mode` 为 `Unnumbered` 时必须且仅可设置 `unnumbered.interface`（1～255 字符）；`defaultGateway` 与 `unnumbered` 严格互斥且恰设置其一。
- peer 字符串简写为 `<name>[@peerConfigRef.name][#peerASN] -> <peerAddress|autoDiscovery 简写>`，`->` 前后允许任意数量空格；`autoDiscovery` 简写为 `<mode>-<suffix>`，`DefaultGateway` 的 suffix 为 `ipv4`/`ipv6`（忽略大小写），`Unnumbered` 的 suffix 为 1～255 字符接口名；缺少 `-` 后缀、suffix 非法或接口名超长时中断。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `cilium.bgpPeerConfig`

[`CiliumBGPPeerConfig.yaml`](cilium/CiliumBGPPeerConfig.yaml) 是 `cilium.bgpPeerConfig` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.CiliumBGPPeerConfig`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.CiliumBGPPeerConfig -}}
{{- include "cilium.bgpPeerConfig" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `authSecretRef`、`ebgpMultihop`、`families`、`gracefulRestart`、`timers`、`transport` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `cilium.io/v2` 的 `CiliumBGPPeerConfig`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；CiliumBGPPeerConfig 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 至少提供一个有效 spec 字段，全部省略时中断渲染；`authSecretRef` 为可选 string；`ebgpMultihop` 闭区间 1～255；不注入 API 默认值，缺失或 `null` 的整数字段省略，空字符串与仅空白字符串中断。
- `families` 为可选对象数组（只接受对象元素），缺失、`null` 或空数组省略；`afi` 必填且为 `ipv4`/`ipv6`/`l2vpn`/`ls`/`opaque`，`safi` 必填且为 `unicast`/`multicast`/`mpls_label`/`encapsulation`/`vpls`/`evpn`/`ls`/`sr_policy`/`mup`/`mpls_vpn`/`mpls_vpn_multicast`/`route_target_constraints`/`flowspec_unicast`/`flowspec_vpn`/`key_value`（均忽略大小写归一化）；`advertisements` 可选 LabelSelector，`matchLabels` 必填且非空（值必须为字符串），`matchExpressions` 可选，支持字符串简写或原生对象，运算符与 `values` 约束同 `cilium.loadBalancerIPPool` 的 `serviceSelector`。
- `gracefulRestart` 为可选对象（缺失、`null` 或空对象省略）：`enabled` 必填 boolean（显式 `false` 也输出）；`restartTimeSeconds` 闭区间 1～4095。
- `timers` 为可选对象（缺失、`null` 或空对象省略）：`connectRetryTimeSeconds` 闭区间 1～2147483647，`holdTimeSeconds` 闭区间 3～65535，`keepAliveTimeSeconds` 闭区间 1～65535；未设置的 `holdTimeSeconds` 与 `keepAliveTimeSeconds` 按 API 默认值 `90`/`30` 参与 `keepAliveTimeSeconds <= holdTimeSeconds` 比较且不注入输出，违反时中断。
- `transport` 为可选对象（无有效字段时省略）：`peerPort` 闭区间 1～65535；`sourceInterface` 可选 string。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `cilium.bgpAdvertisement`

[`CiliumBGPAdvertisement.yaml`](cilium/CiliumBGPAdvertisement.yaml) 是 `cilium.bgpAdvertisement` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.CiliumBGPAdvertisement`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.CiliumBGPAdvertisement -}}
{{- include "cilium.bgpAdvertisement" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `advertisements` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `cilium.io/v2` 的 `CiliumBGPAdvertisement`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；CiliumBGPAdvertisement 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `advertisements` 必填且为非空对象数组，缺失、`null`、空数组或元素非对象时中断；元素 `advertisementType` 必填（`PodCIDR` | `CiliumPodIPPool` | `Service` | `Interface`，忽略大小写归一化）。CEL 互斥：`Service` 必须且仅可设置 `service`，`Interface` 必须且仅可设置 `interface`，`PodCIDR` 不得设置 `selector`；`interface.name` 必填且非空。
- `selector` 为可选 LabelSelector；`matchLabels` 必填且非空（值必须为字符串），`matchExpressions` 可选，支持字符串简写或原生对象，`operator` 为 `In`/`NotIn`/`Exists`/`DoesNotExist`（忽略大小写归一化），`In`/`NotIn` 必须提供非空 `values`，`Exists`/`DoesNotExist` 不得设置 `values`，非法选择器中断。
- `service` 对象（仅 `Service` 类型可用且该类型必填）：`addresses` 必填且至少 1 项（`LoadBalancerIP` | `ClusterIP` | `ExternalIP`，忽略大小写归一化）；`aggregationLengthIPv4` 闭区间 0～31，`aggregationLengthIPv6` 闭区间 0～127。
- `attributes` 为可选对象：`localPreference` 为可选 int64 整数，支持负数与带符号整数字符串；`communities.large` 每项为 `<a>:<b>:<c>`（每段 0～4294967295），`communities.standard` 每项为 `<value>`（0～4294967295）或 `<asn>:<local-admin>`（每段 0～65535），`communities.wellKnown` 为枚举 `internet`、`planned-shut`、`accept-own`、`route-filter-translated-v4`、`route-filter-v4`、`route-filter-translated-v6`、`route-filter-v6`、`llgr-stale`、`no-llgr`、`blackhole`、`no-export`、`no-advertise`、`no-export-subconfed`、`no-peer`（忽略大小写归一化）；数组元素必须为 string，空数组省略，格式非法或越界时中断。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `loxilb.bgpPeerService`

[`BGPPeerService.yaml`](loxilb/BGPPeerService.yaml) 是 `loxilb.bgpPeerService` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.BGPPeerService`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.BGPPeerService -}}
{{- include "loxilb.bgpPeerService" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `ipAddress`、`remoteAs`、`remotePort`、`setMultiHop` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `bgppeer.loxilb.io/v1` 的 `BGPPeerService`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；BGPPeerService 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `ipAddress` 与 `remoteAs` 必填：`ipAddress` 为 string，缺失、`null`、空字符串或仅空白字符串时中断；`remoteAs` 为 integer，接受整数或无符号整数字符串，缺失、非法类型或小数时中断。
- `remotePort` 为可选 integer，缺失、`null` 或空字符串时省略；`setMultiHop` 为可选 boolean（显式 `false` 也输出，缺失、`null`、空字符串与仅空白字符串省略）。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；不输出 `status`。

## `loxilb.bgpPolicyApplyService`

[`BGPPolicyApplyService.yaml`](loxilb/BGPPolicyApplyService.yaml) 是 `loxilb.bgpPolicyApplyService` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.BGPPolicyApplyService`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.BGPPolicyApplyService -}}
{{- include "loxilb.bgpPolicyApplyService" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `ipAddress`、`policyType`、`policies`、`routeAction` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `bgppolicyapply.loxilb.io/v1` 的 `BGPPolicyApplyService`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；BGPPolicyApplyService 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 全部字段可选，`spec` 无有效字段时省略 `spec`。`ipAddress`、`policyType`、`routeAction` 为可选 string，空值省略，非空时去除首尾空白输出；不校验 IP 格式或枚举（示例取值不代表模板约束）。
- `policies` 为可选 string 数组，缺失、`null` 或空数组时省略，非数组或含非 string 元素时中断；元素去除首尾空白后为空则省略该元素。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `loxilb.bgpPolicyDefinedSetsService`

[`BGPPolicyDefinedSetsService.yaml`](loxilb/BGPPolicyDefinedSetsService.yaml) 是 `loxilb.bgpPolicyDefinedSetsService` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.BGPPolicyDefinedSetsService`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.BGPPolicyDefinedSetsService -}}
{{- include "loxilb.bgpPolicyDefinedSetsService" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `name`、`definedType`、`List`、`prefixList` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `bgppolicydefinedsets.loxilb.io/v1` 的 `BGPPolicyDefinedSetsService`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；BGPPolicyDefinedSetsService 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `spec.name` 与 `metadata.name` 都读取同层 `name`；如需两者不同，请用 `fullname` 指定 `metadata.name`。
- `spec` 全部可选：若 `name` 与其他可选字段清洗后均为空，则省略 `spec`；当存在其他有效 spec 字段而 `name` 缺失或为空时中断。`definedType` 为可选 string，非空时输出。
- `List` 为可选 string 数组，字段名首字母大写；`prefixList` 为可选对象数组，元素 `ipPrefix`、`masklengthRange` 均为可选 string；空对象项与空数组省略，非数组或元素类型非法时中断。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `loxilb.bgpPolicyDefinitionService`

[`BGPPolicyDefinitionService.yaml`](loxilb/BGPPolicyDefinitionService.yaml) 是 `loxilb.bgpPolicyDefinitionService` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.BGPPolicyDefinitionService`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.BGPPolicyDefinitionService -}}
{{- include "loxilb.bgpPolicyDefinitionService" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `name`、`statements` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `bgppolicydefinition.loxilb.io/v1` 的 `BGPPolicyDefinitionService`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；BGPPolicyDefinitionService 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `spec.name` 与 `metadata.name` 都读取同层 `name`；如需两者不同，请用 `fullname` 指定 `metadata.name`。
- 全部字段可选，`spec` 无有效字段时省略 `spec`。`statements` 为可选对象数组，元素只接受原生对象，空对象项清洗后省略，非数组或元素非对象时中断。
- Statement 含可选 `name`、`conditions`、`actions`：`conditions` 含 `bgpConditions`（`afiSafiIn`、`asPathLength`、`matchAsPathSet`、`matchCommunitySet`、`matchExtCommunitySet`、`matchLargeCommunitySet`、`nextHopInList`、`rpki`、`routeType`）、`matchNeighborSet`、`matchPrefixSet`；`actions` 含 `routeDisposition` 与 `bgpActions`（`setMed` 为 string，`setNextHop` 为 string，`setLocalPref` 为 integer，`setCommunity`/`setExtCommunity`/`setLargeCommunity` 共用相同结构，`setAsPathPrepend` 含 `as` 与 `repeatN`）。
- 集合匹配字段名区分单复数：`bgpConditions` 下的集合匹配使用复数 `matchSetOptions`，`matchNeighborSet` 与 `matchPrefixSet` 使用单数 `matchSetOption`；使用错误字段名时按未知字段忽略，不会输出。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `loxilb.egress`

[`Egress.yaml`](loxilb/Egress.yaml) 是 `loxilb.egress` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Egress`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.Egress -}}
{{- include "loxilb.egress" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `addresses`、`vip`、`selector` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `egress.loxilb.io/v1` 的 `Egress`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；Egress 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 全部字段可选，`spec` 无有效字段时省略 `spec`。`addresses` 为可选 string 数组，元素逐项校验为 string 并去除首尾空白，空数组或清洗后为空时省略，非数组或非 string 元素中断；不校验 IP 格式。
- `vip` 为可选 string，非空时输出；`selector` 为可选 `object<string,string>`（map），值必须为 string，非对象或值非 string 时中断，空对象省略。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `loxilb.jwtAuthProfile`

[`JWTAuthProfile.yaml`](loxilb/JWTAuthProfile.yaml) 是 `loxilb.jwtAuthProfile` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.JWTAuthProfile`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.JWTAuthProfile -}}
{{- include "loxilb.jwtAuthProfile" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `issuer`、`jwksUrl`、`audiences` 等同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `jwtauthprofile.loxilb.io/v1` 的 `JWTAuthProfile`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；JWTAuthProfile 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。`metadata.name` 最多 63 字符（CRD 校验）。
- `issuer` 必填，string，去除首尾空白后必须以 `http://` 或 `https://` 开头，否则中断；`jwksUrl` 为可选 string，非空时输出。
- `audiences`、`algs` 为可选 string 数组，元素逐项校验为 string 并去除首尾空白，空数组或清洗后为空时省略；`leewaySec`、`refreshSec` 为可选 integer 且最小 0，缺失或 `null` 时省略，负数或小数中断。
- 身份 claim 字段 `tenantClaim`、`defaultTenant`、`userClaim`、`usernameClaim`、`modelsClaim`、`rolesClaim`、`modelRolePrefix` 均为可选 string，非空时输出。
- `modelAuthz` 为可选非空枚举 `claims-required` | `allow-all`（忽略大小写归一化），`priorityClass` 为可选非空枚举 `standard` | `critical` | `sheddable`（忽略大小写归一化）；空字符串、`null` 或空白时省略，非法值中断。
- `forwardIdentity`、`authorizationPassthrough` 为可选 boolean，显式 `false` 也输出；缺失、`null`、空字符串与仅空白字符串省略。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `loxilb.loxiURL`

[`LoxiURL.yaml`](loxilb/LoxiURL.yaml) 是 `loxilb.loxiURL` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.LoxiURL`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.LoxiURL -}}
{{- include "loxilb.loxiURL" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `loxiURL`、`type`、`zone` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `loxiurl.loxilb.io/v1` 的 `LoxiURL`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；LoxiURL 为集群级资源，不输出 `namespace`，输入 `namespace` 被忽略；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `loxiURL` 必填，string，缺失、`null`、空字符串或仅空白字符串时中断；不校验 URL/CIDR 格式。
- `type` 为可选非空枚举 `cidrpool` | `hostcidr`（忽略大小写归一化），空字符串、`null` 或空白时省略，非法值中断；`zone` 为可选 string，非空时输出。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；不输出 `status`。

## `traefik.http.ingressRoute`

[`IngressRoute.yaml`](traefik/IngressRoute.yaml) 是 `traefik.http.ingressRoute` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.IngressRoute`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.IngressRoute -}}
{{- include "traefik.http.ingressRoute" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `entryPoints`、`ingressClassName`、`parentRefs`、`routes`、`tls` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `traefik.io/v1alpha1` 的 `IngressRoute`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；IngressRoute 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `routes` 必填且只接受对象数组，最多 100000 项，非数组或元素非对象中断；元素 `match` 与 `services[].name`、`middlewares[].name`、`parentRefs[].name` 必填，`kind` 枚举 `Rule`（忽略大小写归一化）。`priority` 最大值 `9223372036854775000`，整数、整数字符串与原生 int64 按原值校验并输出，保持 int64 精度。
- `routes[].services[].port` 与 `respondingTimeouts.readTimeout`/`writeTimeout` 接受 integer 或 string（IntOrString）：时长字段字符串形态须匹配 `ns/us/µs/ms/s/m/h` 时长格式，整数形态按整数保留。`respondingTimeouts` 至少设置 `readTimeout` 与 `writeTimeout` 之一，两者均非零时 `readTimeout` 不得大于 `writeTimeout`。
- 枚举字段 `services[].kind`（`Service`/`TraefikService`）、`services[].strategy`（`wrr`/`p2c`/`hrw`/`leasttime`/`RoundRobin`）、`observability.traceVerbosity`（`minimal`/`detailed`）忽略大小写归一化；`sticky.cookie.sameSite` 接受 `none`/`lax`/`strict` 与大小写拼写并统一输出小写；`routes[].syntax` 按普通字符串处理，不校验枚举。
- `healthCheck.headers` 逐项校验值为 string，非 string 中断；`tls.options.name` 与 `tls.store.name` 必填；`tls.domains[]` 复用 Domain 结构；`tls` 使用 `ingressRouteTLS` 形态，不接收 `passthrough`。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `traefik.http.middleware`

[`Middleware.yaml`](traefik/Middleware.yaml) 是 `traefik.http.middleware` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.Middleware`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.Middleware -}}
{{- include "traefik.http.middleware" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 27 个互斥分支同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `traefik.io/v1alpha1` 的 `Middleware`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；Middleware 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `spec` 的 27 个分支互斥且必须恰好设置一个：`addPrefix`、`basicAuth`、`buffering`、`chain`、`circuitBreaker`、`compress`、`contentType`、`digestAuth`、`encodedCharacters`、`errors`、`forwardAuth`、`grpcWeb`、`headers`、`inFlightReq`、`ipAllowList`、`ipWhiteList`、`passTLSClientCert`、`plugin`、`rateLimit`、`redirectRegex`、`redirectScheme`、`replacePath`、`replacePathRegex`、`retry`、`stripPrefix`、`stripPrefixRegex`、`tap`；0 个或多个同时设置中断，每个分支由独立 `traefik.definitions.*` 模板渲染。
- `addPrefix.prefix` 必须以 `/` 开头；`circuitBreaker.responseCode` 闭区间 100-599；`circuitBreaker.checkPeriod`/`recoveryDuration`、`retry.initialInterval`/`timeout`、`tap.request`/`response.timeout`、`rateLimit.redis.dialTimeout`/`readTimeout`/`writeTimeout` 的字符串形态须匹配 `ns/us/µs/ms/s/m/h` 时长格式。
- `compress.minResponseBodyBytes`、`headers.stsSeconds`、`inFlightReq.amount`、`ipStrategy.depth`、`rateLimit.average`/`burst`、`retry.attempts`、`service.weight` 最小值 0；`retry.maxRequestBodyBytes`、`tap.request`/`response.maxRecordBodySize` 最小值 -1。
- `errors.status` 与 `retry.status` 逐元素校验三位状态码格式（可用逗号或短横线分隔）；`errors.statusRewrites` 值必须为 integer；`healthCheck.headers`、`headers.customRequestHeaders`/`customResponseHeaders`/`sslProxyHeaders` 值必须为 string；`plugin` 保留未知字段原样输出。
- `service.kind`/`strategy` 与各类 Services 字段使用与 IngressRoute 相同的枚举归一化、引用必填与 `weight` 范围；`sticky.cookie.sameSite` 输出小写；`chain.middlewares[].name`、`errors.service.name`、`tap.request/response.service.name` 必填。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `traefik.http.serversTransport`

[`ServersTransport.yaml`](traefik/ServersTransport.yaml) 是 `traefik.http.serversTransport` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ServersTransport`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.ServersTransport -}}
{{- include "traefik.http.serversTransport" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `certificatesSecrets`、`cipherSuites`、`curvePreferences`、`disableHTTP2`、`forwardingTimeouts`、`insecureSkipVerify`、`maxIdleConnsPerHost`、`maxVersion`、`minVersion`、`peerCertSANs`、`peerCertURI`、`rootCAs`、`rootCAsSecrets`、`serverName`、`spiffe` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `traefik.io/v1alpha1` 的 `ServersTransport`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；ServersTransport 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 全部字段可选，`spec` 至少需提供一个有效字段，全部省略或清洗后为空时资源模板中断，不注入 API 默认值。
- `forwardingTimeouts` 的 7 个超时字段为 IntOrString：字符串形态须匹配 `ns/us/µs/ms/s/m/h` 时长格式，整数形态按整数保留；`maxIdleConnsPerHost` 最小值 -1。
- `rootCAs` 元素必须为对象，`secret` 与 `configMap` 不可同时设置，两者均省略时元素不输出；`peerCertSANs` 元素复用 SAN 结构；`spiffe` 含 `ids` 与 `trustDomain`。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `traefik.http.traefikService`

[`TraefikService.yaml`](traefik/TraefikService.yaml) 是 `traefik.http.traefikService` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.TraefikService`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.TraefikService -}}
{{- include "traefik.http.traefikService" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 4 个互斥分支同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `traefik.io/v1alpha1` 的 `TraefikService`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；TraefikService 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `spec` 的 4 个分支互斥且必须恰好设置一个：`failover`、`highestRandomWeight`、`mirroring`、`weighted`；0 个或多个同时设置中断，每个分支由独立 `traefik.definitions.*` 模板渲染。
- `failover` 的 `errors`、`fallback`、`service` 必填；`mirroring.name` 与 `mirroring.mirrors[].name` 必填，`mirrors[].percent` 为整数字段（镜像流量比例，语义范围 0-100，模板不做范围校验）；`highestRandomWeight.services[]` 与 `weighted.services[]` 元素 `name` 必填。
- 枚举字段 `kind`（`Service`/`TraefikService`）与 `strategy`（`wrr`/`p2c`/`hrw`/`leasttime`/`RoundRobin`）忽略大小写归一化；`sticky.cookie.sameSite` 输出小写；`weight` 最小值 0。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `traefik.tcp.ingressRouteTCP`

[`IngressRouteTCP.yaml`](traefik/IngressRouteTCP.yaml) 是 `traefik.tcp.ingressRouteTCP` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.IngressRouteTCP`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.IngressRouteTCP -}}
{{- include "traefik.tcp.ingressRouteTCP" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `entryPoints`、`ingressClassName`、`routes`、`tls` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `traefik.io/v1alpha1` 的 `IngressRouteTCP`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；IngressRouteTCP 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `routes` 必填且只接受对象数组；元素 `match` 与 `services[].name`、`services[].port`（IntOrString）、`middlewares[].name` 必填，`syntax` 枚举 `v3`/`v2`（忽略大小写归一化）。`priority` 最大值 `9223372036854775000`，整数字符串与原生 int64 按原值输出，保持 int64 精度。
- `services[].proxyProtocol.version` 闭区间 1-2；`services[].weight` 最小值 0；`tls.options.name` 与 `tls.store.name` 必填；`tls` 使用 `ingressRouteTCPTLS` 形态，额外支持 `passthrough`。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `traefik.tcp.middlewareTCP`

[`MiddlewareTCP.yaml`](traefik/MiddlewareTCP.yaml) 是 `traefik.tcp.middlewareTCP` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.MiddlewareTCP`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.MiddlewareTCP -}}
{{- include "traefik.tcp.middlewareTCP" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 3 个互斥分支同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `traefik.io/v1alpha1` 的 `MiddlewareTCP`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；MiddlewareTCP 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `spec` 的 3 个分支互斥且必须恰好设置一个：`inFlightConn`、`ipAllowList`、`ipWhiteList`；0 个或多个同时设置中断。
- `inFlightConn.amount` 最小值 0；`ipAllowList` 与 `ipWhiteList` 仅含可选 `sourceRange`（string 数组），不校验 IP/CIDR 格式。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `traefik.tcp.serversTransportTCP`

[`ServersTransportTCP.yaml`](traefik/ServersTransportTCP.yaml) 是 `traefik.tcp.serversTransportTCP` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.ServersTransportTCP`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.ServersTransportTCP -}}
{{- include "traefik.tcp.serversTransportTCP" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `dialKeepAlive`、`dialTimeout`、`proxyProtocol`、`terminationDelay`、`tls` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `traefik.io/v1alpha1` 的 `ServersTransportTCP`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；ServersTransportTCP 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 全部字段可选，`spec` 至少需提供一个有效字段，全部省略或清洗后为空时资源模板中断，不注入 API 默认值。
- `dialKeepAlive`、`dialTimeout`、`terminationDelay` 为 IntOrString：字符串形态须匹配 `ns/us/µs/ms/s/m/h` 时长格式，整数形态按整数保留；`proxyProtocol.version` 闭区间 1-2。
- `tls.rootCAs` 元素的 `secret` 与 `configMap` 不可同时设置；`tls` 使用 `serversTransportTCPTLS` 形态，支持 `certificatesSecrets`、`cipherSuites`、`curvePreferences`、`peerCertSANs`、`spiffe` 等字段。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `traefik.tls.tlsOption`

[`TLSOption.yaml`](traefik/TLSOption.yaml) 是 `traefik.tls.tlsOption` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.TLSOption`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.TLSOption -}}
{{- include "traefik.tls.tlsOption" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `alpnProtocols`、`cipherSuites`、`clientAuth`、`curvePreferences`、`disableSessionTickets`、`maxVersion`、`minVersion`、`preferServerCipherSuites`、`sniStrict` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `traefik.io/v1alpha1` 的 `TLSOption`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；TLSOption 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 全部字段可选，`spec` 至少需提供一个有效字段，全部省略或清洗后为空时资源模板中断，不注入 API 默认值。
- `clientAuth.clientAuthType` 枚举 `NoClientCert`、`RequestClientCert`、`RequireAnyClientCert`、`VerifyClientCertIfGiven`、`RequireAndVerifyClientCert`（忽略大小写归一化）；`clientAuth.secretNames` 为 string 数组。
- `minVersion` 与 `maxVersion` 按普通字符串处理，不校验枚举；`alpnProtocols`、`cipherSuites`、`curvePreferences` 为 string 数组。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `traefik.tls.tlsStore`

[`TLSStore.yaml`](traefik/TLSStore.yaml) 是 `traefik.tls.tlsStore` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.TLSStore`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.TLSStore -}}
{{- include "traefik.tls.tlsStore" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `certificates`、`defaultCertificate`、`defaultGeneratedCert` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `traefik.io/v1alpha1` 的 `TLSStore`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；TLSStore 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- 全部字段可选，`spec` 至少需提供一个有效字段，全部省略或清洗后为空时资源模板中断，不注入 API 默认值。
- `certificates[]` 与 `defaultCertificate` 的 `secretName` 必填；`defaultGeneratedCert` 含可选 `resolver` 与 `domain`（`main`、`sans`）。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `traefik.udp.ingressRouteUDP`

[`IngressRouteUDP.yaml`](traefik/IngressRouteUDP.yaml) 是 `traefik.udp.ingressRouteUDP` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.IngressRouteUDP`，通过 `Context` 注入并保留 `.Values`、`.Chart` 和 `.Release`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.IngressRouteUDP -}}
{{- include "traefik.udp.ingressRouteUDP" $ctx -}}
```

### 注意事项

- 顶层形态使用扁平输入：ObjectMeta 字段与 `entryPoints`、`ingressClassName`、`routes` 同层书写，不需要 `metadata` 或 `spec` 外层包装；`spec` 嵌套写法不被读取。模板固定输出 `traefik.io/v1alpha1` 的 `IngressRouteUDP`，忽略输入中的 `status` 与未定义字段。
- 元数据字段遵循 ObjectMeta 规则：`fullname` 优先于 `name`，`metadata.name` 必须可生成非空值；IngressRouteUDP 为命名空间级资源，`metadata` 输出 `namespace`（缺失时默认 `default`）；`annotations` 与 `labels` 为可选字符串键值映射，值必须为字符串。
- `routes` 必填且只接受对象数组；元素只含可选的 `services`（object 数组），`services[].name` 与 `services[].port`（IntOrString）必填，`services[].weight` 最小值 0。
- 输出顶层顺序为 `apiVersion → kind → metadata → spec`；`metadata` 与 `spec` 内字段按 map 键字典序输出；数组保持输入顺序；不输出 `status`。

## `nginx-config.config`

[`ConfigMap.yaml`](nginx-config/ConfigMap.yaml) 包含 `nginx-config.config` 的 values 结构参考，按上述约定只声明类型。

### 调用方式

`nginx-config.config` 接收一个配置上下文（`main`、`events`、`http`、`stream`、`mail`），通常由 `nginx-config.configMap` 在 `files` 中逐项调用；也可单独渲染配置片段：

```gotemplate
{{- include "nginx-config.config" (index .Values.NginxConfig.files "nginx.conf") -}}
```

### 注意事项

- 顶层段按 `main` → `events` → `http` → `stream` → `mail` 输出；仅渲染输入中存在的段，缺失段不输出，不注入 nginx 默认值。
- 字段存在即渲染，不使用 `enabled` 开关；`main`、`events`、`http` 及其 `upstream`、`server`、`location`、`map`，`stream` 及其 `upstream`、`server`，`mail` 及其 `server` 均支持 `custom` 字符串数组，元素原样追加，需自带分号或花括号。
- `http.listen` 项中的 `http2: true` 由 `nginx-config.http.server` 输出 server 级 `http2 on;`；`redirectToHttps: true` 额外生成 301 跳转 `server` 块；`location` 的 `proxyPass` 与 `grpcPass` 互斥。
- `server.headers` 与 `location.headers` 合并后输出，`server.proxyDefaults` 与 `location.proxy` 按字段合并、`proxy.headers` 按同名键合并，避免 nginx 子级整体屏蔽父级指令。
- 只接受原生标量、数组和 map，不提供字符串简写；枚举、范围与格式校验以 nginx 官方文档为准，非法输入中断；未定义字段忽略。

## `nginx-config.configMap`

[`ConfigMap.yaml`](nginx-config/ConfigMap.yaml) 是 `nginx-config.configMap` 的 values 结构参考，按上述约定只声明类型。

### 调用方式

把 ConfigMap 字段放在 `.Values.NginxConfig` 后调用：

```gotemplate
{{- include "nginx-config.configMap" .Values.NginxConfig -}}
```

### 注意事项

- 输出单个 `core/v1` ConfigMap；`name` 必填，`fullname` 优先于 `name`，`namespace` 默认 `default`；`labels`、`annotations` 为字符串键值映射；`immutable` 为可选布尔值，显式 `false` 也输出。
- `files` 必填非空 map；键作为 ConfigMap 数据键（对应挂载的 nginx 文件名，如 `nginx.conf`、`default.conf`），值为传给 `nginx-config.config` 的配置上下文；键需符合 ConfigMap 数据键规则且不含 `/`，`conf.d` 等目录位置由 Volume 挂载决定。
- 每个 `files` 条目渲染后写入 `data`，值为对应上下文生成的完整 nginx 配置文本；模板固定输出 `apiVersion: v1` 与 `kind: ConfigMap`，不输出文档分隔符或 `enabled` 字段。
- `custom` 按所在作用域原样追加；未定义字段忽略，必填缺失或类型/枚举/格式非法时中断渲染。

## `kustomize.kustomization`

[`Kustomization.yaml`](kustomize/Kustomization.yaml) 是 `kustomize.kustomization` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把 Kustomize 字段放在 `.Values.Kustomization` 后调用：

```gotemplate
{{- include "kustomize.kustomization" .Values.Kustomization -}}
```

### 注意事项

- 输出单个 `kustomize.config.k8s.io/v1beta1` `Kustomization`；固定输出 `apiVersion` 与 `kind`，字段全部平铺顶层，无 `spec` 包装；输入中的 `apiVersion`、`kind` 与未定义字段忽略。
- 顶层字段顺序固定为 `metadata → openapi → namePrefix → nameSuffix → namespace → commonLabels → labels → commonAnnotations → patchesStrategicMerge → patchesJson6902 → patches → images → replacements → replicas → vars → sortOptions → resources → components → crds → bases → configMapGenerator → secretGenerator → helmGlobals → helmCharts → generatorOptions → configurations → generators → transformers → validators → buildMetadata`；缺失、空字符串与空集合字段省略。
- `metadata` 仅支持 `name`、`namespace`、`labels`、`annotations`，不要求 `name`；`openapi` 仅在 `path` 与 `version` 中二选一；`vars[].fieldref` 兼容 `fieldPath` 与 `fieldpath`，输出统一为 `fieldPath`。
- 顶层与各 Definitions 子结构中的必填、互斥、枚举、boolean 与整数规则按模板契约执行；`bases`、`commonLabels`、`patchesJson6902`、`patchesStrategicMerge`、`vars` 原样支持且不自动迁移，`imageTags`、`helmChartInflationGenerator` 不支持。
- 只做 values 投影与字段级校验，不校验路径、URL、文件、镜像、正则与 fieldPath 是否存在，不解析 patch、KV、内联 KRM、OpenAPI 或 Helm values 内容，不模拟 `kustomize build` 运行期语义，也不注入 kustomize 默认值。
- `helmCharts` 需要 `kustomize build --enable-helm`；`crds` 按 kustomize 实际要求接收 OpenAPI definition map 路径；`nameTemplate` 在 Helm 4 下与 kustomize 生成的 release 参数存在冲突，模板只透传字段。
