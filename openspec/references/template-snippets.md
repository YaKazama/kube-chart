# Helm 模板实现参考

本文件提供与当前工程规则和正式基础模板一致的实现模式、排版约定和代码片段；规范约束见 [`../rules/helm-templates.md`](../rules/helm-templates.md)，核心能力契约见 [`core-capabilities.md`](core-capabilities.md)。仅在模板变更涉及相应处理模式时读取。

## API 类型表达

整体契约与字段注释使用官方字段表中的 API 类型；Schema 和 Helm/Go 表达只在各自语境中使用。

| 官方字段表 | 契约或字段注释 | Schema | Helm/Go 运行时 |
|---|---|---|---|
| `object` | `annotations (object, 可选)` | `type: object` | `map`、`map[string]string` |
| `integer` | `replicas (integer, 可选)` | `type: integer` | `int`、`int64`、`float64` |
| `boolean` | `paused (boolean, 可选)` | `type: boolean` | `bool` |
| `string array` | `finalizers (string array, 可选)` | `type: array` + `items.type: string` | `slice`、`[]string` |
| `OwnerReference array` | `ownerReferences (OwnerReference array, 可选)` | `type: array` + `items.$ref` | `slice`、`[]OwnerReference` |

数组类型保留元素类型，不简写为 `array`。

## 命名模板注释

整体契约只写输出范围、类型/异常边界与委托关系，并覆盖功能、输入、返回值和最小示例；不复述取值、解析、校验、中断的逐步流程。直接渲染 Kubernetes API 字段时，行为按 API 字段顺序概述官方类型、渲染条件或委托关系；`define` 内的字段注释只写字段名、官方 API 类型与一句话职责。

反例：在整体契约或字段注释中逐步复述 `base.get`、`fromYaml`、`base.string.normalize`、枚举归一与 `fail` 分支。

```gotemplate
{{- /*
  渲染 Kubernetes ExampleSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - labels (object, 可选): 非空时渲染。
    - selector (LabelSelector, 必填): 委托 definitions.labelSelector。

  边界: 只输出当前层字段；selector 非法时中断；未定义键忽略。

  入参: 上下文 map，包含 labels 与 selector。

  返回值: ExampleSpec 的 YAML 字段片段。

  示例:
    {{- include "example.spec" . }}
*/ -}}
{{- define "example.spec" -}}
  {{- /* labels（object, 可选）: 标签键值。 */ -}}
  ...

  {{- /* selector（LabelSelector, 必填）: 标签选择器。 */ -}}
  ...
{{- end }}
```

## 模板排版与变量命名

- 模板定义使用 `{{- define "x.y" -}}` 与 `{{- end }}`；使用 2 空格缩进，必要时使用 `{{- nindent 0 "" -}}` 显式建立换行，避免空白裁剪导致相邻 YAML 字段粘连；禁止一行定义。
- 代码按功能块以空行分隔；`{{- else if }}` 与 `{{- else }}` 前保留一个空行。
- 具有稳定业务语义、会在当前功能块内持续参与判断、合并或输出的局部变量使用 `$<name>`，例如 `$selector`。
- 临时变量以 `$_` 或 `$__` 开头，例如 `$_raw`、`$__parsed`；适用于 `base.get` 或 `include` 的原始输出、YAML 解析与类型转换中间值、正则捕获、兼容性或错误探测、循环内暂存，以及合并前后的过渡值。
- `$_<name>` 用于当前处理步骤的一次中间结果；同一语义需要第二级中间结果或嵌套作用域存在重名风险时使用 `$__<name>`。临时变量必须限制在最小可用作用域，完成校验或归一化后应赋给具有业务语义的 `$<name>`，不得跨无关功能块复用。
- 不需要读取返回值的 `set`、`unset` 或纯校验调用使用 `$_` 接收；`$_` 仅表示显式丢弃返回值，不得随后读取。
- 顶层资源模板在 `define` 块内先渲染固定 `apiVersion`、`kind` 头部，再按 Kubernetes API 字段表顺序逐字段完成“取值/调用 → 解析 → 错误保护或必要的类型分支 → 归一化 → `base.field` 渲染”闭环后再处理下一字段；源码顺序即输出顺序，仅关联字段可集中处理。

## 固定资源身份

资源模板固定输出 API 版本和类型，不接受调用方覆盖。`nindent 0 ""` 控制顶层空白。

```gotemplate
{{- nindent 0 "" -}}apiVersion: "apps/v1"
{{- nindent 0 "" -}}kind: "Deployment"
```

## 数据合并

object 使用 `mustMergeOverwrite`；参数顺序等价、最终仍由高优先级来源覆盖时也可使用 `mustMerge`（例如按优先级顺序累积的取值函数）。array 按官方 API 文档为该字段标注的 patch merge key，先把两侧 list 以该 key 为索引转为 dict，再用 `mustMergeOverwrite` 合并，最后转回 list；字段没有 patch merge key、元素不是 object 或缺少该 key 时整体覆盖。

合并方向必须让高优先级来源作为覆盖方（`mustMergeOverwrite` 的 src）；存在默认层时默认层先写入，具体配置后写入并覆盖默认值。

`<key>FileRefs` 与原生字段的合并由 `base.fileRefs` 统一处理：array 使用 `concat` 与 `mustUniq`，原生条目在前，不使用 patch merge key；map 在递归校验后用 `mustMergeOverwrite`，原生键优先；string 先拦截 map 与 slice 结构，再由 `base.string.normalize` 解码并按 `coalesce` 取值。

`base.get` 只按来源顺序取值；FileRefs 读取由 `base.fileRefs.read` 承担，与原生字段的合并由 `base.fileRefs` 统一处理。

## 正则实现

- 模板使用 `include "base.env" "" | fromYaml` 恢复常量 Map，并直接读取当前 design 已锁定的目标键；`base.env` 负责集中常量的结构与类型有效性，业务模板不得重复添加空输出、YAML、Map 或常量键保护。
- 运行时表达式以 `base.env` 输出经 `fromYaml` 恢复后实际传给正则函数的 string 为准，并与 `_env.tpl` 源码中的 YAML 双引号和反斜杠转义层明确区分。
- 捕获提取前必须先用 `mustRegexMatch` 确认匹配，再按用途选择 `mustRegexFind`、`mustRegexFindAll` 或 `mustRegexReplaceAll`；纯替换或拆分按规格使用 `mustRegexReplaceAll`、`mustRegexReplaceAllLiteral` 或 `mustRegexSplit`，并显式处理无匹配结果。
- 独立替换使用 `$n`，仅在需要与相邻文本消歧时使用 `${n}`。每次 `mustRegexReplaceAll` 提取后必须 `trim`。
- `base.get` 返回的 YAML string 参与多类型分支时，先完成 `fromYaml` 错误与真实类型检查；进入 string 分支后，使用 `base.string.normalize` 按 YAML 标量语义解码并 `trim`，再执行目标正则。map 与 string 的归一化必须互斥，其他类型或不匹配输入按规格立即失败或忽略，不得静默回退到另一类型。
- 示例见下方「多类型字段规整」。

## 取值与渲染实现

- 父级通过 `include` 调用子模板获取数据时，得到的永远是 map 类型字符串，并可直接交给 `fromYaml` 使用。
- `fromYamlArray` 对空输入返回空 list；array 目标类型直接解析 `base.get` 输出，不得先用 `if` 判断原始字符串，也不得在成功后重复 `kindIs "slice"`。
- 要求非空的集合不得在解析前重复检查原始空输出或 `null`；只有契约允许真实空集合、且 Helm 恢复行为会使非法原始值与空集合无法区分时，才检查原始字符串。
- 优先使用适配版本中真实存在的 Helm/Sprig `must*` 变体，包括 `mustToJson`、`mustToPrettyJson`、`mustToRawJson`、`mustToToml`、`mustRegexMatch`、`mustRegexFindAll`、`mustRegexFind`、`mustRegexReplaceAll`、`mustRegexReplaceAllLiteral`、`mustRegexSplit`、`mustDateModify`、`mustToDate`、`mustMerge`、`mustMergeOverwrite`、`mustDeepCopy`、`mustFirst`、`mustRest`、`mustLast`、`mustInitial`、`mustAppend`、`mustPrepend`、`mustReverse`、`mustUniq`、`mustWithout`、`mustHas`、`mustCompact`、`mustSlice`。

## 核心能力调用模式

### 必填 Map 委托

必填且要求非空的 map 须在 `fromYaml` 后依次检查错误 map、实际类型和恢复后的空值，再以 `base.field` 嵌入父字段。Helm 4.2.2 会把空输出和 `null` 恢复为空 map，不得在解析前重复检查原始字符串。

```gotemplate
{{- $metadata := include "definitions.objectMeta" . | fromYaml }}
{{- if eq (include "base.isFromYamlError" $metadata) "true" }}
  {{- fail "[apps.deployment] metadata: invalid YAML output from definitions.objectMeta" }}
{{- end }}
{{- if not (kindIs "map" $metadata) }}
  {{- fail "[apps.deployment] metadata: must be map type" }}
{{- end }}
{{- if not $metadata }}
  {{- fail "[apps.deployment] metadata: required field is missing or empty" }}
{{- end }}
{{- include "base.field" (list "metadata" $metadata "base.map") }}
```

### `base.get` 取值

`base.get` 返回 YAML 字符串。map/list 恢复后执行错误与类型检查。

```gotemplate
{{- $labels := include "base.get" (list . "labels" (dict "mergeMode" "right")) | fromYaml }}
{{- if eq (include "base.isFromYamlError" $labels) "true" }}
  {{- fail "[example.template] labels: must be map type" }}
{{- end }}
{{- if not (kindIs "map" $labels) }}
  {{- fail "[example.template] labels: must be map type" }}
{{- end }}
{{- if $labels }}
  {{- include "base.field" (list "labels" $labels "base.map") }}
{{- end }}
```

### boolean 字段

boolean 字段遵循「缺失、为空时不渲染、显式 true/false 渲染」。先经 `base.scalar.bool` 归一化，只在结果非空时交给 `base.field`；不得用原始值、`if (get ...)` 或 `eq ... "true"` 作为输出守卫。互斥、冲突与启用判断才比较 `"true"`。

```gotemplate
{{- $readOnly := include "base.scalar.bool" (include "base.get" (list . "readOnly") | trim) }}
{{- if $readOnly }}
  {{- include "base.field" (list "readOnly" $readOnly "base.bool") }}
{{- end }}
```

### `fromYamlArray` 数组恢复

`base.get` 返回 YAML 字符串；array 目标类型直接交给 `fromYamlArray`，空输入会得到空 list。不要先用 `if` 判断原始字符串，也不要在解析成功后重复 `kindIs "slice"`；只用 `base.isFromYamlArrayError` 排除解析错误。

只需要直接渲染 array 时：

```gotemplate
{{- $_itemsParsed := include "base.get" (list . "items") | fromYamlArray }}
{{- if eq (include "base.isFromYamlArrayError" $_itemsParsed) "true" }}
  {{- fail "[example.template] items: must be array type" }}
{{- end }}
{{- include "base.field" (list "items" $_itemsParsed "base.slice") }}
```

需要逐元素处理时，在同一次恢复后遍历，元素类型检查只针对未经 YAML 恢复的原始元素：

```gotemplate
{{- $items := list }}
{{- $_itemsParsed := include "base.get" (list . "items") | fromYamlArray }}
{{- if eq (include "base.isFromYamlArrayError" $_itemsParsed) "true" }}
  {{- fail "[example.template] items: must be array type" }}
{{- end }}
{{- range $_item := $_itemsParsed }}
  {{- if not (kindIs "map" $_item) }}
    {{- fail "[example.template] items: each item must be object type" }}
  {{- end }}
  {{- $_rendered := include "example.item" $_item | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
    {{- fail "[example.template] items: invalid YAML output from example.item" }}
  {{- end }}
  {{- if $_rendered }}
    {{- $items = mustAppend $items $_rendered }}
  {{- end }}
{{- end }}
{{- $items = $items | mustCompact | mustUniq }}
{{- if $items }}
  {{- include "base.field" (list "items" $items "base.slice") }}
{{- end }}
```

逐元素处理后的字段是否在空集合时省略，由字段生效条件决定；上例按可选字段省略。`fromYamlArray ""` 返回空 list；直接渲染会得到 `items:` 后换行缩进的 `[]`；只有规格明确要求单行 `[]` 时才增加额外分支。

### 多类型字段规整

字段允许 map 与字符串简写时，按“有效 map / 其余输入统一按 string 简写全量匹配 / 不匹配即失败”分支。字符串先用 `base.string.normalize` 按 YAML 标量语义解码，再用单条正则一次性捕获全部位置槽，每个捕获值用 `trimAll "\"'"` 折叠简写引号占位后使用。

```gotemplate
{{- $_parsed := $_raw | fromYaml }}
{{- $_isErr := eq (include "base.isFromYamlError" $_parsed) "true" }}
{{- $_const := include "base.env" "" | fromYaml }}
{{- $value := dict }}

{{- if and (not $_isErr) (kindIs "map" $_parsed) }}
  {{- $value = $_parsed }}

{{- else }}
  {{- $_unquoted := include "base.string.normalize" ($_raw | trim) | trim }}
  {{- if not (mustRegexMatch $_const.APPS.DEPLOYMENT.STRATEGY $_unquoted) }}
    {{- fail "[example.template] value: string does not match the supported format" }}
  {{- end }}
  {{- $_type := trimAll "\"'" (mustRegexReplaceAll $_const.APPS.DEPLOYMENT.STRATEGY $_unquoted "$1") }}
  {{- $_maxSurge := trimAll "\"'" (mustRegexReplaceAll $_const.APPS.DEPLOYMENT.STRATEGY $_unquoted "$2") }}
  {{- $_maxUnavailable := trimAll "\"'" (mustRegexReplaceAll $_const.APPS.DEPLOYMENT.STRATEGY $_unquoted "$3") }}

  {{- if or $_type $_maxSurge $_maxUnavailable }}
    {{- $_ := set $value "type" (ternary "Recreate" "RollingUpdate" (eq "recreate" (lower $_type))) }}
    {{- if $_maxSurge }}
      {{- $_ := set $value "maxSurge" $_maxSurge }}
    {{- end }}
    {{- if $_maxUnavailable }}
      {{- $_ := set $value "maxUnavailable" $_maxUnavailable }}
    {{- end }}
  {{- end }}
{{- end }}
```

示例使用当前正式常量 `APPS.DEPLOYMENT.STRATEGY` 展示精确键读取：该常量为单次全量匹配，捕获组 1/2/3 依次对应 `type`、`maxSurge`、`maxUnavailable`。示例只表达槽位捕获与逐槽去引号的通用形态，具体字段生效条件、默认值与互斥关系由各自规格约束。实际模板只能使用当前 design 锁定的键路径；常量归属、行为规格、设计边界、匹配捕获与验证统一遵循 [`Helm 模板规则`](../rules/helm-templates.md#正则契约)。

不得省略 `fromYaml`/`fromYamlArray` 的错误与真实类型检查，也不得修改未经 `mustDeepCopy` 隔离的 `.Values` 或共享输入。
