{{- /*
  渲染 Kubernetes HPAScalingPolicy 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - periodSeconds (integer, 必填): 取值范围 [1, 1800]。
    - type (string, 必填): 归一化为 Pods 或 Percent。
    - value (integer, 必填): 取值范围 [1, 2147483647]。

  边界: 只输出 periodSeconds、type 与 value；任一字段缺失、类型非法、越界或枚举非法时中断；未定义键忽略。

  入参: 上下文 map，包含必填的 periodSeconds、type 与 value。

  返回值: HPAScalingPolicy 的 YAML 字段片段。

  示例:
    {{- include "definitions.hpaScalingPolicy" (dict "periodSeconds" 60 "type" "pods" "value" 4) }}
*/ -}}
{{- define "definitions.hpaScalingPolicy" -}}
  {{- /* periodSeconds（integer, 必填）: 策略生效周期秒数。 */ -}}
  {{- $_periodSecondsRaw := include "base.get" (list . "periodSeconds" (dict "required" true)) }}
  {{- $_periodSecondsText := include "base.scalar.int" (list $_periodSecondsRaw true) }}
  {{- $periodSeconds := int (include "base.int.range" (list (int (include "base.int" $_periodSecondsText)) 1 1800)) }}
  {{- include "base.field" (list "periodSeconds" $periodSeconds "base.int") }}

  {{- /* type（string, 必填）: 策略类型。 */ -}}
  {{- $typeAllows := list "Pods" "Percent" }}
  {{- $type := include "base.string.normalize" (include "base.get" (list . "type" (dict "required" true))) | trim }}
  {{- if not $type }}
    {{- fail "[definitions.hpaScalingPolicy] type: required field is missing or empty" }}
  {{- end }}
  {{- $type = include "base.string.enum" (list $type $typeAllows) }}
  {{- include "base.field" (list "type" $type "base.string" $typeAllows) }}

  {{- /* value（integer, 必填）: 策略值。 */ -}}
  {{- $_valueRaw := include "base.get" (list . "value" (dict "required" true)) }}
  {{- $_valueText := include "base.scalar.int" (list $_valueRaw true) }}
  {{- $value := int (include "base.int.range" (list (int (include "base.int" $_valueText)) 1 2147483647)) }}
  {{- include "base.field" (list "value" $value "base.int") }}
{{- end }}
