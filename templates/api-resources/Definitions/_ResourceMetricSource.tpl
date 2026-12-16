{{- /*
  渲染 Kubernetes ResourceMetricSource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - name (string, 必填): 资源名称。
    - target (MetricTarget, 必填): map 直接委托 definitions.metricTarget；字符串简写解析为 map 后委托。

  边界: 只输出 name 与 target；name 缺失、空白或非 string 时中断；target 缺失，或 map、简写非法时中断；未定义键忽略。

  入参: 上下文 map，包含 name 与 map/string target。

  返回值: ResourceMetricSource 的 YAML 字段片段。

  示例:
    {{- include "definitions.resourceMetricSource" (dict "name" "cpu" "target" "Utilization 80") }}
*/ -}}
{{- define "definitions.resourceMetricSource" -}}
  {{- /* name（string, 必填）: 资源名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[definitions.resourceMetricSource] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name "quote") }}

  {{- /* target（MetricTarget, 必填）: map 委托渲染，字符串简写解析为 MetricTarget map 后委托。 */ -}}
  {{- $_targetRaw := include "base.get" (list . "target" (dict "required" true)) }}
  {{- $target := $_targetRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $target) "true" }}
    {{- $const := include "base.env" "" | fromYaml }}
    {{- $pattern := $const.K8S.HORIZONTAL_POD_AUTOSCALER.METRIC_TARGET }}
    {{- $text := include "base.string.normalize" $_targetRaw | trim }}
    {{- if not (mustRegexMatch $pattern $text) }}
      {{- fail (printf "[definitions.resourceMetricSource] target: '%s' does not match '<type> <value>'" $text) }}
    {{- end }}
    {{- $type := trimAll "\"'" (mustRegexReplaceAll $pattern $text "$1") }}
    {{- $value := trimAll "\"'" (mustRegexReplaceAll $pattern $text "$2") }}
    {{- $target = dict
          "type" $type
          (get (dict "utilization" "averageUtilization" "averagevalue" "averageValue" "value" "value") (lower $type)) $value }}
  {{- end }}
  {{- $_rendered := include "definitions.metricTarget" $target | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
    {{- fail "[definitions.resourceMetricSource] target: definitions.metricTarget returned invalid YAML" }}
  {{- end }}
  {{- if not $_rendered }}
    {{- fail "[definitions.resourceMetricSource] target: definitions.metricTarget returned empty content" }}
  {{- end }}
  {{- include "base.field" (list "target" $_rendered "base.map") }}
{{- end }}
