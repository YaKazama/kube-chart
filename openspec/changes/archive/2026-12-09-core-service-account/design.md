# 核心能力：ServiceAccount 设计

## 技术目标

- capability：`core.serviceAccount`
- artifact-type：Kubernetes 资源模板（Helm library Chart 命名模板）
- target：`templates/api-resources/Core/_ServiceAccount.tpl` 中 `define "core.serviceAccount"`

## 设计决策

### Decision: 目标文件与命名模板归属

- requirements：`资源标识与字段顺序`
- choice：新增 `templates/api-resources/Core/_ServiceAccount.tpl`，文件内只定义 `core.serviceAccount`；文件名与 Kind 对齐并以 `_` 开头。
- rationale：`ServiceAccount` 属于 Kubernetes 原生 core API，位于 `api-resources/Core`；命名空间与文件名规则见 [`helm-templates.md`](../rules/helm-templates.md)。已核对 `templates/` 内不存在同名 `define`。

### Decision: 资源身份写入与 metadata 上下文

- requirements：`metadata 委托与必填 name`
- choice：进入模板后原地将 `_rkind`、`_kind` 设为 `ServiceAccount`，移除用户数据中的 `_pkind`，再把同一上下文直接交给 `definitions.objectMeta`。
- rationale：`_rkind`/`_kind` 由拥有结构的顶层资源模板写入，`_pkind` 在委托 metadata 前必须移除；`definitions.objectMeta` 以 `coalesce(_pkind, _kind)` 判定资源身份，未移除时用户数据可劫持名称与字段来源。

### Decision: 固定头部与字段顺序

- requirements：`资源标识与字段顺序`
- choice：使用 `nindent 0 ""` 固定输出 `apiVersion: "v1"` 与 `kind: "ServiceAccount"`，随后按 `automountServiceAccountToken`、`imagePullSecrets`、`metadata` 顺序渲染。
- rationale：官方字段表顺序为 `apiVersion`、`automountServiceAccountToken`、`imagePullSecrets`、`kind`、`metadata`、`secrets`；按规格将 `apiVersion`/`kind` 置前后，其余字段保持该相对顺序，`secrets` 不输出。

### Decision: automountServiceAccountToken 归一化与渲染

- requirements：`automountServiceAccountToken 渲染`
- choice：`base.get` 取值后交由 `base.scalar.bool` 归一化；结果非空字符串时以 `base.field` + `base.bool` 输出。
- rationale：结果 `"false"` 是非空字符串，字段条件成立，因此显式 `false` 也会输出；缺失、`null` 与空字符串归一化为空字符串后不输出；类型失败由 `base.bool` 中断并保留其前缀。与 `core.secret` 的 `immutable` 采用同一模式。

### Decision: imagePullSecrets 逐元素归一化与结果回收

- requirements：`imagePullSecrets 归一化与去重`
- choice：`base.get` 取值后用 `fromYamlArray` 恢复，并以 `base.isFromYamlArrayError` 保护；逐元素按类型处理，map 直接传递、string 包装为 `dict "name" <值>`、其他类型以本模板前缀中断；每项委托 `definitions.localObjectReference`，`fromYaml` 回收并用 `base.isFromYamlError` 保护，空结果丢弃，最后 `mustUniq` 去重，非空时以 `base.field` + `base.slice` 输出。
- rationale：`definitions.localObjectReference` 只接受单个引用 map，并明确由调用方负责数组循环、条目合并与去重；`templates/` 内没有可复用的 string/object 引用归一化能力，因此归一化与非法元素失败由本层承担。map 元素只读透传，不修改输入，按状态隔离规则不做 `mustDeepCopy`。

### Decision: metadata 回收与 name 必填

- requirements：`metadata 委托与必填 name`
- choice：`definitions.objectMeta` 输出经 `fromYaml` 恢复并以 `base.isFromYamlError` 保护；恢复后不含 `name` 键时以本模板前缀中断；非空时以 `base.field` + `base.map` 输出。
- rationale：`definitions.objectMeta` 在 `name` 为空且 `generateName` 可用时只输出 `generateName`，不会中断，因此必填 `name` 必须由本层补齐；该检查同时覆盖恢复结果为空 map 的情况，无需重复判断空集合。实际渲染确认：`labels` 非空时由本层产生 `[core.serviceAccount] metadata: required field 'name' is missing`；`labels` 为空时 `definitions.objectMeta` 经 `base.labels` 派生 name 标签并先由 `base.name` 中断，本层校验不执行，故该场景的失败前缀不唯一。

### Decision: 已弃用 secrets 不参与处理

- requirements：`已弃用 secrets 忽略`
- choice：模板不读取 `secrets`，也不把它转发给 `definitions.objectMeta` 以外的任何处理；`definitions.objectMeta` 按自身契约忽略该未知键。
- rationale：字段已弃用且规格要求静默忽略，模板只读取显式声明的顶层键即可满足，不新增校验或迁移分支。

### Decision: 字段顺序工程规则沉淀

- requirements：无对应 Requirement；映射到适用工程规则 [`helm-templates.md`](../rules/helm-templates.md)「取值与渲染」与 [`template-snippets.md`](../references/template-snippets.md)「模板排版与变量命名」。
- choice：在 `openspec/rules/helm-templates.md` 新增一条约束，要求顶层资源模板在 `define` 块内最先渲染固定 `apiVersion`、`kind` 头部，其后逐字段按官方字段表顺序闭环，且源码字段顺序必须与输出顺序一致；在 `openspec/references/template-snippets.md` 的字段闭环条目中补齐同一实现序列。
- rationale：原规则只约束「取值 → 处理 → 渲染」与禁止集中式批量处理，未规定固定头部位置，也未规定源码顺序必须等于输出顺序；本次实现暴露了该缺口，需在规则层固化，避免后续资源模板重复出现先集中处理、后统一渲染的结构。该约束不改变任何用户可观察行为。

### Decision: 失败消息归属

- requirements：`metadata 委托与必填 name`、`imagePullSecrets 归一化与去重`
- choice：本层产生的消息统一为 `[core.serviceAccount] <字段>: <原因>`；`definitions.objectMeta`、`definitions.localObjectReference`、`base.*` 的失败保留其自身前缀。
- rationale：项目失败消息统一格式；不包装或改写被委托模板的中断信息。

## 依赖契约

### Dependency: `definitions.objectMeta`

- availability：`existing`
- source：`templates/api-resources/Definitions/_ObjectMeta.tpl`
- operation：`consume`
- input：可写 map 上下文，含 `name`、可选 `fullname`、`generateName`、`labels`、`annotations`、`namespace`，以及写好的 `_kind` / `_rkind`；不得包含 `_pkind`。
- output：可 `fromYaml` 恢复的字段片段 map，按该能力契约输出 `annotations`、`generateName`、`labels`、`name`、`namespace` 的生效子集；`name`/`fullname` 均缺失时由 `base.name` 中断；`base.*` 失败保留自身前缀。
- ownership：本层只负责身份写入、`_pkind` 移除、YAML 错误保护、`name` 必填校验与 `metadata` 字段嵌入；名称、标签、注解与命名空间的取值、默认值和校验由该能力负责。

### Dependency: `definitions.localObjectReference`

- availability：`existing`
- source：`templates/api-resources/Definitions/_LocalObjectReference.tpl`
- operation：`consume`
- input：单个引用 map，可含 `name` 及其同级 `nameAlias`。
- output：可 `fromYaml` 恢复的字段片段 map，仅含非空 `name`；`name` 缺失、`null` 或空白时输出为空内容；`base.*` 失败保留自身前缀。
- ownership：本层负责数组遍历、string 元素包装、空结果丢弃与去重；名称归一化、RFC 校验与引号输出由该能力负责。

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list <上下文> <点分路径>`，2 项形式。
- output：YAML 字符串；路径缺失时为空字符串。
- ownership：本层负责对返回值执行 YAML 恢复与后续字段语义。

### Dependency: `base.scalar.bool`

- availability：`existing`
- source：`templates/base/_scalar.tpl`
- operation：`consume`
- input：`base.get` 返回的原始字符串。
- output：`true`、`false` 或空字符串；非法值经 `base.bool` 中断并保留其前缀。
- ownership：本层负责取值与是否输出的条件判断。

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list <key> <value> <渲染模板>`。
- output：YAML 键值对；渲染结果为空时不输出。
- ownership：本层负责选择与字段类型匹配的渲染模板（`base.bool`、`base.slice`、`base.map`）。

### Dependency: `base.slice`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：`LocalObjectReference` map 列表。
- output：YAML 序列；非 slice 输入中断。
- ownership：本层保证仅在至少一个有效条目时调用。

### Dependency: `base.map`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：`metadata` map。
- output：YAML 映射；非 map 输入中断。
- ownership：本层保证仅在 `metadata` 非空时调用。

### Dependency: `base.isFromYamlError` / `base.isFromYamlArrayError`

- availability：`existing`
- source：`templates/base/_convert.tpl`
- operation：`consume`
- input：`fromYaml` / `fromYamlArray` 返回值。
- output：`"true"` 或 `"false"`。
- ownership：本层负责命中错误时以自身前缀中断。

## 代码边界

### `templates/api-resources/Core/_ServiceAccount.tpl`

- access：`write`
- operations：`add define "core.serviceAccount"`、`add 紧邻 define 之前的中文整体契约注释`、`add define 内各字段的中文注释`
- writable-scopes：新文件内 `core.serviceAccount` 的整体契约注释与 `define` 块

### `openspec/rules/helm-templates.md`

- access：`write`
- operations：`update 「取值与渲染」节中失败消息条目之后的字段顺序约束条目`
- writable-scopes：`## 取值与渲染` 节内新增的固定头部与源码顺序约束条目

### `openspec/references/template-snippets.md`

- access：`write`
- operations：`update 「模板排版与变量命名」节中的字段闭环条目`
- writable-scopes：该节内字段闭环条目文本

## 验证设计

- 最小有效输入：仅 `name`，确认输出以 `apiVersion`、`kind` 开头，随后为 `metadata`，且不含 `automountServiceAccountToken`、`imagePullSecrets` 与 `secrets`。
- 较完整有效输入：`automountServiceAccountToken: false`、string array 与原生 array 各一组、混合元素、重复引用与空引用、`labels`、`annotations`、`namespace`，确认字段顺序、显式 `false` 输出、归一化一致、去重去空与 metadata 内容。
- 关键失败输入：仅 `generateName`；`imagePullSecrets` 为 map 或标量；元素为数字、布尔或 `null`；`automountServiceAccountToken` 非布尔文本；引用名称非法。分别确认中断；仅 `generateName` 的失败前缀取决于 `labels` 是否为空，其余场景核对消息前缀归属。
- 依赖边界：`definitions.objectMeta`、`definitions.localObjectReference` 与所需 `base.*` 均已实现，验证 Chart 加载真实依赖模板与本次新增模板，不使用 fixture 替代；只证明本模板自身调用与分支行为。
