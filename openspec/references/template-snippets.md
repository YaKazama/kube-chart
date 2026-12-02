# Helm 模板实现参考

本文件提供与当前工程规则和正式基础模板一致的实现模式、排版约定和代码片段，不创建用户需求或独立工程规则；规范约束见 [`../rules/helm-templates.md`](../rules/helm-templates.md)，核心能力契约见 [`core-capabilities.md`](core-capabilities.md)。仅在模板变更涉及相应处理模式时读取。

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

整体契约依次说明功能、行为、边界、入参、返回值和最小示例。直接渲染 Kubernetes API 字段时，行为按 API 字段顺序概述官方类型、渲染条件或委托关系；`define` 内的字段注释说明字段名称、官方类型和当前层功能，不重复处理闭环的内部细节。

```gotemplate
{{- /*
  渲染 Kubernetes ExampleSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - labels (object, 可选): 非空时渲染，值必须为 string 类型。
    - selector (LabelSelector, 必填): 委托 definitions.labelSelector 渲染。

  边界: 只输出当前层字段，不包含 spec 父键；selector 的结构校验由下层模板收口。

  入参: 上下文 map，可包含以下字段:
    - labels   (object, 可选)        标签键值
    - selector (LabelSelector, 必填) 标签选择器

  返回值: 可嵌入 spec 下的 ExampleSpec YAML 字段片段。

  示例:
    {{- include "example.spec" . }}
*/ -}}
{{- define "example.spec" -}}
  {{- /* labels（object）: 非空时渲染并校验值为 string 类型。 */ -}}
  ...

  {{- /* selector（LabelSelector）: 委托 definitions.labelSelector 渲染。 */ -}}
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
- 字段按 Kubernetes API 顺序完成“取值/调用 → 解析 → 错误保护或必要的类型分支 → 归一化 → `base.field` 渲染”闭环后再处理下一字段；仅关联字段可集中处理。
- 库 Chart 命名模板首尾不得输出 `---`，不得通过 `range` 自行拼接多个独立资源。

## 固定资源身份

资源模板固定输出 API 版本和类型，不接受调用方覆盖。`nindent 0 ""` 控制顶层空白。

```gotemplate
{{- nindent 0 "" -}}apiVersion: "apps/v1"
{{- nindent 0 "" -}}kind: "Deployment"
```

## 数据合并

多个来源提供同一目标时统一采用新值覆盖旧值。object 使用 `mustMergeOverwrite`；也可以在参数顺序等价、最终仍由高优先级来源覆盖的前提下使用 `mustMerge`（例如按优先级顺序累积的取值函数）。array 按 Kubernetes 官方 API 文档为该字段标注的 patch merge key 处理：先把两侧 list 以该 key 为索引转为 dict，再用 `mustMergeOverwrite` 合并，最后转回 list；字段没有 patch merge key、元素不是 object 或缺少该 key 时整体覆盖。string 及其他基本类型由新值直接覆盖旧值。

合并方向必须让优先级更高的来源作为覆盖方（`mustMergeOverwrite` 的 src）；存在默认层时默认层先写入，具体配置后写入并覆盖默认值。合并前按「状态隔离」对不允许修改的来源执行 `mustDeepCopy`。

数据合并发生在字段渲染之前：`base.get`、`base.fileRefs` 只按来源顺序取值与累积，不承担字段级 array patch merge；array 的 patch merge key 由消费该字段的模板在调用 `base.field` 之前完成。

## 正则实现

- 模板使用 `include "base.env" "" | fromYaml` 恢复常量 Map，并直接读取当前 design 已锁定的目标键；`base.env` 负责集中常量的结构与类型有效性，业务模板不得重复添加空输出、YAML、Map 或常量键保护。
- 运行时表达式以 `base.env` 输出经 `fromYaml` 恢复后实际传给正则函数的 string 为准，并与 `_env.tpl` 源码中的 YAML 双引号和反斜杠转义层明确区分。
- 捕获提取前必须先用 `mustRegexMatch` 确认匹配，再按用途选择 `mustRegexFind`、`mustRegexFindAll` 或 `mustRegexReplaceAll`；纯替换或拆分按规格使用 `mustRegexReplaceAll`、`mustRegexReplaceAllLiteral` 或 `mustRegexSplit`，并显式处理无匹配结果。
- 独立替换使用 `$n`，仅在需要与相邻文本消歧时使用 `${n}`。每次 `mustRegexReplaceAll` 提取后必须 `trim`。
- `base.get` 返回的 YAML string 参与多类型分支时，先完成 `fromYaml` 错误与真实类型检查；进入 string 分支后，使用 `SYS.YAML_QUOTED` 剥离 YAML 外层引号并 `trim`，再执行目标正则。map 与 string 的归一化必须互斥，其他类型或不匹配输入按规格立即失败或忽略，不得静默回退到另一类型。
- 示例见下方「多类型字段规整」。

## 取值与渲染实现

- 父级通过 `include` 调用子模板获取数据时，得到的永远是 map 类型字符串，并可直接交给 `fromYaml` 使用。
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
{{- $labels := include "base.get" (list . "labels" "" "right") | fromYaml }}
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

### 多类型字段规整

字段允许 map 与字符串简写时，按“有效 map / 其余输入统一按 string 简写全量匹配 / 不匹配即失败”分支。字符串先剥离 YAML 引号，再用单条正则一次性捕获全部位置槽，每个捕获值分别剥离外层引号后使用。

```gotemplate
{{- $_parsed := $_raw | fromYaml }}
{{- $_isErr := eq (include "base.isFromYamlError" $_parsed) "true" }}
{{- $_const := include "base.env" "" | fromYaml }}
{{- $value := dict }}

{{- if and (not $_isErr) (kindIs "map" $_parsed) }}
  {{- $value = $_parsed }}

{{- else }}
  {{- $_unquoted := mustRegexReplaceAll $_const.SYS.YAML_QUOTED ($_raw | trim) "$1" | trim }}
  {{- if not (mustRegexMatch $_const.APPS.DEPLOYMENT.STRATEGY $_unquoted) }}
    {{- fail "[example.template] value: string does not match the supported format" }}
  {{- end }}
  {{- $_type := mustRegexReplaceAll $_const.SYS.YAML_QUOTED (mustRegexReplaceAll $_const.APPS.DEPLOYMENT.STRATEGY $_unquoted "$1") "$1" | trim }}
  {{- $_maxSurge := mustRegexReplaceAll $_const.SYS.YAML_QUOTED (mustRegexReplaceAll $_const.APPS.DEPLOYMENT.STRATEGY $_unquoted "$2") "$1" | trim }}
  {{- $_maxUnavailable := mustRegexReplaceAll $_const.SYS.YAML_QUOTED (mustRegexReplaceAll $_const.APPS.DEPLOYMENT.STRATEGY $_unquoted "$3") "$1" | trim }}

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
