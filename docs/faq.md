# 常见问题

## 安装与依赖

### 为什么不直接用 `helm template` 安装本 Chart？

本 Chart 的 `type` 是 `library`，不包含可部署的 Kubernetes 资源模板。它必须作为父 Chart 的 `dependencies` 引入，由父 Chart 的模板通过 `include` 调用命名模板。

### 为什么版本约束要求 Kubernetes `>= v1.36.0` 与 Helm `>= 4.0.0`？

这是本 Chart 支持的最低版本基线，声明在 `Chart.yaml` 的 `kubeVersion`、`annotations.helmVersion` 与 `Chart.yaml` 的版本信息中。低于该版本的环境不在支持范围内。

## 调用与上下文

### 为什么有的模板需要 `.Context`，有的直接接收配置 map？

- Kubernetes 资源模板使用 `base.get` 的统一数据源优先级（上下文自身 > `.Context` > `.Values` > `.Values.global`），所以既可以直接把字段放在根上下文，也可以通过 `.Context` 注入。
- `nginx-config.configMap`、`nginx-config.config`、`kustomize.kustomization` 是面向配置生成的非 Kubernetes 资源模板，直接读取传入的配置 map。

### 为什么渲染 `certificates.clusterTrustBundle`、`certificates.podCertificateRequest` 或 `storagemigration.storageVersionMigration` 时出现 `[base.apiVersion] parameter: capabilities and versions are required`？

按 Kubernetes 版本选择 `apiVersion` 的模板（`certificates.clusterTrustBundle`、`certificates.podCertificateRequest`、`storagemigration.storageVersionMigration`）需要根上下文提供 `.Capabilities`。

使用 `omit . "Context"` 构造局部上下文时 `.Capabilities` 会被保留；如果把裸 values map 直接传给模板（例如 `include "certificates.clusterTrustBundle" (dict "name" ... "Capabilities" ...)`），请显式传入 `Capabilities` 或使用完整父上下文。

### 为什么多个资源使用同一上下文时状态会互相影响？

`chart.render` 不拷贝上下文，会把值写入传入 map 的 `.Context` 键；资源模板会写入 `_kind`、`_rkind` 等内部标识。请在父 Chart 中为每个资源构造独立的局部上下文（例如每次用 `dict` 或 `omit . "Context"` 开始），不要在多个资源间复用同一个 map。

### 为什么 `_kind`、`_rkind`、`_pkind` 会出现在输入上下文里？

这些是模板内部的资源身份控制键，不会进入输出。用户输入中的 `_pkind` 会在部分模板入口被移除或忽略；不要依赖这些键作为业务配置。

## 取值与类型

### 字段放在 `.Values` 和 `.Values.global` 的区别？

两者都是 `base.get` 的低优先级数据源，优先级顺序为：上下文自身 > `.Context` > `.Values` > `.Values.global`。`.Values.global` 优先级最低，常用于跨资源的全局默认值；同名字段会被更高优先级来源覆盖。

### 为什么我在容器里没写 `securityContext`，输出却出现了 Pod 级的值？

容器字段解析同样走 `base.get`，当容器自身没有同名键时会回退到 `.Context`、`.Values`、`.Values.global`，Pod 级同名字段因此会成为容器级默认值。如果不想继承，请在容器内显式提供该字段（或避免在 Pod 级提供同名字段）。

### 为什么显式 `false` 会被输出，而 `null` / 空字符串被省略？

按统一 boolean 规则：原生 boolean 或任意大小写 `true`/`false` 字符串会归一化为小写布尔值，显式 `false` 必须保留输出；`null`、空字符串与仅空白字符串视为未设置并省略。整数、字符串等其他字段对空值的处理以其字段契约为准。

### 为什么 `0` 有时输出有时省略？

不同字段按各自契约决定零值语义：许多可选整数字段显式 `0` 保留输出；`progressDeadlineSeconds`、`revisionHistoryLimit` 等字段的 `0` 被视为不输出；`ordinals` 的 integer 形态 `0` 不输出而 map 形态 `start: 0` 输出。请以对应模板说明和样例为准。

### 为什么 `_alias` 没有生效？

- `_alias` 必须声明在数据源根上（资源对象根、容器对象根等）；只在其声明作用域内生效，不会跨数据源或跨委托边界透传。
- `_alias` 的候选路径是相对声明它的数据源的路径，只解析一跳；候选路径中不套用 `_alias` 或 `<叶子>Alias`。
- 如果字段通过 `alias=false` 读取（例如内部私有控制键），则完全关闭别名。

### 为什么把文件放在 Chart 内但 FileRefs 读取失败？

- 仅支持 `dataFileRefs`、`binaryDataFileRefs`、`envFileRefs`、`envFromFileRefs`、`imageFileRefs`、`resourcesFileRefs`（`core.podSpec` 与 `definitions.container` 各有一份 `resourcesFileRefs`）。
- `filePath` 必须是相对 Chart 根目录的路径，不能以 `/` 开头，也不能通过 `..` 逃逸 Chart 根目录。
- 文件必须存在、非空且可解析为 YAML map；每个 `fieldPaths` 路径必须命中且不能为 `null`。
- 读取依赖 Helm `.Files`，请保留上下文中的 `.Files`。

## 资源特殊行为

### `core.service` 的 `ports` 与 `sessionAffinityConfig` 怎么写？

`core.service` 的 `spec` 委托 `core.serviceSpec` 渲染全部 ServiceSpec 字段，`ports` 支持原生 ServicePort 对象与字符串简写混排：

- 字符串格式为 `<port>[:nodePort][=targetPort][/protocol][@appProtocol][#name]`，例如 `80:30080=8080/tcp@kubernetes.io/h2c#http`；端口限 1–65535 且无前导零，分隔符两侧不允许空白，协议大小写不敏感并归一化为 `TCP`/`UDP`/`SCTP`，`targetPort` 可为端口号或端口名。
- `sessionAffinityConfig` 支持原生 map 或整数/纯数字字符串简写（如 `10800`），标量按 `clientIP.timeoutSeconds` 处理，范围 1–86400；其他标量或数组中断。
- 枚举（如 `type`、`sessionAffinity`、`externalTrafficPolicy`）大小写不敏感并归一化为官方拼写，非法值中断。

### 为什么 `core.serviceAccount` 不能用 `generateName`？

与多数顶层资源不同，`core.serviceAccount` 要求 `metadata` 最终包含 `name`；仅提供 `generateName` 会以 `required field 'name' is missing` 中断。

### 为什么 `apiregistration.apiService` 的名称校验比其他资源严格？

`APIService` 按 `apiservice` 名称模式校验：名称必须至少包含一个点号，支持 `v1.` 或 `<version>.<group>` 形态（如 `v1beta1.metrics.k8s.io`），每段以字母或数字开头结尾，≤ 253 字符。不满足时中断。

### 为什么 `networking.ipAddress` 的名称不能随便写？

`IPAddress` 名称必须是 IPv4 或 IPv6 字面量，按 `ip` 模式校验：去首尾空白转小写后校验，拒绝 `%zone`，无长度上限。IPv6 名称含 `:`，因此默认的 `name` 标签无法派生并被省略，需要标签时请显式提供 `labels` 或 `helmLabels: true`。

### 为什么 `core.namespace` 不能命名为 `default` 或 `kube-*`？

`core.namespace` 将 `namespace`、`fullname`、`name` 作为 Namespace 名称候选，按 RFC1123 DNS Label 校验（≤ 63），并显式拒绝 `default` 与 `kube-` 前缀，与 Kubernetes 保留命名空间规则一致。

### 为什么 `batch.job` / `batch.cronJob` 会自动输出 `restartPolicy: Never`？

Job 与 CronJob 身份的 Pod 模板只允许 `Never` 与 `OnFailure` 两种 `restartPolicy`；`core.podSpec` 根据顶层资源身份（`_rkind` 为 `Job` 或 `CronJob`）收窄允许值，并在未提供或为空时输出默认 `Never`。显式提供合法的 `OnFailure` 时不会被覆盖；提供 `Always` 会中断。

### 为什么 `apps.deployment` 的 `selector` 是必填的？

`Deployment` 的 `selector` 必须与 `template` 标签匹配且不能为空。`apps.deploymentSpec` 通过必填模式读取 `selector`：缺失、`null` 或空对象 `{}` 都会以 `required field is missing or empty` 中断。`selector.matchLabels` 由显式提供的 `matchLabels` 与 `base.labels` 合并补齐（用户标签优先）。

### `nginx-config.configMap` 与 `core.configMap` 有什么区别？

- `core.configMap` 渲染通用 Kubernetes ConfigMap，接受 `data`、`binaryData`、FileRefs 等字段。
- `nginx-config.configMap` 面向 nginx 配置：`files` 的每个键（文件名）与值（配置上下文）经 `nginx-config.config` 渲染为配置文本后写入 `data`，不提供 `data` 直接输入，也不注入 nginx 默认值。

### `kustomize.kustomization` 会执行 kustomize 逻辑吗？

不会。它只把 values 投影为 `Kustomization` YAML 并做字段级校验，不解析路径、patch、KV、内联 KRM、OpenAPI 或 Helm values 内容，不模拟 `kustomize build` 语义，也不注入 kustomize 默认值。

## 失败与调试

### 渲染失败如何定位原因？

失败消息通常包含 `[模板名] 字段路径: 原因`，委托的 `base.*` 与 `definitions.*` 保留各自前缀。例如 `[base.get] 'selector': required field is missing or empty` 表示必填 `selector` 缺失。

### 如何查看某个字段的取值来源？

`base.get` 支持 `debug` 选项（`dict "debug" true`），会输出取值过程，包括 `_alias` 命中项、候选序号与最终命中数据源。可在自定义模板中临时使用。
