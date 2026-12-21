{{- /*
  渲染 gateway.networking.k8s.io/v1 的原生 LabelSelector 字段片段。

  行为 (按 API 字段顺序):
    - matchExpressions (LabelSelectorRequirement array，可选): 只接受原生对象数组，拒绝字符串简写、空对象与 null；每项校验 operator 枚举与 values 适用性后委托 definitions.labelSelectorRequirement；空结果省略。
    - matchLabels (object，可选): 字符串键值映射；非空时渲染，空对象或 null 时省略。

  边界: 只接收原生 LabelSelector 对象 map；非对象输入、非数组、非法元素类型、operator/values 冲突或字段非法时中断。
  入参: LabelSelector 对象 map，可包含 matchExpressions 与 matchLabels。
  返回值: 不含父键的 LabelSelector YAML 字段片段；两个字段均未提供时返回空内容。

  示例:
    {{- include "gateway-api.definitions.labelSelector" (dict "matchLabels" (dict "app" "web") "matchExpressions" (list (dict "key" "tier" "operator" "In" "values" (list "frontend")))) }}
*/ -}}
{{- define "gateway-api.definitions.labelSelector" -}}
  {{- /* matchExpressions（LabelSelectorRequirement array，可选）: 只接受原生对象数组，校验 operator 与 values 适用性后委托 definitions.labelSelectorRequirement。 */ -}}
  {{- $_matchExpressionsParsed := include "base.get" (list . "matchExpressions") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_matchExpressionsParsed) "true" }}
    {{- fail "[gateway-api.definitions.labelSelector] matchExpressions: must be array type" }}
  {{- end }}
  {{- $matchExpressions := list }}
  {{- $allowedOperators := list "In" "NotIn" "Exists" "DoesNotExist" }}
  {{- range $_i, $_expression := $_matchExpressionsParsed }}
    {{- if kindIs "string" $_expression }}
      {{- fail (printf "[gateway-api.definitions.labelSelector] matchExpressions[%d]: expected object type, got 'string'" $_i) }}

    {{- else if kindIs "map" $_expression }}
      {{- if not $_expression }}
        {{- fail (printf "[gateway-api.definitions.labelSelector] matchExpressions[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_expression }}
      {{- fail (printf "[gateway-api.definitions.labelSelector] matchExpressions[%d]: expected object type, got 'null'" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.labelSelector] matchExpressions[%d]: expected object type, got '%s'" $_i (kindOf $_expression)) }}
    {{- end }}

    {{- $_operatorRaw := include "base.get" (list $_expression "operator" (dict "required" true)) }}
    {{- $operator := include "base.string.enum" (list (include "base.string.normalize" $_operatorRaw | trim) $allowedOperators) }}

    {{- $_valuesParsed := include "base.get" (list $_expression "values") | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_valuesParsed) "true" }}
      {{- fail (printf "[gateway-api.definitions.labelSelector] matchExpressions[%d].values: must be array type" $_i) }}
    {{- end }}
    {{- if or (eq $operator "In") (eq $operator "NotIn") }}
      {{- if not $_valuesParsed }}
        {{- fail (printf "[gateway-api.definitions.labelSelector] matchExpressions[%d].values: required for %s" $_i $operator) }}
      {{- end }}
      {{- range $_j, $_value := $_valuesParsed }}
        {{- if not (kindIs "string" $_value) }}
          {{- fail (printf "[gateway-api.definitions.labelSelector] matchExpressions[%d].values[%d]: expected string type, got '%s'" $_i $_j (kindOf $_value)) }}
        {{- end }}
      {{- end }}

    {{- else if $_valuesParsed }}
      {{- fail (printf "[gateway-api.definitions.labelSelector] matchExpressions[%d].values: must be empty for %s" $_i $operator) }}
    {{- end }}

    {{- $_rendered := include "definitions.labelSelectorRequirement" $_expression | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.labelSelector] matchExpressions[%d]: definitions.labelSelectorRequirement returned invalid YAML" $_i) }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail (printf "[gateway-api.definitions.labelSelector] matchExpressions[%d]: definitions.labelSelectorRequirement returned empty output" $_i) }}
    {{- end }}
    {{- $matchExpressions = mustAppend $matchExpressions $_rendered }}
  {{- end }}
  {{- if $matchExpressions }}
    {{- include "base.field" (list "matchExpressions" $matchExpressions "base.slice") }}
  {{- end }}

  {{- /* matchLabels（object，可选）: 字符串键值映射；非空时渲染，空对象或 null 时省略。 */ -}}
  {{- $_matchLabelsParsed := include "base.get" (list . "matchLabels") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_matchLabelsParsed) "true" }}
    {{- fail "[gateway-api.definitions.labelSelector] matchLabels: must be object type" }}
  {{- end }}
  {{- if not (kindIs "map" $_matchLabelsParsed) }}
    {{- fail "[gateway-api.definitions.labelSelector] matchLabels: must be object type" }}
  {{- end }}
  {{- range $_key, $_value := $_matchLabelsParsed }}
    {{- if not (kindIs "string" $_key) }}
      {{- fail (printf "[gateway-api.definitions.labelSelector] matchLabels: key must be string type, got '%s'" (kindOf $_key)) }}
    {{- end }}
    {{- if not (kindIs "string" $_value) }}
      {{- fail (printf "[gateway-api.definitions.labelSelector] matchLabels.%s: expected string type, got '%s'" $_key (kindOf $_value)) }}
    {{- end }}
  {{- end }}
  {{- if $_matchLabelsParsed }}
    {{- include "base.field" (list "matchLabels" $_matchLabelsParsed "base.map") }}
  {{- end }}
{{- end }}
