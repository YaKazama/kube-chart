{{- /*
  渲染 Kubernetes NodeAffinity 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - preferredDuringSchedulingIgnoredDuringExecution (PreferredSchedulingTerm array, 可选): 每项把原生 preference 或元素级 matchExpressions、matchFields 归一化为 preference 后委托 definitions.preferredSchedulingTerm。
    - requiredDuringSchedulingIgnoredDuringExecution (NodeSelector, 可选): 原生 NodeSelector map 直接委托；NodeSelectorTerm array 包裹为 nodeSelectorTerms 后委托 definitions.nodeSelector。

  边界:
    - 自行识别 preferred、required 短键与对应官方长键，并保留同级 *Alias；同一字段短键与长键同时存在非空取值时中断。
    - preferred 取值必须是 array，元素必须是 map；preferred 原生容器键 preference 与元素级 matchExpressions、matchFields 同时存在非空取值时中断。
    - 元素级 matchExpressions、matchFields 各自识别同级 *Alias，并在为空时省略；preference 存在非空取值时原样传递，否则由元素级字段构造。
    - required 先按 map 解析并直接委托；失败后按 array 解析，非空 array 包裹为 nodeSelectorTerms 后委托；两种解析都失败时中断。
    - 两个字段均保持输入顺序，每项对应一项输出，不合并、不去重、不重排。
    - 子模板返回值不是合法 YAML 时中断；字段无有效内容时不输出该字段，两个字段均无有效内容时输出空字符串，不输出空 map。

  入参: 上下文 map，可包含以下字段:
    - preferred               (PreferredSchedulingTerm array, 可选) 短键，兼容 preferredDuringSchedulingIgnoredDuringExecution
    - preferredDuringSchedulingIgnoredDuringExecution (PreferredSchedulingTerm array, 可选) 软性节点亲和性
    - required                (NodeSelector 或 NodeSelectorTerm array, 可选) 短键，兼容 requiredDuringSchedulingIgnoredDuringExecution
    - requiredDuringSchedulingIgnoredDuringExecution (NodeSelector 或 NodeSelectorTerm array, 可选) 硬性节点亲和性

  返回值: 可嵌入 affinity.nodeAffinity 下的 NodeAffinity YAML 字段片段；两个字段均无有效内容时为空字符串。

  示例:
    {{- include "definitions.nodeAffinity" (dict "required" (list (dict "matchExpressions" (list (dict "key" "a" "operator" "In" "values" (list "b")))))) }}
*/ -}}
{{- define "definitions.nodeAffinity" -}}
  {{- /* preferredDuringSchedulingIgnoredDuringExecution（PreferredSchedulingTerm array, 可选）: 元素必须为 map；preference 与元素级匹配字段互斥，归一化后连同 weight 逐项委托 definitions.preferredSchedulingTerm。 */ -}}
  {{- $_preferredRaw := include "definitions.nodeAffinity.schedulingValue" (list . "preferred" "preferredDuringSchedulingIgnoredDuringExecution") | trim }}
  {{- if $_preferredRaw }}
    {{- $_preferred := fromYamlArray $_preferredRaw }}
    {{- if eq (include "base.isFromYamlArrayError" $_preferred) "true" }}
      {{- fail "[definitions.nodeAffinity] preferred: must be array type" }}
    {{- end }}

    {{- $terms := list }}
    {{- range $index, $_term := $_preferred }}
      {{- if not (kindIs "map" $_term) }}
        {{- fail (printf "[definitions.nodeAffinity] preferred[%d]: must be map type, got '%s'" $index (kindOf $_term)) }}
      {{- end }}

      {{- /* preference（NodeSelectorTerm, 可选）: 原生容器键，与元素级 matchExpressions、matchFields 同时存在非空取值时中断。 */ -}}
      {{- $_preferenceRaw := include "base.get" (list $_term "preference") | trim }}

      {{- /* weight（integer, 必填）: 只校验存在性；标量形态与 1 - 100 范围均由 definitions.preferredSchedulingTerm 收口。 */ -}}
      {{- $_weightRaw := include "base.get" (list $_term "weight") | trim }}
      {{- if not $_weightRaw }}
        {{- fail (printf "[definitions.nodeAffinity] preferred[%d].weight: required field is missing or empty" $index) }}
      {{- end }}

      {{- /* matchExpressions、matchFields（NodeSelectorRequirement array, 可选）: 各自识别同级 *Alias，为空时省略对应键。 */ -}}
      {{- $_matchExpressions := include "definitions.nodeAffinity.matchList" (list $_term "preferred" "matchExpressions" $index) | fromYamlArray }}
      {{- $_matchFields := include "definitions.nodeAffinity.matchList" (list $_term "preferred" "matchFields" $index) | fromYamlArray }}
      {{- if and $_preferenceRaw (or $_matchExpressions $_matchFields) }}
        {{- fail (printf "[definitions.nodeAffinity] preferred[%d]: preference must not be set together with matchExpressions or matchFields" $index) }}
      {{- end }}

      {{- /* preference 归一化: 原生取值原样传递；缺失时由元素级匹配字段构造，两者都为空时本层中断。 */ -}}
      {{- $context := mustDeepCopy $_term }}
      {{- if not $_preferenceRaw }}
        {{- $preference := dict }}
        {{- if $_matchExpressions }}
          {{- $_ := set $preference "matchExpressions" $_matchExpressions }}
        {{- end }}
        {{- if $_matchFields }}
          {{- $_ := set $preference "matchFields" $_matchFields }}
        {{- end }}
        {{- if not $preference }}
          {{- fail (printf "[definitions.nodeAffinity] preferred[%d].preference: required field is missing or empty" $index) }}
        {{- end }}
        {{- $_ := set $context "preference" $preference }}
      {{- end }}

      {{- $terms = mustAppend $terms $context }}
    {{- end }}

    {{- if $terms }}
      {{- /* 逐项委托 definitions.preferredSchedulingTerm，返回值排除 YAML 解析错误后以 base.field 输出。 */ -}}
      {{- $rendered := list }}
      {{- range $index, $_term := $terms }}
        {{- $_termRendered := include "definitions.preferredSchedulingTerm" $_term | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_termRendered) "true" }}
          {{- fail (printf "[definitions.nodeAffinity] preferred[%d]: definitions.preferredSchedulingTerm returned invalid YAML" $index) }}
        {{- end }}
        {{- $rendered = mustAppend $rendered $_termRendered }}
      {{- end }}
      {{- include "base.field" (list "preferredDuringSchedulingIgnoredDuringExecution" $rendered "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* requiredDuringSchedulingIgnoredDuringExecution（NodeSelector 或 NodeSelectorTerm array, 可选）: map 直接委托 definitions.nodeSelector；非空 array 包裹为 nodeSelectorTerms 后整体委托。 */ -}}
  {{- $_requiredRaw := include "definitions.nodeAffinity.schedulingValue" (list . "required" "requiredDuringSchedulingIgnoredDuringExecution") | trim }}
  {{- if $_requiredRaw }}
    {{- $requiredContext := dict }}
    {{- $hasRequired := false }}
    {{- $_requiredMap := fromYaml $_requiredRaw }}
    {{- if eq (include "base.isFromYamlError" $_requiredMap) "true" }}
      {{- $_requiredList := fromYamlArray $_requiredRaw }}
      {{- if eq (include "base.isFromYamlArrayError" $_requiredList) "true" }}
        {{- fail "[definitions.nodeAffinity] required: must be map or array type" }}
      {{- end }}
      {{- if $_requiredList }}
        {{- $requiredContext = dict "nodeSelectorTerms" $_requiredList }}
        {{- $hasRequired = true }}
      {{- end }}
    {{- else }}
      {{- $requiredContext = $_requiredMap }}
      {{- $hasRequired = true }}
    {{- end }}

    {{- if $hasRequired }}
      {{- /* 委托 definitions.nodeSelector，返回值排除 YAML 解析错误后以 base.field 输出。 */ -}}
      {{- $_rendered := include "definitions.nodeSelector" $requiredContext | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[definitions.nodeAffinity] required: definitions.nodeSelector returned invalid YAML" }}
      {{- end }}
      {{- if $_rendered }}
        {{- include "base.field" (list "requiredDuringSchedulingIgnoredDuringExecution" $_rendered "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}
{{- end }}

{{- /*
  解析 NodeAffinity 的单个调度键。

  行为: 短键与长键各自经 base.get 取值（保留默认别名识别），非空时 trim；两者均非空时中断；否则返回唯一非空值的原始 YAML 字符串。

  入参: list [上下文 map, 短键, 长键]。

  边界: 只做取值、冲突判断与空值折叠；不解析 YAML、不校验 array 或 map 类型，也不判断子结构是否为空。

  返回值: 原始 YAML 字符串；两个键都为空时为空字符串。

  示例:
    {{- include "definitions.nodeAffinity.schedulingValue" (list . "preferred" "preferredDuringSchedulingIgnoredDuringExecution") }}
*/ -}}
{{- define "definitions.nodeAffinity.schedulingValue" -}}
  {{- $root := index . 0 }}
  {{- $shortKey := index . 1 }}
  {{- $longKey := index . 2 }}
  {{- $_short := include "base.get" (list $root $shortKey) | trim }}
  {{- $_long := include "base.get" (list $root $longKey) | trim }}
  {{- if and $_short $_long }}
    {{- fail (printf "[definitions.nodeAffinity] %s: must not be set together with %s" $shortKey $longKey) }}
  {{- end }}
  {{- default $_long $_short }}
{{- end }}

{{- /*
  归一化 preferred 元素中的 matchExpressions 或 matchFields。

  行为: 经 base.get 取值（保留默认别名识别），非空时解析为 array；取值不是 array 时中断，解析结果为空时输出空字符串。

  入参: list [元素 map, 子结构名, 字段名, 元素下标]。

  边界: 只做单个字段的取值、类型门禁与解析；不校验数组元素内部结构，也不判断元素本身是否为 map。

  返回值: 可 fromYamlArray 解析的 YAML 列表文本；字段缺失、为空或解析为空时为空字符串。

  示例:
    {{- include "definitions.nodeAffinity.matchList" (list $term "preferred" "matchExpressions" 0) | fromYamlArray }}
*/ -}}
{{- define "definitions.nodeAffinity.matchList" -}}
  {{- $term := index . 0 }}
  {{- $kind := index . 1 }}
  {{- $name := index . 2 }}
  {{- $index := index . 3 }}

  {{- $_raw := include "base.get" (list $term $name) | trim }}
  {{- if $_raw }}
    {{- $_match := fromYamlArray $_raw }}
    {{- if eq (include "base.isFromYamlArrayError" $_match) "true" }}
      {{- fail (printf "[definitions.nodeAffinity] %s[%d].%s: must be array type" $kind $index $name) }}
    {{- end }}
    {{- if $_match }}
      {{- toYamlPretty $_match }}
    {{- end }}
  {{- end }}
{{- end }}
