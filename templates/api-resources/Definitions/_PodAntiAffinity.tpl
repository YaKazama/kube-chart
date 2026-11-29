{{- /*
  渲染 Kubernetes PodAntiAffinity 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - preferredDuringSchedulingIgnoredDuringExecution (WeightedPodAffinityTerm array, 可选): 自行识别 preferred 短键与长键，每个元素归一化为只含 weight 与 podAffinityTerm 的上下文后委托 definitions.weightedPodAffinityTerm。
    - requiredDuringSchedulingIgnoredDuringExecution (PodAffinityTerm array, 可选): 自行识别 required 短键与长键，每个元素原样委托 definitions.podAffinityTerm。

  边界:
    - 本层自行识别两个字段的短键与官方长键，并保留同级 *Alias；同一字段短键与长键同时存在非空取值时中断。
    - preferred 元素的 weight 保留默认别名识别以支持 weightAlias；weight 必须是 integer 字面量，缺失、null、空字符串、带引号数字、浮点及其他类型均中断，1-100 范围由子模板校验。
    - preferred 元素的 podAffinityTerm 与除 weight、weightAlias、podAffinityTerm、podAffinityTermAlias 外的同级术语字段互斥；两者同时存在非空取值时中断；仅 podAffinityTerm 存在时使用其解析结果，仅同级字段存在时作为 podAffinityTerm，两者都未提供时按必填缺失中断。
    - required 元素只透传 map 本体；weight、topologyKey、labelSelector、namespaceSelector、matchLabelKeys、namespaces 等字段语义由子模板负责。
    - 字段取值不是 array 时中断；元素为 null 或空 map 时跳过；元素不是 map 时中断。
    - 子模板返回值不是合法 YAML 时中断；字段无有效元素时不输出该字段，两个字段均无有效内容时输出空字符串，不输出空 map。
    - 本层及其私有辅助模板的失败消息使用各自模板名，委托子模板抛出的失败消息原样传播，不捕获、不改写。

  入参: 上下文 map，可包含以下字段:
    - preferred  (WeightedPodAffinityTerm array, 可选) 短键，兼容 preferredDuringSchedulingIgnoredDuringExecution
    - preferredDuringSchedulingIgnoredDuringExecution (WeightedPodAffinityTerm array, 可选) 软性 Pod 反亲和性
    - required   (PodAffinityTerm array, 可选) 短键，兼容 requiredDuringSchedulingIgnoredDuringExecution
    - requiredDuringSchedulingIgnoredDuringExecution (PodAffinityTerm array, 可选) 硬性 Pod 反亲和性

  返回值: 可嵌入 podAntiAffinity 下的 PodAntiAffinity YAML 字段片段，不含 podAntiAffinity 键本身；两个字段均无有效内容时为空字符串。

  示例:
    {{- include "definitions.podAntiAffinity" (dict "required" (list (dict "topologyKey" "zone"))) }}
*/ -}}
{{- define "definitions.podAntiAffinity" -}}
  {{- /* preferredDuringSchedulingIgnoredDuringExecution（WeightedPodAffinityTerm array, 可选）: 元素先归一化为只含 weight 与 podAffinityTerm 的上下文，再逐项委托 definitions.weightedPodAffinityTerm。 */ -}}
  {{- include "definitions.podAntiAffinity.weightedTermList" (list . "preferred" "preferredDuringSchedulingIgnoredDuringExecution" "definitions.weightedPodAffinityTerm") }}

  {{- /* requiredDuringSchedulingIgnoredDuringExecution（PodAffinityTerm array, 可选）: 元素原样逐项委托 definitions.podAffinityTerm。 */ -}}
  {{- include "definitions.podAntiAffinity.termList" (list . "required" "requiredDuringSchedulingIgnoredDuringExecution" "definitions.podAffinityTerm") }}
{{- end }}

{{- /*
  解析 PodAntiAffinity 的单个调度键。

  行为: 短键与长键各自经 base.get 取值（保留默认别名识别），非空时 trim；两者均非空时中断；否则返回唯一非空值的原始 YAML 字符串。

  入参: list [上下文 map, 短键, 长键]。

  边界: 只做取值、冲突判断与空值折叠；不解析 YAML、不校验 array 或 map 类型，也不判断子结构是否为空。

  返回值: 原始 YAML 字符串；两个键都为空时为空字符串。

  示例:
    {{- include "definitions.podAntiAffinity.schedulingValue" (list . "required" "requiredDuringSchedulingIgnoredDuringExecution") }}
*/ -}}
{{- define "definitions.podAntiAffinity.schedulingValue" -}}
  {{- $root := index . 0 }}
  {{- $shortKey := index . 1 }}
  {{- $longKey := index . 2 }}
  {{- $_short := include "base.get" (list $root $shortKey) | trim }}
  {{- $_long := include "base.get" (list $root $longKey) | trim }}
  {{- if and $_short $_long }}
    {{- fail (printf "[definitions.podAntiAffinity] %s: must not be set together with %s" $shortKey $longKey) }}
  {{- end }}
  {{- default $_long $_short }}
{{- end }}

{{- /*
  原样渲染 PodAntiAffinity 中的单个术语数组字段。

  行为: 经 definitions.podAntiAffinity.schedulingValue 取值（短键与长键冲突时中断），非空时解析为 array；元素必须为 map，空 map 与 null 元素跳过，其他类型中断；每个有效元素以本体作为上下文委托 termTemplate；返回值排除 YAML 解析错误后以 base.field 输出。

  入参: list [上下文, 短键, 长键, 元素处理模板名]。

  边界: 只负责取值、类型门禁、元素跳过、逐项委托与字段输出；元素内部字段语义由被委托模板负责。

  返回值: 已渲染的字段片段；字段缺失、无有效元素或解析为空时不输出。

  示例:
    {{- include "definitions.podAntiAffinity.termList" (list .Values.podAntiAffinity "required" "requiredDuringSchedulingIgnoredDuringExecution" "definitions.podAffinityTerm") }}
*/ -}}
{{- define "definitions.podAntiAffinity.termList" -}}
  {{- $root := index . 0 }}
  {{- $shortKey := index . 1 }}
  {{- $longKey := index . 2 }}
  {{- $termTemplate := index . 3 }}

  {{- $_raw := include "definitions.podAntiAffinity.schedulingValue" (list $root $shortKey $longKey) | trim }}
  {{- if $_raw }}
    {{- $_terms := fromYamlArray $_raw }}
    {{- if eq (include "base.isFromYamlArrayError" $_terms) "true" }}
      {{- fail (printf "[definitions.podAntiAffinity.termList] %s: must be array type" $longKey) }}
    {{- end }}

    {{- $rendered := list }}
    {{- range $index, $_term := $_terms }}
      {{- if kindIs "map" $_term }}
        {{- if $_term }}
          {{- /* 委托子模板: 直接使用列表的 map 元素本体，不包装、不拆分。 */ -}}
          {{- $_termRendered := include $termTemplate $_term | fromYaml }}
          {{- if eq (include "base.isFromYamlError" $_termRendered) "true" }}
            {{- fail (printf "[definitions.podAntiAffinity.termList] %s[%d]: %s returned invalid YAML" $longKey $index $termTemplate) }}
          {{- end }}
          {{- $rendered = mustAppend $rendered $_termRendered }}
        {{- end }}

      {{- else if not (kindIs "invalid" $_term) }}
        {{- fail (printf "[definitions.podAntiAffinity.termList] %s[%d]: must be map type, got '%s'" $longKey $index (kindOf $_term)) }}
      {{- end }}
    {{- end }}

    {{- if $rendered }}
      {{- include "base.field" (list $longKey $rendered "base.slice") }}
    {{- end }}
  {{- end }}
{{- end }}

{{- /*
  先归一化再渲染 PodAntiAffinity 中的单个术语数组字段。

  行为: 经 definitions.podAntiAffinity.schedulingValue 取值（短键与长键冲突时中断），非空时解析为 array；元素必须为 map，空 map 与 null 元素跳过，其他类型中断；每个有效元素先经 definitions.podAntiAffinity.weightedTerm 归一化为只含 weight 与 podAffinityTerm 的上下文，再委托 termTemplate；返回值排除 YAML 解析错误后以 base.field 输出。

  入参: list [上下文, 短键, 长键, 元素处理模板名]。

  边界: 只负责取值、类型门禁、元素跳过、上下文归一化、逐项委托与字段输出；归一化与元素内部字段语义分别由 definitions.podAntiAffinity.weightedTerm 与被委托模板负责。

  返回值: 已渲染的字段片段；字段缺失、无有效元素或解析为空时不输出。

  示例:
    {{- include "definitions.podAntiAffinity.weightedTermList" (list .Values.podAntiAffinity "preferred" "preferredDuringSchedulingIgnoredDuringExecution" "definitions.weightedPodAffinityTerm") }}
*/ -}}
{{- define "definitions.podAntiAffinity.weightedTermList" -}}
  {{- $root := index . 0 }}
  {{- $shortKey := index . 1 }}
  {{- $longKey := index . 2 }}
  {{- $termTemplate := index . 3 }}

  {{- $_raw := include "definitions.podAntiAffinity.schedulingValue" (list $root $shortKey $longKey) | trim }}
  {{- if $_raw }}
    {{- $_terms := fromYamlArray $_raw }}
    {{- if eq (include "base.isFromYamlArrayError" $_terms) "true" }}
      {{- fail (printf "[definitions.podAntiAffinity.weightedTermList] %s: must be array type" $longKey) }}
    {{- end }}

    {{- $rendered := list }}
    {{- range $index, $_term := $_terms }}
      {{- if kindIs "map" $_term }}
        {{- if $_term }}
          {{- /* 委托子模板: 归一化后的 weight 与 podAffinityTerm 上下文，不含原元素其余键。 */ -}}
          {{- $context := include "definitions.podAntiAffinity.weightedTerm" (list $_term $longKey $index) | fromYaml }}
          {{- $_termRendered := include $termTemplate $context | fromYaml }}
          {{- if eq (include "base.isFromYamlError" $_termRendered) "true" }}
            {{- fail (printf "[definitions.podAntiAffinity.weightedTermList] %s[%d]: %s returned invalid YAML" $longKey $index $termTemplate) }}
          {{- end }}
          {{- $rendered = mustAppend $rendered $_termRendered }}
        {{- end }}

      {{- else if not (kindIs "invalid" $_term) }}
        {{- fail (printf "[definitions.podAntiAffinity.weightedTermList] %s[%d]: must be map type, got '%s'" $longKey $index (kindOf $_term)) }}
      {{- end }}
    {{- end }}

    {{- if $rendered }}
      {{- include "base.field" (list $longKey $rendered "base.slice") }}
    {{- end }}
  {{- end }}
{{- end }}

{{- /*
  把 preferred 元素归一化为 WeightedPodAffinityTerm 的委托上下文。

  行为: weight 经 base.get 取值并保留默认别名识别，缺失或为空时中断，原始 YAML 文本必须匹配整数正则，通过后归一为 int64；podAffinityTerm 与同级术语字段互斥，同时存在非空取值时中断；仅 podAffinityTerm 存在时解析为 map，仅同级字段存在时作为 podAffinityTerm，两者都未提供或结果为空 map 时中断。

  入参: list [元素 map, 子结构名, 元素下标]。

  边界: 只做上下文归一化，包含 weight 的整数形态校验、podAffinityTerm 与同级字段的冲突判断；不校验 weight 取值范围，也不渲染任何字段。

  返回值: 可 fromYaml 解析且恒含 weight 与 podAffinityTerm 两个键的 YAML 映射文本。

  示例:
    {{- include "definitions.podAntiAffinity.weightedTerm" (list $term "preferredDuringSchedulingIgnoredDuringExecution" 0) | fromYaml }}
*/ -}}
{{- define "definitions.podAntiAffinity.weightedTerm" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $term := index . 0 }}
  {{- $kind := index . 1 }}
  {{- $index := index . 2 }}

  {{- /* weight（integer, 必填）: 默认别名识别支持 weightAlias；原始 YAML 文本直接匹配 TYPES.INT，带引号数字、浮点及其他类型一律中断，范围由子模板校验。 */ -}}
  {{- $_weightRaw := include "base.get" (list $term "weight") | trim }}
  {{- if not $_weightRaw }}
    {{- fail (printf "[definitions.podAntiAffinity.weightedTerm] %s[%d].weight: required field is missing or empty" $kind $index) }}
  {{- end }}
  {{- if not (mustRegexMatch $const.TYPES.INT $_weightRaw) }}
    {{- fail (printf "[definitions.podAntiAffinity.weightedTerm] %s[%d].weight: must be integer type, got '%s'" $kind $index $_weightRaw) }}
  {{- end }}
  {{- $weight := int64 $_weightRaw }}

  {{- /* podAffinityTerm（PodAffinityTerm, 可选）: 原生取值按 map 解析；与同级术语字段同时存在非空取值时中断。 */ -}}
  {{- $_podTermRaw := include "base.get" (list $term "podAffinityTerm") | trim }}
  {{- $podTerm := dict }}
  {{- if $_podTermRaw }}
    {{- $_parsed := fromYaml $_podTermRaw }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail (printf "[definitions.podAntiAffinity.weightedTerm] %s[%d].podAffinityTerm: must be map type" $kind $index) }}
    {{- end }}
    {{- if not (kindIs "map" $_parsed) }}
      {{- fail (printf "[definitions.podAntiAffinity.weightedTerm] %s[%d].podAffinityTerm: must be map type, got '%s'" $kind $index (kindOf $_parsed)) }}
    {{- end }}
    {{- $podTerm = $_parsed }}
  {{- end }}

  {{- /* weight、weightAlias、podAffinityTerm、podAffinityTermAlias 不参与同级字段折叠；其余字段作为抽象形态的术语本体。 */ -}}
  {{- $rest := mustDeepCopy $term }}
  {{- $_ := unset $rest "weight" }}
  {{- $_ := unset $rest "weightAlias" }}
  {{- $_ := unset $rest "podAffinityTerm" }}
  {{- $_ := unset $rest "podAffinityTermAlias" }}
  {{- if and $_podTermRaw $rest }}
    {{- fail (printf "[definitions.podAntiAffinity.weightedTerm] %s[%d]: podAffinityTerm must not be set together with term fields" $kind $index) }}
  {{- end }}
  {{- if not $_podTermRaw }}
    {{- $podTerm = $rest }}
  {{- end }}
  {{- if not $podTerm }}
    {{- fail (printf "[definitions.podAntiAffinity.weightedTerm] %s[%d].podAffinityTerm: required field is missing or empty" $kind $index) }}
  {{- end }}

  {{- toYamlPretty (dict "weight" $weight "podAffinityTerm" $podTerm) }}
{{- end }}
