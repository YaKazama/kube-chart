# 快速开始

本页说明如何在父 Chart 中导入 `kube-chart`、构造调用上下文、传递 values 以及处理文件引用。

## 前置条件

- Kubernetes API 版本 `>= v1.36.0`（`Chart.yaml` 的 `kubeVersion` 约束）。
- Helm `>= 4.0.0`。
- 本 Chart 是 `type: library` 的 library Chart，必须作为父 Chart 的 dependency 使用。

## 导入方式

父 Chart 的 `Chart.yaml` 添加依赖：

```yaml
dependencies:
  - name: kube-chart
    version: "v1.36.0"
    repository: "file://../kube-chart"
```

然后在父 Chart 目录执行：

```bash
helm dependency update
```

发布到 Chart 仓库后，将 `repository` 替换为实际仓库地址。

## 调用方式

### 标准资源模板

大多数资源模板读取可写 map 上下文，资源字段位于上下文自身或 `.Context`。最简单的调用方式是直接传入父上下文 `.`：

```gotemplate
{{- include "chart.render" (list "core.configMap" . .Values.ConfigMap) -}}
```

`chart.render` 会把第三个参数写入传入上下文的 `.Context` 键，再调用目标模板。由于它原地修改传入的 map，同一模板文件内连续渲染多个资源时，后续 `include ... .` 会读到上一次残留的 `.Context`；这种情况下用 `omit . "Context"` 构造独立的局部上下文：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- include "chart.render" (list "core.configMap" $ctx .Values.ConfigMap) -}}
```

不使用 `chart.render` 时，等价写法是直接注入 `.Context`：

```gotemplate
{{- $ctx := omit . "Context" -}}
{{- $_ := set $ctx "Context" .Values.ConfigMap -}}
{{- include "core.configMap" $ctx -}}
```

`chart.render` 的行为：

- 入参为 `list [目标模板名称, 上下文, 值]`，值可省略，目标模板名称为非空 string，上下文必须为 map。
- 值存在且非 `nil` 时，原样写入上下文的 `.Context` 键，包括 `false`、`0`、空字符串和空集合等假值；值省略或为 `nil` 时不写入并保留原有 `.Context`。
- 不拷贝上下文，直接修改传入的上下文。

同一个模板文件内需要渲染多个资源时，请为每个资源准备独立的局部上下文；不同模板文件之间的 `.` 不共享。

### 直接接收配置 map 的入口

以下模板直接接收配置上下文，不需要外层 `.Context`：

- `nginx-config.configMap`：传入包含 `name`、`files` 等字段的 ConfigMap 配置 map。
- `nginx-config.config`：传入单个 nginx 配置上下文（`main`、`events`、`http`、`stream`、`mail`）。
- `kustomize.kustomization`：传入 Kustomization 字段 map。

```gotemplate
{{- include "nginx-config.configMap" .Values.NginxConfig -}}
```

```gotemplate
{{- include "kustomize.kustomization" .Values.Kustomization -}}
```

### 资源值形态

本 Chart 的资源输入不使用 Kubernetes 原生清单外层包装：

- 不要求 `apiVersion`、`kind`、`metadata`、`spec` 等包装键；模板固定输出 `apiVersion` 与 `kind`，`metadata` 字段与 `spec` 字段同层书写。
- 输入中的 `status` 与未定义字段不会进入输出。
- 资源类型字段（例如 `apps.deployment` 的 `selector`、`containers`、`replicas`）与元数据字段（`name`、`labels`、`namespace` 等）放在同一层。
- `PodSpec` 相关字段也位于同一层：在 `apps.deployment` 等资源中直接写 `containers`、`restartPolicy`、`volumes` 等字段，而不是嵌套在 `template.spec` 下。模板会据此生成 `spec.template`。
- 各资源的完整字段、类型、枚举与结构参考见 [`examples/README.md`](../examples/README.md) 及对应的 `examples/` 文件。

## 取值与别名

所有字段统一经 `base.get` 取值，数据源优先级为：

1. 上下文自身
2. `.Context`
3. `.Values`
4. `.Values.global`

因此在 `.Values` 或 `.Values.global` 中提级的字段可作为低优先级默认值，直到被更高优先级来源的值覆盖。

同一数据源内按以下顺序取值：

1. 数据源根上的 `_alias` 映射表项。
2. 非空同级 `<叶子>Alias`。
3. 规范键。

`_alias` 是数据源根上的保留键，键为相对该数据源根的规范点分路径，值为候选路径 string 或 string 列表；候选按顺序取首个非空值，只解析一跳，不再套用 `_alias` 或派生 `<叶子>Alias`。

`_alias` 必须与它要别名的字段位于同一个数据源根：例如通过 `.Values.Deployment` 注入 `.Context` 时，`_alias` 要写在 `Deployment` 对象内，而不是 `.Values` 顶层。下面的 `Deployment` 对象声明了两个别名：

```yaml
Deployment:
  _alias:
    name: releaseName
    replicas:
      - desiredReplicas
      - scale.replicas
  releaseName: demo
  desiredReplicas: 2
  scale:
    replicas: 5
```

调用 `apps.deployment` 时字段实际读取结果：

- `name`：`_alias.name` 候选 `releaseName` 命中，取 `demo`。
- `replicas`：`_alias.replicas` 按顺序试 `desiredReplicas`（同根字段）→ 命中 `2`，立即停止，不再读取 `scale.replicas`。
- 若 `desiredReplicas` 缺失或为空，才继续试 `scale.replicas`（相对同一根的点分路径）→ 取 `5`。
- 若 `_alias` 未声明，或该路径的候选全部缺失/为空：先回退同级 `<叶子>Alias`（如 `nameAlias`、`replicasAlias`），再回退规范键（`name`、`replicas`）；当前数据源仍无值时才按数据源优先级继续向下查找。

候选路径以声明 `_alias` 的数据源根为基准，例如 `scale.replicas` 表示该资源对象内的 `scale.replicas`，不是 `.Values.scale.replicas`；候选只解析一跳，不会递归套用另一个别名。别名只作用于声明它的当前数据源或对象 map（嵌套对象如每个容器可声明自己的 `_alias`），不跨数据源、不跨模板调用链透传。读取 `_alias` 自身路径或叶子名本身以 `Alias` 结尾时不派生别名。非法 `_alias`（非 map、表项值非 string/string 列表、空字符串、空列表、非法候选路径）会立即中断渲染。

完整语义见 [核心模板与公共能力](core-templates.md)。

## 公共元数据规则

- 资源名称一般按 `fullname` > `name` 取值，二者均缺失或为空时中断；部分资源有专用名称规则（例如 `rbac.*` 使用 RBAC 名称规则，`apiregistration.apiService` 要求名称包含点号，`networking.ipAddress` 要求 IP 字面量，`core.namespace` 的特殊名称候选见对应样例）。
- `generateName` 只在特定条件下生效；提供 `generateName` 时仍需要满足对应模板的标签或名称要求，详见各资源说明。
- 命名空间级资源在 `namespace` 缺失或为空时输出 `default`；集群级资源不输出 `metadata.namespace`（输入会被忽略）。
- `annotations`、`labels` 必须为字符串键值映射。
- `labels` 的默认行为由 `base.labels` 统一处理：
  - `justNameLabel: true` 时跳过自定义标签与标准标签，使用名称派生的 `name` 标签（名称不符合标签值规则时省略该标签）。
  - 提供非空 `labels` 时使用自定义标签；启用 `helmLabels: true` 时追加 Helm 标准标签。自定义标签优先。
  - 最终标签集合为空时，尝试从资源名称派生 `name` 标签；不满足标签值规则时省略而不中断。
  - 仅启用 `helmLabels: true` 且未提供自定义 `labels` 时，只输出 Helm 标准标签，不派生 `name` 标签。
- 常用元数据键：`name`、`fullname`、`generateName`、`namespace`、`labels`、`annotations`、`helmLabels`、`justNameLabel`。

## 类型与空值约定

- boolean：接受原生 `true` / `false` 或任意大小写字符串 `true` / `false`，归一化为小写布尔值；显式 `false` 也输出；缺失、`null`、空字符串与仅空白字符串视为未设置并省略；其他类型或非法字符串中断。
- 整数：接受 int、int64、无小数 float64（如 YAML 解码产生的整数值）或无符号十进制整数字符串；小数不截断并中断；字段范围由各模板校验。带符号字段（例如 `scheduling.priorityClass.value`）接受带符号整数字符串。
- 枚举：输入大小写不敏感，输出前归一化为官方拼写；非法值中断并报告允许列表。
- 可选字段缺失、`null` 或按契约为空时省略，不注入 Kubernetes 默认值；必填字段缺失或为空时中断。
- 字符串字段会按各模板约定去除首尾空白；空白字符串按未设置处理（整数等显式空值规则以字段契约为准）。
- map/list 字段按结构解析；类型不匹配、子模板返回非法 YAML 或必填结果为空时中断。

## FileRefs

`*FileRefs` 是字段来源扩展：从 Chart 内文件读取数据，并与对应内联字段合并，原生字段优先。

当前实现的 FileRefs 字段：

- `core.configMap`：`dataFileRefs`、`binaryDataFileRefs`
- `core.secret`：`dataFileRefs`、`stringDataFileRefs`
- `definitions.container`（由 Pod 模板调用）：`envFileRefs`、`envFromFileRefs`、`imageFileRefs`、`resourcesFileRefs`
- `core.podSpec`：`resourcesFileRefs`

写法为对象数组或单个对象：

```yaml
dataFileRefs:
  - filePath: files/app.properties
    fieldPaths:
      - app.key
```

规则：

- `filePath` 必填，必须是相对 Chart 根目录的路径，不能为绝对路径，也不能逃逸 Chart 根目录。
- 文件必须存在、非空且内容可解析为 YAML map。
- `fieldPaths` 为点分路径数组；省略时使用文件名去掉最后一个扩展名作为唯一字段路径，文件名不含扩展名时使用完整文件名。
- 每个字段路径必须命中且可恢复；字段值为 `null` 或 `~` 时中断。
- 合并优先级：原生字段优先，`*FileRefs` 补充缺失内容。类型必须一致：map 递归合并（原生键优先），array 原生条目在前并去重，string 原生非空优先；任一层级出现 `null`、对象与非对象冲突或类型不一致时中断。
- 读取 `.Files` 需要上下文保留 `.Files`；使用 `omit . "Context"` 构造局部上下文时该条件自然满足。不要只传入裸 values map 给需要 FileRefs 的资源模板。

## 失败处理

- 必填缺失、类型非法、枚举非法、格式校验失败或子模板 YAML 解析失败都会尽早中断渲染。
- 本 Chart 不捕获错误、不做静默降级；失败消息通常带 `[模板名] 字段路径: 原因` 前缀，委托的 `base.*` 与 `definitions.*` 模板保留自身前缀。
- 输出不包含 `status`、`---` 文档分隔符（`rbac.rbacCluster` 与 `rbac.rbacNsd` 按契约输出固定顺序的多个文档，文档间以 `---` 分隔）。
