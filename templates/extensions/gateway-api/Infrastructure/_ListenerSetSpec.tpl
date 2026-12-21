{{- /*
  渲染 gateway.networking.k8s.io/v1 的 ListenerSetSpec 字段片段。

  行为 (按 API 字段顺序):
    - parentRef (ParentGatewayReference，必填): 接受原生对象或 <name>[@namespace][/kind][/group] 字符串简写，拒绝空白、空对象与 null；字符串简写由 gateway-api.definitions.parentGatewayReference.normalize 归一化；委托 gateway-api.definitions.parentGatewayReference 渲染。
    - listeners (ListenerEntry array，必填): 只接受原生对象数组，拒绝字符串简写、空对象与 null；每项委托 gateway-api.definitions.listenerEntry，1～64 项并保持输入顺序；listeners[].name 在 ListenerSet 内须唯一。

  边界: 只接收 ListenerSetSpec 对象 map；parentRef 或 listeners 必填缺失、类型非法、简写格式非法、元素非法、数量越界、名称重复或子模板输出非法时中断；未定义字段忽略。
  入参: 上下文 map，ListenerSetSpec 字段直接位于 `.`，与 ObjectMeta 字段同层；可包含 parentRef 与 listeners。
  返回值: ListenerSetSpec YAML 字段片段。

  示例:
    {{- include "gateway-api.infrastructure.listenerSetSpec" (dict "parentRef" (dict "name" "edge") "listeners" (list (dict "name" "web" "port" 80 "protocol" "HTTP"))) }}
*/ -}}
{{- define "gateway-api.infrastructure.listenerSetSpec" -}}
  {{- /* parentRef（ParentGatewayReference，必填）: 接受原生对象或字符串简写，归一化后委托 gateway-api.definitions.parentGatewayReference 渲染。 */ -}}
  {{- $_parentRefRaw := include "base.get" (list . "parentRef" (dict "required" true)) }}
  {{- $_parentRefParsed := $_parentRefRaw | fromYaml }}
  {{- $parentRefInput := dict }}
  {{- if and (ne (include "base.isFromYamlError" $_parentRefParsed) "true") (kindIs "map" $_parentRefParsed) }}
    {{- $parentRefInput = $_parentRefParsed }}

  {{- else }}
    {{- $_parentRefString := include "base.string.normalize" ($_parentRefRaw | trim) | trim }}
    {{- $parentRefInput = include "gateway-api.definitions.parentGatewayReference.normalize" (dict "key" "parentRef" "value" $_parentRefString) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $parentRefInput) "true" }}
      {{- fail "[gateway-api.infrastructure.listenerSetSpec] parentRef: gateway-api.definitions.parentGatewayReference.normalize returned invalid YAML" }}
    {{- end }}
  {{- end }}
  {{- $parentRef := include "gateway-api.definitions.parentGatewayReference" $parentRefInput | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $parentRef) "true" }}
    {{- fail "[gateway-api.infrastructure.listenerSetSpec] parentRef: gateway-api.definitions.parentGatewayReference returned invalid YAML" }}
  {{- end }}
  {{- if empty $parentRef }}
    {{- fail "[gateway-api.infrastructure.listenerSetSpec] parentRef: gateway-api.definitions.parentGatewayReference returned empty output" }}
  {{- end }}

  {{- /* listeners（ListenerEntry array，必填）: 原生对象数组，1～64 项，名称唯一并保持顺序。 */ -}}
  {{- $_listenersParsed := include "base.get" (list . "listeners" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_listenersParsed) "true" }}
    {{- fail "[gateway-api.infrastructure.listenerSetSpec] listeners: must be array type" }}
  {{- end }}
  {{- $listeners := list }}
  {{- $seenListenerNames := dict }}
  {{- range $_i, $_item := $_listenersParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.infrastructure.listenerSetSpec] listeners[%d]: expected object type, got 'string'" $_i) }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.infrastructure.listenerSetSpec] listeners[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.infrastructure.listenerSetSpec] listeners[%d]: expected object type, got 'null'" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.infrastructure.listenerSetSpec] listeners[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.listenerEntry" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.infrastructure.listenerSetSpec] listeners[%d]: gateway-api.definitions.listenerEntry returned invalid YAML" $_i) }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail (printf "[gateway-api.infrastructure.listenerSetSpec] listeners[%d]: gateway-api.definitions.listenerEntry returned empty output" $_i) }}
    {{- end }}
    {{- $_listenerName := lower (toString (get $_rendered "name")) }}
    {{- if hasKey $seenListenerNames $_listenerName }}
      {{- fail (printf "[gateway-api.infrastructure.listenerSetSpec] listeners[%d].name: duplicate listener name '%s'" $_i $_listenerName) }}
    {{- end }}
    {{- $_ := set $seenListenerNames $_listenerName true }}
    {{- $listeners = mustAppend $listeners $_rendered }}
  {{- end }}
  {{- if or (lt (len $listeners) 1) (gt (len $listeners) 64) }}
    {{- fail "[gateway-api.infrastructure.listenerSetSpec] listeners: expected 1 to 64 entries" }}
  {{- end }}

  {{- include "base.field" (list "parentRef" $parentRef "base.map") }}
  {{- include "base.field" (list "listeners" $listeners "base.slice") }}
{{- end }}
