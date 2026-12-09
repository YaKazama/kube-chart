# 迁移 endpointPort 到 old 结构层设计

## 技术目标

- capability：`old.endpointPort`
- artifact-type：Helm library Chart 命名模板与工程规则
- target：`templates/api-resources/Old/_EndpointPort.tpl`

## 设计决策

### Decision: endpointPort 归入 Old 目录

- requirements：`EndpointPort 结构渲染能力`
- choice：把 `_EndpointPort.tpl` 整体迁移到 `templates/api-resources/Old/`，`define` 名称由 `definitions.endpointPort` 改为 `old.endpointPort`，契约注释、示例、字段注释与 3 处自身失败前缀同步替换；模板体逻辑逐行保留。
- rationale：本地 K8s v1.36 API 镜像中 `EndpointPort` 在 `core/v1` 与 `discovery.k8s.io/v1` 两个 API 组均有同名定义，属于 draft 已确认的「多 API 组同名结构 → 旧版/legacy 形态归 `Old/`」判据；`templates/api-resources/Old/_ServiceReference.tpl` 已确立 `Old/` + `old.<能力>` 先例；`EndpointSubset`、`EndpointAddress` 仅属 `core/v1`，保持 `definitions.*`，与 draft 的迁移范围一致。仓库内旧名称只出现在 `_EndpointPort.tpl` 与 `_EndpointSubset.tpl`，`docs/`、`examples/` 和 `README.md` 无引用，因此清理范围不产生用户文档写入。

### Decision: 调用方改指 old.endpointPort

- requirements：`EndpointPort 结构渲染能力` / `EndpointSubset 端口委托` Scenario
- choice：`definitions.endpointSubset` 只把 `definitions.endpointSubset.array` 的 `"define"` 参数值改为 `old.endpointPort`，并同步该文件 3 处注释中的端口校验归属引用；归一化、去空、去重和渲染顺序不变。
- rationale：`_EndpointSubset.tpl` 是 `definitions.endpointPort` 的唯一调用方；`definitions.endpointSubset.array` 已把 `define` 作为委托目标参数，改名不引入新分支或新类型判断。

### Decision: Old 目录规则化

- requirements：`helm-templates.md` 分层与依赖、目录与模板命名规则
- choice：在 `openspec/rules/helm-templates.md` 中把 `api-resources/Old` 登记为 Kubernetes 共享结构目录，与 `api-resources/Definitions` 平级；依赖域表格的 Kubernetes 行共享结构层列加入 `api-resources/Old`；「分层与依赖」改为 `base`、`api-resources`、`cloud`、`extensions` 平级、目录内与目录间均可相互调用、`base` 只被调用且不调用其他目录的模型，并删除原有的同域限定与跨目录禁止表述；命名空间增加 `old.<能力>`；目录规则登记 `Old` 的目录名与成员判据。
- rationale：现行规则把 `base` 与各域描述成单向分层依赖，且只承认 `api-resources/Definitions` 一个 Kubernetes 共享结构目录，命名空间列表不含 `old`；实际模板目录为平级互调、仅 `base` 单向被调用，因此需整体改写「分层与依赖」以消除声明与实现的冲突，draft 已确认本次更新规则。

## 依赖契约

### Dependency: `old.endpointPort`

- availability：existing
- source：`templates/api-resources/Old/_EndpointPort.tpl`
- operation：rename
- input：map 上下文，可含 `appProtocol`、`name`、`port`（必填）、`protocol`，支持同级别名
- output：EndpointPort YAML 字段片段字符串；可选字段全空时为空字符串；本模板自身校验失败时中断，前缀 `[old.endpointPort]`
- ownership：本模板负责字段取值、`port` 必填校验、`name`/`protocol`/`appProtocol` 归一化与字段输出；`base.*` 委托模板负责其自身类型门禁与失败消息前缀；由 `definitions.endpointPort` 迁移而来，旧路径与旧定义名不再保留

### Dependency: `definitions.endpointSubset`

- availability：existing
- source：`templates/api-resources/Definitions/_EndpointSubset.tpl`
- operation：update
- input：map 上下文，可含 `addresses`、`notReadyAddresses`、`ports`；`ports` 元素可为 map 或端口字符串简写
- output：EndpointsSubset YAML 字段片段字符串；无有效内容时为空字符串
- ownership：本模板负责字段取值、数组恢复、元素类型分派与去空；`ports` 的字段渲染由 `old.endpointPort` 收口

### Dependency: `definitions.endpointAddress`

- availability：existing
- source：`templates/api-resources/Definitions/_EndpointAddress.tpl`
- operation：consume
- input：map 上下文，含 `ip`（必填）、`hostname`、`nodeName`、`targetRef`
- output：EndpointAddress YAML 字段片段字符串；`ip` 缺失或非法时中断
- ownership：地址校验与 `targetRef` 渲染由该模板负责；`definitions.endpointSubset` 只做委托

### Dependency: `base.env`

- availability：existing
- source：`templates/base/_env.tpl`
- operation：consume
- input：空字符串
- output：YAML map，含 `K8S.APP_PROTOCOL` 等常量
- ownership：只提供常量；不参与字段判定

### Dependency: `base.get`

- availability：existing
- source：`templates/base/_get.tpl`
- operation：consume
- input：`list <上下文> <点分路径> [(dict "required" true)]`
- output：YAML 字符串；缺失返回空；必填缺失时中断
- ownership：数据源优先级、别名与必填语义由该模板负责

### Dependency: `base.string.normalize`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：原始标量
- output：string；非法结构中断
- ownership：解码与类型校验由该模板负责

### Dependency: `base.string.enum`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`list <值> <允许值列表>`
- output：归一化为官方拼写的 string；不在枚举内时中断
- ownership：大小写不敏感归一化由该模板负责

### Dependency: `base.scalar`

- availability：existing
- source：`templates/base/_scalar.tpl`
- operation：consume
- input：`base.get` 原始文本或等价 YAML 标量文本
- output：含 `kind`、`value` 的 YAML map；map、list 与非法标量中断
- ownership：一次性 YAML 标量解码由该模板负责

### Dependency: `base.port`

- availability：existing
- source：`templates/base/_validate.tpl`
- operation：consume
- input：数值或整数字符串
- output：1 至 65535 的整数；越界或非法类型中断
- ownership：端口范围与类型门禁由该模板负责

### Dependency: `base.rfc`

- availability：existing
- source：`templates/base/_k8s.tpl`
- operation：consume
- input：`list <值> "1123"`
- output：校验通过的字符串；不符合 RFC1123 时中断
- ownership：名称格式与长度校验由该模板负责，失败消息保留其自身前缀

### Dependency: `base.field`

- availability：existing
- source：`templates/base/_field.tpl`
- operation：consume
- input：`list <key> <value> [渲染模板] [允许值列表]`
- output：YAML 字段片段；value 为空时不输出
- ownership：已生效字段的渲染与枚举复校由该模板负责，不推断字段可选性

### Dependency: `base.slice`

- availability：existing
- source：`templates/base/_types.tpl`
- operation：consume
- input：list
- output：YAML 数组输出；类型不符时中断
- ownership：最终类型门禁与序列化由该模板负责

### Dependency: `base.isFromYamlError` / `base.isFromYamlArrayError`

- availability：existing
- source：`templates/base/_convert.tpl`
- operation：consume
- input：`fromYaml` / `fromYamlArray` 结果
- output：`true` / 空
- ownership：解析错误判定由该模板负责

### Dependency: `helm-templates.md` 分层与命名规则

- availability：existing
- source：`openspec/rules/helm-templates.md`
- operation：update
- input：现行「分层与依赖」「目录、文件与模板命名」条目
- output：一级目录平级互调、`base` 仅单向被调用、`api-resources/Old` 共享结构目录与 `old.<能力>` 命名空间的规则文本
- ownership：本 change 只补齐 `Old` 目录与平级目录依赖模型，不改动其他命名、排版与验证规则

## 代码边界

### `templates/api-resources/Definitions/_EndpointPort.tpl`

- access：write
- operations：remove
- writable-scopes：整个文件

### `templates/api-resources/Old/_EndpointPort.tpl`

- access：write
- operations：add
- writable-scopes：整个文件，含 `define "old.endpointPort"`、契约注释、示例、字段注释与 `[old.endpointPort]` 失败前缀

### `templates/api-resources/Definitions/_EndpointSubset.tpl`

- access：write
- operations：update
- writable-scopes：`definitions.endpointSubset` 契约注释的 `ports` 条目、`define "definitions.endpointSubset"` 内 `ports` 处理注释、`ports` 的 `definitions.endpointSubset.array` 调用中 `"define"` 参数值、`definitions.endpointSubset.normalize` 契约注释的端口校验归属句

### `openspec/rules/helm-templates.md`

- access：write
- operations：update
- writable-scopes：「分层与依赖」整节，含引导语、目录示意、依赖域表格与各依赖条目；「目录、文件与模板命名」的一级分类目录条目与命名空间条目

## 验证设计

- 最小有效：`/tmp/sd-kube-chart/` 最小 application Chart 的 fixture 调用 `old.endpointPort`，仅传 `port`；预期只输出 `port`。
- 较完整有效：fixture 传入全部字段且 `protocol: tcp`；预期顺序为 `appProtocol`、`name`、`port`、`protocol`，且协议输出 `TCP`。另以 `definitions.endpointSubset` 的 `ports` 混合字符串简写与 map；预期输出与迁移前一致。
- 关键失败：分别缺少 `port`、`port` 为空白字符串、`port` 越界、`protocol` 非法、`name` 非法、`appProtocol` 非法；预期渲染中断，前缀依次为 `[base.get]`、`[old.endpointPort]`、`[base.port]`、`[base.string.enum]`、`[base.rfc]`、`[old.endpointPort]`。
- 旧名称：fixture 以 `definitions.endpointPort` 调用；预期渲染中断（命名模板未定义）。
- 依赖边界：全部场景使用真实 `base.*`、`definitions.*` 与 `old.endpointPort` 模板；无 unavailable 依赖，不使用占位 `define`。
