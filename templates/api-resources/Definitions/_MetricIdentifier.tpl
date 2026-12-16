{{- /*
  渲染 Kubernetes MetricIdentifier 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - name (string, 必填): 指标名称。
    - selector (LabelSelector, 可选): 非空 map 委托 definitions.labelSelector。

  边界: 只输出 name 与 selector；name 缺失、空白或非 string 时中断；selector 缺失、null 或空 map 时省略，非 map 或子模板失败时中断；未定义键忽略。

  入参: 上下文 map，包含 name 与可选的 selector。

  返回值: MetricIdentifier 的 YAML 字段片段。

  示例:
    {{- include "definitions.metricIdentifier" (dict "name" "cpu-usage") }}
*/ -}}
{{- define "definitions.metricIdentifier" -}}
  {{- /* name（string, 必填）: 指标名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[definitions.metricIdentifier] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name "quote") }}

  {{- /* selector（LabelSelector, 可选）: 非空 map 委托渲染。 */ -}}
  {{- $selector := include "base.get" (list . "selector" (dict "allowEmpty" false)) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $selector) "true" }}
    {{- fail "[definitions.metricIdentifier] selector: must be object type" }}
  {{- end }}
  {{- if not (kindIs "map" $selector) }}
    {{- fail "[definitions.metricIdentifier] selector: must be object type" }}
  {{- end }}
  {{- if $selector }}
    {{- $_rendered := include "definitions.labelSelector" $selector | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.metricIdentifier] selector: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "selector" $_rendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
