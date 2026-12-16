{{- /*
  渲染 Kubernetes ExternalMetricSource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - metric (MetricIdentifier, 必填): 委托 definitions.metricIdentifier。
    - target (MetricTarget, 必填): map 直接委托 definitions.metricTarget；字符串简写解析为 map 后委托。

  边界: 只输出 metric 与 target；metric 非 map 或子模板失败时中断；target 缺失，或 map、简写非法时中断；未定义键忽略。

  入参: 上下文 map，包含 metric map 与 map/string target。

  返回值: ExternalMetricSource 的 YAML 字段片段。

  示例:
    {{- include "definitions.externalMetricSource" (dict "metric" (dict "name" "queue_depth") "target" "AverageValue 10") }}
*/ -}}
{{- define "definitions.externalMetricSource" -}}
  {{- /* metric（MetricIdentifier, 必填）: 指标标识。 */ -}}
  {{- $metric := include "base.get" (list . "metric" (dict "required" true)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metric) "true" }}
    {{- fail "[definitions.externalMetricSource] metric: must be map type" }}
  {{- end }}
  {{- if not (kindIs "map" $metric) }}
    {{- fail "[definitions.externalMetricSource] metric: must be map type" }}
  {{- end }}
  {{- $_rendered := include "definitions.metricIdentifier" $metric | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
    {{- fail "[definitions.externalMetricSource] metric: definitions.metricIdentifier returned invalid YAML" }}
  {{- end }}
  {{- if not $_rendered }}
    {{- fail "[definitions.externalMetricSource] metric: definitions.metricIdentifier returned empty content" }}
  {{- end }}
  {{- include "base.field" (list "metric" $_rendered "base.map") }}

  {{- /* target（MetricTarget, 必填）: map 委托渲染，字符串简写解析为 MetricTarget map 后委托。 */ -}}
  {{- $_targetRaw := include "base.get" (list . "target" (dict "required" true)) }}
  {{- $target := $_targetRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $target) "true" }}
    {{- $const := include "base.env" "" | fromYaml }}
    {{- $pattern := $const.K8S.HORIZONTAL_POD_AUTOSCALER.METRIC_TARGET }}
    {{- $text := include "base.string.normalize" $_targetRaw | trim }}
    {{- if not (mustRegexMatch $pattern $text) }}
      {{- fail (printf "[definitions.externalMetricSource] target: '%s' does not match '<type> <value>'" $text) }}
    {{- end }}
    {{- $type := trimAll "\"'" (mustRegexReplaceAll $pattern $text "$1") }}
    {{- $value := trimAll "\"'" (mustRegexReplaceAll $pattern $text "$2") }}
    {{- $target = dict
          "type" $type
          (get (dict "utilization" "averageUtilization" "averagevalue" "averageValue" "value" "value") (lower $type)) $value }}
  {{- end }}
  {{- $_rendered := include "definitions.metricTarget" $target | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
    {{- fail "[definitions.externalMetricSource] target: definitions.metricTarget returned invalid YAML" }}
  {{- end }}
  {{- if not $_rendered }}
    {{- fail "[definitions.externalMetricSource] target: definitions.metricTarget returned empty content" }}
  {{- end }}
  {{- include "base.field" (list "target" $_rendered "base.map") }}
{{- end }}
