{{- /*
  渲染 Kubernetes MetricSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - containerResource (ContainerResourceMetricSource, 互斥): 接受 map 或 `<container> <name> <type> <value>` 简写，委托 definitions.containerResourceMetricSource。
    - external (ExternalMetricSource, 互斥): 接受 map，委托 definitions.externalMetricSource。
    - object (ObjectMetricSource, 互斥): 接受 map，委托 definitions.objectMetricSource。
    - pods (PodsMetricSource, 互斥): 接受 map，委托 definitions.podsMetricSource。
    - resource (ResourceMetricSource, 互斥): 接受 map 或 `<name> target <type> <value>` 简写，委托 definitions.resourceMetricSource。
    - type (string, 必填): 指标类型，输出官方拼写并与来源字段对应。

  边界: 只输出所选的单个来源字段与 type；type 缺失、非法或与来源不匹配，来源缺失、多个、非法，子模板返回非法 YAML 或空内容时中断；未定义键忽略。

  入参: 上下文 map，包含 type 与互斥来源字段之一。

  返回值: MetricSpec 的 YAML 字段片段。

  示例:
    {{- include "definitions.metricSpec" (dict "type" "resource" "resource" "cpu target Utilization 80") }}
*/ -}}
{{- define "definitions.metricSpec" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $sources := list "containerResource" "external" "object" "pods" "resource" }}
  {{- $shorthandSources := list "containerResource" "resource" }}
  {{- $defines := dict
        "containerResource" "definitions.containerResourceMetricSource"
        "external" "definitions.externalMetricSource"
        "object" "definitions.objectMetricSource"
        "pods" "definitions.podsMetricSource"
        "resource" "definitions.resourceMetricSource" }}

  {{- /* containerResource（ContainerResourceMetricSource）、external（ExternalMetricSource）、object（ObjectMetricSource）、pods（PodsMetricSource）、resource（ResourceMetricSource）: 与 type 对应的互斥来源字段，恰提供一个。 */ -}}
  {{- $source := "" }}
  {{- $sourceRaw := "" }}
  {{- range $_source := $sources }}
    {{- $_raw := include "base.get" (list $ $_source) | trim }}
    {{- if or (hasKey $ $_source) $_raw }}
      {{- if $source }}
        {{- fail (printf "[definitions.metricSpec] %s: mutually exclusive with '%s'" $_source $source) }}
      {{- end }}
      {{- $source = $_source }}
      {{- $sourceRaw = $_raw }}
    {{- end }}
  {{- end }}
  {{- if not $source }}
    {{- fail "[definitions.metricSpec] fields: exactly one source field is required" }}
  {{- end }}
  {{- if not $sourceRaw }}
    {{- fail (printf "[definitions.metricSpec] %s: must not be null or empty" $source) }}
  {{- end }}

  {{- $sourceContext := dict }}
  {{- $_parsed := $sourceRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
    {{- $_allowed := ternary "object or string" "object" (has $source $shorthandSources) }}
    {{- $_array := $sourceRaw | fromYamlArray }}
    {{- if ne (include "base.isFromYamlArrayError" $_array) "true" }}
      {{- fail (printf "[definitions.metricSpec] %s: must be %s type, got 'slice'" $source $_allowed) }}
    {{- end }}
    {{- $_scalar := include "base.scalar" $sourceRaw | fromYaml }}
    {{- if or (not (has $source $shorthandSources)) (ne $_scalar.kind "string") }}
      {{- fail (printf "[definitions.metricSpec] %s: must be %s type, got '%s'" $source $_allowed $_scalar.kind) }}
    {{- end }}
    {{- $_text := trim $_scalar.value }}
    {{- if eq $source "resource" }}
      {{- $_pattern := $const.K8S.HORIZONTAL_POD_AUTOSCALER.METRIC_SPEC_RESOURCE }}
      {{- if not (mustRegexMatch $_pattern $_text) }}
        {{- fail (printf "[definitions.metricSpec] resource: '%s' does not match '<name> target <type> <value>'" $_text) }}
      {{- end }}
      {{- $sourceContext = dict
            "name" (trimAll "\"'" (mustRegexReplaceAll $_pattern $_text "$1"))
            "target" (printf "%s %s" (trimAll "\"'" (mustRegexReplaceAll $_pattern $_text "$2")) (trimAll "\"'" (mustRegexReplaceAll $_pattern $_text "$3"))) }}

    {{- else }}
      {{- $_pattern := $const.K8S.HORIZONTAL_POD_AUTOSCALER.METRIC_SPEC_CONTAINER_RESOURCE }}
      {{- if not (mustRegexMatch $_pattern $_text) }}
        {{- fail (printf "[definitions.metricSpec] containerResource: '%s' does not match '<container> <name> <type> <value>'" $_text) }}
      {{- end }}
      {{- $sourceContext = dict
            "container" (trimAll "\"'" (mustRegexReplaceAll $_pattern $_text "$1"))
            "name" (trimAll "\"'" (mustRegexReplaceAll $_pattern $_text "$2"))
            "target" (printf "%s %s" (trimAll "\"'" (mustRegexReplaceAll $_pattern $_text "$3")) (trimAll "\"'" (mustRegexReplaceAll $_pattern $_text "$4"))) }}
    {{- end }}

  {{- else }}
    {{- $sourceContext = $_parsed }}
  {{- end }}

  {{- $_define := get $defines $source }}
  {{- $_rendered := include $_define $sourceContext | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
    {{- fail (printf "[definitions.metricSpec] %s: %s returned invalid YAML" $source $_define) }}
  {{- end }}
  {{- if not $_rendered }}
    {{- fail (printf "[definitions.metricSpec] %s: %s returned empty content" $source $_define) }}
  {{- end }}
  {{- include "base.field" (list $source $_rendered "base.map") }}

  {{- /* type（string, 必填）: 指标类型，输出官方拼写并与来源字段对应。 */ -}}
  {{- $typeAllows := list "ContainerResource" "External" "Object" "Pods" "Resource" }}
  {{- $type := include "base.string.normalize" (include "base.get" (list . "type" (dict "required" true))) | trim }}
  {{- if not $type }}
    {{- fail "[definitions.metricSpec] type: required field is missing or empty" }}
  {{- end }}
  {{- $type = include "base.string.enum" (list $type $typeAllows) }}
  {{- $_expected := get (dict "ContainerResource" "containerResource" "External" "external" "Object" "object" "Pods" "pods" "Resource" "resource") $type }}
  {{- if ne $source $_expected }}
    {{- fail (printf "[definitions.metricSpec] type: '%s' must pair with '%s', got '%s'" $type $_expected $source) }}
  {{- end }}
  {{- include "base.field" (list "type" $type "base.string" $typeAllows) }}
{{- end }}
