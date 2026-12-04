# 稳定样例

本目录保存已实现、已验证的稳定样例与结构参考。

## 公共说明

- 取值顺序由 `base.get` 统一维护：上下文自身 > `.Context` > `.Values` > `.Values.global`；同一数据源内，非空 `<key>Alias` 先于 `<key>`，空别名回退规范键，别名不跨数据源。因此任意字段都可放在 `.Values` 或 `.Values.global`，只是优先级更低。
- 结构参考文件只声明每个键的可用类型（如 `<string>`、`<integer>`、`"<string | object>"`），不写具体取值，因此不能直接作为 values 渲染；渲染验证使用等价的具体取值。
- 注释按统一约定描述：值位置写类型；抽象字符串或数组用 `<占位> [可选占位]`，并写明分隔符、枚举与示例；校验只写结论（如 RFC1035、≤ 63），不写正则。

## `apps.deployment`

[`Deployment.yaml`](Deployment.yaml) 是 `apps.deployment` 的 values 数据结构参考，按上述约定只声明类型。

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

[`DaemonSet.yaml`](DaemonSet.yaml) 是 `apps.daemonSet` 的 values 数据结构参考，按上述约定只声明类型。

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

[`ReplicaSet.yaml`](ReplicaSet.yaml) 是 `apps.replicaSet` 的 values 数据结构参考，按上述约定只声明类型。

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

[`StatefulSet.yaml`](StatefulSet.yaml) 是 `apps.statefulSet` 的 values 数据结构参考，按上述约定只声明类型。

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

[`APIService.yaml`](APIService.yaml) 是 `apiregistration.apiService` 的 values 数据结构参考，按上述约定只声明类型。

### 调用方式

把本资源字段放在 `.Values.APIService`，通过 `Context` 注入：

```gotemplate
{{- $_ := set . "Context" .Values.APIService -}}
{{- include "apiregistration.apiService" . -}}
```

### 注意事项

- 不包含原生 Kubernetes APIService map，不需要 `apiVersion`、`kind`、`metadata`、`spec` 外层包装。
- `spec` 必填，`group`、`groupPriorityMinimum`、`version`、`versionPriority` 为必填字段；`caBundle`、`insecureSkipTLSVerify`、`service` 缺失或为空时不输出。
- `name` 支持点分小写名称；名称含 `.` 时必须显式提供 `labels`，否则默认 name 标签不符合 RFC1035。
- `service` 支持原生对象与字符串简写 `<name> [namespace] [port]`，两种写法等价且二选一，不能混用；`namespace` 归一化为小写，缺失时不回退为 `default`。
- `metadata.namespace` 缺失或为空时按 `default` 输出；APIService 通常为集群级资源，一般省略该字段。
