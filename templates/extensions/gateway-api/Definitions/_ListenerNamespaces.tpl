{{- /*
  渲染 gateway.networking.k8s.io/v1 的 ListenerNamespaces 字段片段。

  行为 (按 API 字段顺序):
    - from (FromNamespaces，可选): 接受 All、Selector、Same、None，输入不区分大小写并归一化为官方值；省略时不输出，API 默认 None。
    - selector (LabelSelector，可选): 原生 LabelSelector 对象；当 from 为 Selector 时必须提供，否则中断。

  边界: 只接收 ListenerNamespaces 对象 map；from 枚举、selector 类型或条件必填非法时中断。
  入参: ListenerNamespaces 对象 map，可包含 from 与 selector。
  返回值: 不含父键的 ListenerNamespaces YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.listenerNamespaces" (dict "from" "Selector" "selector" (dict "matchLabels" (dict "team" "edge"))) }}
*/ -}}
{{- define "gateway-api.definitions.listenerNamespaces" -}}
  {{- /* from（FromNamespaces，可选）: All、Selector、Same 或 None，大小写不敏感归一化。 */ -}}
  {{- $allowedFrom := list "All" "Selector" "Same" "None" }}
  {{- $from := "" }}
  {{- $_fromRaw := include "base.get" (list . "from") }}
  {{- if $_fromRaw }}
    {{- $_fromValue := include "base.string.normalize" $_fromRaw | trim }}
    {{- if $_fromValue }}
      {{- $from = include "base.string.enum" (list $_fromValue $allowedFrom) }}
    {{- end }}
  {{- end }}

  {{- /* selector（LabelSelector，可选）: 原生选择器对象；from 为 Selector 时必须提供。 */ -}}
  {{- $_selectorPresent := or (and (hasKey . "selector") (ne (kindOf (get . "selector")) "invalid")) (and (hasKey . "selectorAlias") (ne (kindOf (get . "selectorAlias")) "invalid")) }}
  {{- $_selectorRaw := include "base.get" (list . "selector") }}
  {{- $selector := dict }}
  {{- if $_selectorPresent }}
    {{- if ne (trim $_selectorRaw) "" }}
      {{- $_selectorParsed := $_selectorRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_selectorParsed) "true" }}
        {{- fail "[gateway-api.definitions.listenerNamespaces] selector: must be object type" }}
      {{- end }}
      {{- if not (kindIs "map" $_selectorParsed) }}
        {{- fail "[gateway-api.definitions.listenerNamespaces] selector: must be object type" }}
      {{- end }}
      {{- if $_selectorParsed }}
        {{- $_selectorRendered := include "gateway-api.definitions.labelSelector" $_selectorParsed | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_selectorRendered) "true" }}
          {{- fail "[gateway-api.definitions.listenerNamespaces] selector: gateway-api.definitions.labelSelector returned invalid YAML" }}
        {{- end }}
        {{- if $_selectorRendered }}
          {{- $selector = $_selectorRendered }}
        {{- end }}
      {{- end }}
    {{- else }}
      {{- $_selectorIsMap := or (and (hasKey . "selector") (kindIs "map" (get . "selector"))) (and (hasKey . "selectorAlias") (kindIs "map" (get . "selectorAlias"))) }}
      {{- if not $_selectorIsMap }}
        {{- fail "[gateway-api.definitions.listenerNamespaces] selector: must be object type" }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- if and (eq $from "Selector") (not $_selectorPresent) }}
    {{- fail "[gateway-api.definitions.listenerNamespaces] selector: required when from is Selector" }}
  {{- end }}

  {{- if $from }}
    {{- include "base.field" (list "from" $from "base.string" $allowedFrom) }}
  {{- end }}
  {{- if $selector }}
    {{- include "base.field" (list "selector" $selector "base.map") }}
  {{- else if $_selectorPresent }}
    {{- include "base.field" (list "selector" (dict) "base.map") }}
  {{- end }}
{{- end }}
