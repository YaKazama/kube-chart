{{- /*
  渲染 Kubernetes HorizontalPodAutoscalerSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - behavior (HorizontalPodAutoscalerBehavior, 可选): 委托 definitions.horizontalPodAutoscalerBehavior，空结果省略。
    - maxReplicas (integer, 必填): 取值范围 [1, 2147483647]。
    - metrics (MetricSpec array, 可选): 逐项委托 definitions.metricSpec，丢弃空项并去重后输出。
    - minReplicas (integer, 可选): 取值范围 [0, 2147483647]，显式 0 保留，且不得超过 maxReplicas。
    - scaleTargetRef (CrossVersionObjectReference, 必填): map 直接委托 definitions.crossVersionObjectReference；字符串简写解析为 map 后委托。

  边界: 只输出上述字段；behavior 缺失、null 或空 map 时省略，非 map 时中断；maxReplicas 缺失、越界或非整数时中断；minReplicas 缺失或 null 时省略，非法或超过 maxReplicas 时中断；metrics 非数组或含非 map/null 元素时中断；scaleTargetRef 缺失或非法时中断；未定义键忽略。

  入参: 上下文 map，包含 maxReplicas、scaleTargetRef 及可选 behavior、metrics、minReplicas。

  返回值: HorizontalPodAutoscalerSpec 的 YAML 字段片段。

  示例:
    {{- include "autoscaling.horizontalPodAutoscalerSpec" (dict "maxReplicas" 3 "scaleTargetRef" "web Deployment apps/v1") }}
*/ -}}
{{- define "autoscaling.horizontalPodAutoscalerSpec" -}}
  {{- /* behavior（HorizontalPodAutoscalerBehavior, 可选）: 解析为 map，非 map 时中断；委托渲染，空结果省略。 */ -}}
  {{- $behavior := include "base.get" (list . "behavior" (dict "allowEmpty" false)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $behavior) "true" }}
    {{- fail "[autoscaling.horizontalPodAutoscalerSpec] behavior: must be object type" }}
  {{- end }}
  {{- $_rendered := include "definitions.horizontalPodAutoscalerBehavior" $behavior | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
    {{- fail "[autoscaling.horizontalPodAutoscalerSpec] behavior: definitions.horizontalPodAutoscalerBehavior returned invalid YAML" }}
  {{- end }}
  {{- if $_rendered }}
    {{- include "base.field" (list "behavior" $_rendered "base.map") }}
  {{- end }}

  {{- /* maxReplicas（integer, 必填）: 最大副本数。 */ -}}
  {{- $_maxReplicasRaw := include "base.get" (list . "maxReplicas" (dict "required" true)) }}
  {{- $_maxReplicasText := include "base.scalar.int" (list $_maxReplicasRaw true) }}
  {{- $maxReplicas := int (include "base.int.range" (list (int (include "base.int" $_maxReplicasText)) 1 2147483647)) }}
  {{- include "base.field" (list "maxReplicas" $maxReplicas "base.int") }}

  {{- /* metrics（MetricSpec array, 可选）: 指标规格列表。 */ -}}
  {{- $_metricsParsed := include "base.get" (list . "metrics" (dict "allowEmpty" false)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_metricsParsed) "true" }}
    {{- fail "[autoscaling.horizontalPodAutoscalerSpec] metrics: must be array type" }}
  {{- end }}
  {{- $metrics := list }}
  {{- range $_item := $_metricsParsed }}
    {{- if and (not (kindIs "invalid" $_item)) (not (kindIs "map" $_item)) }}
      {{- fail (printf "[autoscaling.horizontalPodAutoscalerSpec] metrics: each item must be object or null type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- if $_item }}
      {{- $_rendered := include "definitions.metricSpec" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[autoscaling.horizontalPodAutoscalerSpec] metrics: definitions.metricSpec returned invalid YAML" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $metrics = mustAppend $metrics $_rendered }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- $metrics = mustUniq $metrics }}
  {{- if $metrics }}
    {{- include "base.field" (list "metrics" $metrics "base.slice") }}
  {{- end }}

  {{- /* minReplicas（integer, 可选）: 最小副本数。 */ -}}
  {{- $_minReplicasRaw := include "base.get" (list . "minReplicas" (dict "allowEmpty" false)) }}
  {{- if $_minReplicasRaw }}
    {{- $_minReplicasText := include "base.scalar.int" (list $_minReplicasRaw true) }}
    {{- $minReplicas := int (include "base.int.range" (list (int (include "base.int" $_minReplicasText)) 0 2147483647)) }}
    {{- if gt $minReplicas $maxReplicas }}
      {{- fail (printf "[autoscaling.horizontalPodAutoscalerSpec] minReplicas: %d must not exceed maxReplicas %d" $minReplicas $maxReplicas) }}
    {{- end }}
    {{- include "base.field" (list "minReplicas" $minReplicas "base.int") }}
  {{- end }}

  {{- /* scaleTargetRef（CrossVersionObjectReference, 必填）: map 委托渲染，字符串简写解析为引用 map 后委托。 */ -}}
  {{- $_scaleTargetRefRaw := include "base.get" (list . "scaleTargetRef" (dict "required" true)) }}
  {{- $scaleTargetRef := $_scaleTargetRefRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $scaleTargetRef) "true" }}
    {{- $const := include "base.env" "" | fromYaml }}
    {{- $pattern := $const.K8S.HORIZONTAL_POD_AUTOSCALER.CROSS_VERSION_OBJECT_REFERENCE }}
    {{- $text := include "base.string.normalize" $_scaleTargetRefRaw | trim }}
    {{- if not (mustRegexMatch $pattern $text) }}
      {{- fail (printf "[autoscaling.horizontalPodAutoscalerSpec] scaleTargetRef: '%s' does not match '<name> <kind> [apiVersion]'" $text) }}
    {{- end }}
    {{- $scaleTargetRef = dict
          "name" (trimAll "\"'" (mustRegexReplaceAll $pattern $text "$1"))
          "kind" (trimAll "\"'" (mustRegexReplaceAll $pattern $text "$2")) }}
    {{- $apiVersion := trimAll "\"'" (mustRegexReplaceAll $pattern $text "$3") }}
    {{- if $apiVersion }}
      {{- $_ := set $scaleTargetRef "apiVersion" $apiVersion }}
    {{- end }}
  {{- end }}
  {{- $_rendered := include "definitions.crossVersionObjectReference" $scaleTargetRef | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
    {{- fail "[autoscaling.horizontalPodAutoscalerSpec] scaleTargetRef: definitions.crossVersionObjectReference returned invalid YAML" }}
  {{- end }}
  {{- if not $_rendered }}
    {{- fail "[autoscaling.horizontalPodAutoscalerSpec] scaleTargetRef: definitions.crossVersionObjectReference returned empty content" }}
  {{- end }}
  {{- include "base.field" (list "scaleTargetRef" $_rendered "base.map") }}
{{- end }}
