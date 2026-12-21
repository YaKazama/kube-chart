{{- /*
  渲染 gateway.networking.k8s.io/v1 的 ListenerFilters 字段片段。

  行为 (按 API 字段顺序):
    - requests (ListenerFilter array，可选): 只接受原生对象数组，拒绝字符串简写、空对象与 null；每项委托 gateway-api.definitions.listenerFilter，最多 16 项并 MUST 保持输入顺序；空结果省略。

  边界: 只接收 ListenerFilters 对象 map；requests 非数组、元素非法、数量超限或子模板输出非法时中断。
  入参: ListenerFilters 对象 map，可包含 requests。
  返回值: 不含父键的 ListenerFilters YAML 字段片段；无有效字段时返回空内容。

  示例:
    {{- include "gateway-api.definitions.listenerFilters" (dict "requests" (list (dict "type" "ExtensionRef" "extensionRef" (dict "group" "example.com" "kind" "AuthPlugin" "name" "jwt")))) }}
*/ -}}
{{- define "gateway-api.definitions.listenerFilters" -}}
  {{- /* requests（ListenerFilter array，可选）: 原生对象数组，最多 16 项并保持顺序。 */ -}}
  {{- $_requestsParsed := include "base.get" (list . "requests") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_requestsParsed) "true" }}
    {{- fail "[gateway-api.definitions.listenerFilters] requests: must be array type" }}
  {{- end }}
  {{- $requests := list }}
  {{- range $_i, $_item := $_requestsParsed }}
    {{- if kindIs "string" $_item }}
      {{- fail (printf "[gateway-api.definitions.listenerFilters] requests[%d]: expected object type, got 'string'" $_i) }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.listenerFilters] requests[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.listenerFilters] requests[%d]: expected object type, got 'null'" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.listenerFilters] requests[%d]: expected object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.listenerFilter" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.listenerFilters] requests[%d]: gateway-api.definitions.listenerFilter returned invalid YAML" $_i) }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail (printf "[gateway-api.definitions.listenerFilters] requests[%d]: gateway-api.definitions.listenerFilter returned empty output" $_i) }}
    {{- end }}
    {{- $requests = mustAppend $requests $_rendered }}
  {{- end }}
  {{- if gt (len $requests) 16 }}
    {{- fail "[gateway-api.definitions.listenerFilters] requests: expected at most 16 entries" }}
  {{- end }}
  {{- if $requests }}
    {{- include "base.field" (list "requests" $requests "base.slice") }}
  {{- end }}
{{- end }}
