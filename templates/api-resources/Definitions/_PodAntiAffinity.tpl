{{- /*
  渲染 Kubernetes PodAntiAffinity 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - preferredDuringSchedulingIgnoredDuringExecution (WeightedPodAffinityTerm array, 可选): 经 base.arrayField 识别 preferred 短键与长键，每个元素归一化为只含 weight 与 podAffinityTerm 的上下文后委托 definitions.weightedPodAffinityTerm，结果由 base.field 输出。
    - requiredDuringSchedulingIgnoredDuringExecution (PodAffinityTerm array, 可选): 经 base.arrayField 识别 required 短键与长键，每个元素原样委托 definitions.podAffinityTerm，结果由 base.field 输出。

  边界:
    - 本层经 base.arrayField 识别两个字段的短键与官方长键，并保留同级 *Alias；同一字段短键与长键同时存在非空取值时中断。
    - preferred 元素的 weight 保留默认别名识别以支持 weightAlias；weight 必须是 integer 字面量，缺失、null、空字符串、带引号数字、浮点及其他类型均中断，1-100 范围由子模板校验。
    - preferred 元素的 podAffinityTerm 与除 weight、weightAlias、podAffinityTerm、podAffinityTermAlias 外的同级术语字段互斥；两者同时存在非空取值时中断；仅 podAffinityTerm 存在时使用其解析结果，仅同级字段存在时作为 podAffinityTerm，两者都未提供时按必填缺失中断。
    - required 元素只透传 map 本体；weight、topologyKey、labelSelector、namespaceSelector、matchLabelKeys、namespaces 等字段语义由子模板负责。
    - 字段取值不是 array 时中断；元素为 null 或空 map 时跳过；元素不是 map 时中断。
    - 子模板返回值不是合法 YAML 时中断；字段无有效元素时不输出该字段，两个字段均无有效内容时输出空字符串，不输出空 map。
    - 共享 helper 的失败消息使用 owner 模板名，委托子模板抛出的失败消息原样传播，不捕获、不改写。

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
  {{- /* preferredDuringSchedulingIgnoredDuringExecution（WeightedPodAffinityTerm array, 可选）: 经 base.arrayField 识别短键与长键，逐项归一化后委托 definitions.weightedPodAffinityTerm；本模板以 base.field 输出返回数据。 */ -}}
  {{- $_preferred := include "base.arrayField" (dict "context" . "short" "preferred" "long" "preferredDuringSchedulingIgnoredDuringExecution" "template" "definitions.weightedPodAffinityTerm" "normalize" "definitions.weightedPodAffinityTerm.normalize" "owner" "definitions.podAntiAffinity") }}
  {{- if $_preferred }}
    {{- $_preferredData := fromYamlArray $_preferred }}
    {{- if eq (include "base.isFromYamlArrayError" $_preferredData) "true" }}
      {{- fail "[definitions.podAntiAffinity] preferredDuringSchedulingIgnoredDuringExecution: base.arrayField returned invalid YAML" }}
    {{- end }}
    {{- include "base.field" (list "preferredDuringSchedulingIgnoredDuringExecution" $_preferredData "base.slice") }}
  {{- end }}

  {{- /* requiredDuringSchedulingIgnoredDuringExecution（PodAffinityTerm array, 可选）: 经 base.arrayField 识别短键与长键，元素原样逐项委托 definitions.podAffinityTerm；本模板以 base.field 输出返回数据。 */ -}}
  {{- $_required := include "base.arrayField" (dict "context" . "short" "required" "long" "requiredDuringSchedulingIgnoredDuringExecution" "template" "definitions.podAffinityTerm" "owner" "definitions.podAntiAffinity") }}
  {{- if $_required }}
    {{- $_requiredData := fromYamlArray $_required }}
    {{- if eq (include "base.isFromYamlArrayError" $_requiredData) "true" }}
      {{- fail "[definitions.podAntiAffinity] requiredDuringSchedulingIgnoredDuringExecution: base.arrayField returned invalid YAML" }}
    {{- end }}
    {{- include "base.field" (list "requiredDuringSchedulingIgnoredDuringExecution" $_requiredData "base.slice") }}
  {{- end }}
{{- end }}
