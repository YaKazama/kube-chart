{{- /*
  渲染 Kubernetes HPAScalingRules 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - policies (HPAScalingPolicy array, 必填): 接受 map 与 string 混合，丢弃空项，委托 definitions.hpaScalingPolicy 后去重。
    - selectPolicy (string, 可选): 归一化为 Max、Min 或 Disabled。
    - stabilizationWindowSeconds (integer, 可选): 取值范围 [0, 3600]，显式 0 保留。
    - tolerance (Quantity, 可选): 非空时委托 base.quantity 的 generic 类别。

  边界: 只输出上述字段；policies 缺失、非数组或清洗后为空时中断，元素非 map 非 string 或 string 非法时中断；selectPolicy 非法枚举、stabilizationWindowSeconds 越界或空字符串、tolerance 非标量或非法 Quantity 时中断；未定义键忽略。

  入参: 上下文 map，包含必填 policies 及可选 selectPolicy、stabilizationWindowSeconds、tolerance。

  返回值: HPAScalingRules 的 YAML 字段片段。

  示例:
    {{- include "definitions.hpaScalingRules" (dict "policies" (list "pods 4 60")) }}
*/ -}}
{{- define "definitions.hpaScalingRules" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* policies（HPAScalingPolicy array, 必填）: 扩缩容策略列表。 */ -}}
  {{- $_policiesParsed := include "base.get" (list . "policies" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_policiesParsed) "true" }}
    {{- fail "[definitions.hpaScalingRules] policies: must be array type" }}
  {{- end }}
  {{- $policies := list }}
  {{- range $_item := $_policiesParsed }}
    {{- if or (kindIs "invalid" $_item) (and (kindIs "map" $_item) (not $_item)) }}
      {{- continue }}
    {{- end }}
    {{- $policyContext := dict }}
    {{- if kindIs "string" $_item }}
      {{- $_text := trim $_item }}
      {{- if not $_text }}
        {{- continue }}
      {{- end }}
      {{- $_pattern := $const.K8S.HORIZONTAL_POD_AUTOSCALER.SCALING_POLICY }}
      {{- if not (mustRegexMatch $_pattern $_text) }}
        {{- fail (printf "[definitions.hpaScalingRules] policies: '%s' does not match '<type> <value> <periodSeconds>'" $_text) }}
      {{- end }}
      {{- $policyContext = dict
            "type" (trimAll "\"'" (mustRegexReplaceAll $_pattern $_text "$1"))
            "value" (trimAll "\"'" (mustRegexReplaceAll $_pattern $_text "$2"))
            "periodSeconds" (trimAll "\"'" (mustRegexReplaceAll $_pattern $_text "$3")) }}
    {{- else if kindIs "map" $_item }}
      {{- $policyContext = $_item }}
    {{- else }}
      {{- fail (printf "[definitions.hpaScalingRules] policies: each item must be object or string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "definitions.hpaScalingPolicy" $policyContext | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.hpaScalingRules] policies: definitions.hpaScalingPolicy returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $policies = mustAppend $policies $_rendered }}
    {{- end }}
  {{- end }}
  {{- $policies = mustUniq $policies }}
  {{- if not $policies }}
    {{- fail "[definitions.hpaScalingRules] policies: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "policies" $policies "base.slice") }}

  {{- /* selectPolicy（string, 可选）: 策略选择方式。 */ -}}
  {{- $selectPolicyAllows := list "Max" "Min" "Disabled" }}
  {{- $selectPolicy := include "base.string.normalize" (include "base.get" (list . "selectPolicy")) | trim }}
  {{- if $selectPolicy }}
    {{- $selectPolicy = include "base.string.enum" (list $selectPolicy $selectPolicyAllows) }}
    {{- include "base.field" (list "selectPolicy" $selectPolicy "base.string" $selectPolicyAllows) }}
  {{- end }}

  {{- /* stabilizationWindowSeconds（integer, 可选）: 稳定窗口秒数。 */ -}}
  {{- $_stabilizationRaw := include "base.get" (list . "stabilizationWindowSeconds" (dict "allowEmpty" false)) }}
  {{- if $_stabilizationRaw }}
    {{- $_stabilizationText := include "base.scalar.int" (list $_stabilizationRaw true) }}
    {{- $stabilizationWindowSeconds := int (include "base.int.range" (list (int (include "base.int" $_stabilizationText)) 0 3600)) }}
    {{- include "base.field" (list "stabilizationWindowSeconds" $stabilizationWindowSeconds "base.int") }}
  {{- end }}

  {{- /* tolerance（Quantity, 可选）: 容忍度；空值或仅空白时省略。 */ -}}
  {{- $_toleranceRaw := include "base.get" (list . "tolerance") }}
  {{- if $_toleranceRaw }}
    {{- $_toleranceScalar := include "base.scalar" $_toleranceRaw | fromYaml }}
    {{- if or (ne $_toleranceScalar.kind "string") (trim $_toleranceScalar.value) }}
      {{- $tolerance := include "base.quantity" (list $_toleranceRaw "generic") }}
      {{- include "base.field" (list "tolerance" $tolerance "base.rawString") }}
    {{- end }}
  {{- end }}
{{- end }}
