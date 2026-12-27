{{- /*
  渲染 Kubernetes MetricTarget 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - averageUtilization (integer, Utilization 时必填): 取值范围 [0, 2147483647]，显式 0 保留。
    - averageValue (Quantity, AverageValue 时必填): 按通用 Quantity 校验并保留文本。
    - type (string, 必填): 归一化为 Utilization、Value 或 AverageValue。
    - value (Quantity, Value 时必填): 按通用 Quantity 校验并保留文本。

  边界: 入参是父级已归一化的 map，本模板不解析字符串简写；type 与目标字段严格对应且恰提供一个；缺失、多余、类型非法或越界时中断；未定义键忽略。

  入参: 上下文 map，包含 type 及对应的目标字段。

  返回值: MetricTarget 的 YAML 字段片段。

  示例:
    {{- include "definitions.metricTarget" (dict "type" "Utilization" "averageUtilization" 80) }}
*/ -}}
{{- define "definitions.metricTarget" -}}
  {{- /* type（string, 必填）: 目标类型，归一化为官方值。 */ -}}
  {{- $typeAllows := list "Utilization" "Value" "AverageValue" }}
  {{- $type := include "base.string.normalize" (include "base.get" (list . "type" (dict "required" true))) | trim }}
  {{- if not $type }}
    {{- fail "[definitions.metricTarget] type: required field is missing or empty" }}
  {{- end }}
  {{- $type = include "base.string.enum" (list $type $typeAllows) }}

  {{- /* 目标字段（互斥）: 与 type 严格对应且恰提供一个。 */ -}}
  {{- $present := list }}
  {{- range $_field := list "averageUtilization" "averageValue" "value" }}
    {{- if or (hasKey $ $_field) (ne (trim (include "base.get" (list $ $_field))) "") }}
      {{- $present = mustAppend $present $_field }}
    {{- end }}
  {{- end }}
  {{- if ne (len $present) 1 }}
    {{- fail (printf "[definitions.metricTarget] fields: exactly one of 'averageUtilization', 'averageValue' or 'value' is required, got '%s'" (join ", " $present)) }}
  {{- end }}
  {{- $_expected := get (dict "Utilization" "averageUtilization" "AverageValue" "averageValue" "Value" "value") $type }}
  {{- if ne (index $present 0) $_expected }}
    {{- fail (printf "[definitions.metricTarget] type: '%s' must pair with '%s', got '%s'" $type $_expected (index $present 0)) }}
  {{- end }}

  {{- if eq $type "Utilization" }}
    {{- /* averageUtilization（integer, 必填）: 目标平均利用率百分比。 */ -}}
    {{- $_raw := include "base.get" (list . "averageUtilization" (dict "required" true)) }}
    {{- $_text := include "base.scalar.int" (list $_raw true) }}
    {{- $averageUtilization := int (include "base.int.range" (list (int (include "base.int" $_text)) 0 2147483647)) }}
    {{- include "base.field" (list "averageUtilization" $averageUtilization "base.int") }}
    {{- include "base.field" (list "type" $type "base.string" $typeAllows) }}

  {{- else if eq $type "AverageValue" }}
    {{- /* averageValue（Quantity, 必填）: 目标平均值。 */ -}}
    {{- $_raw := include "base.get" (list . "averageValue" (dict "required" true)) }}
    {{- $averageValue := include "base.quantity" (list $_raw "generic") }}
    {{- include "base.field" (list "averageValue" $averageValue "base.rawString") }}
    {{- include "base.field" (list "type" $type "base.string" $typeAllows) }}

  {{- else }}
    {{- include "base.field" (list "type" $type "base.string" $typeAllows) }}
    {{- /* value（Quantity, 必填）: 目标值。 */ -}}
    {{- $_raw := include "base.get" (list . "value" (dict "required" true)) }}
    {{- $value := include "base.quantity" (list $_raw "generic") }}
    {{- include "base.field" (list "value" $value "base.rawString") }}
  {{- end }}
{{- end }}
