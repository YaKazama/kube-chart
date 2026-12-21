{{- /*
  渲染 gateway.networking.k8s.io/v1 的 AllowedListeners 字段片段。

  行为 (按 API 字段顺序):
    - namespaces (ListenerNamespaces，可选): 原生 ListenerNamespaces 对象，委托 gateway-api.definitions.listenerNamespaces 渲染；空对象或 null 时省略。

  边界: 只接收 AllowedListeners 对象 map；namespaces 类型或子模板输出非法时中断。
  入参: AllowedListeners 对象 map，可包含 namespaces。
  返回值: 不含父键的 AllowedListeners YAML 字段片段；无有效字段时返回空内容。

  示例:
    {{- include "gateway-api.definitions.allowedListeners" (dict "namespaces" (dict "from" "Same")) }}
*/ -}}
{{- define "gateway-api.definitions.allowedListeners" -}}
  {{- /* namespaces（ListenerNamespaces，可选）: 原生对象，委托 gateway-api.definitions.listenerNamespaces；空对象或 null 省略。 */ -}}
  {{- $_namespacesRaw := include "base.get" (list . "namespaces") }}
  {{- $_namespacesParsed := dict }}
  {{- if ne (trim $_namespacesRaw) "" }}
    {{- $_namespacesParsed = $_namespacesRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_namespacesParsed) "true" }}
      {{- fail "[gateway-api.definitions.allowedListeners] namespaces: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_namespacesParsed) }}
      {{- fail "[gateway-api.definitions.allowedListeners] namespaces: must be object type" }}
    {{- end }}
  {{- else }}
    {{- $_namespacesPresent := or (and (hasKey . "namespaces") (ne (kindOf (get . "namespaces")) "invalid")) (and (hasKey . "namespacesAlias") (ne (kindOf (get . "namespacesAlias")) "invalid")) }}
    {{- if $_namespacesPresent }}
      {{- $_namespacesIsMap := or (and (hasKey . "namespaces") (kindIs "map" (get . "namespaces"))) (and (hasKey . "namespacesAlias") (kindIs "map" (get . "namespacesAlias"))) }}
      {{- if not $_namespacesIsMap }}
        {{- fail "[gateway-api.definitions.allowedListeners] namespaces: must be object type" }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- if $_namespacesParsed }}
    {{- $_rendered := include "gateway-api.definitions.listenerNamespaces" $_namespacesParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[gateway-api.definitions.allowedListeners] namespaces: gateway-api.definitions.listenerNamespaces returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "namespaces" $_rendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
