{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GRPCRouteMatch 字段片段。

  行为 (按 API 字段顺序):
    - method (GRPCMethodMatch，可选): 接受 GRPCMethodMatch 对象或字符串简写；字符串简写由 gateway-api.definitions.grpcMethodMatch.normalize 归一化；缺失、null 或仅空白时省略。
    - headers (GRPCHeaderMatch array，可选): 接受 GRPCHeaderMatch 对象或字符串简写数组，元素可混写；字符串简写由 gateway-api.definitions.grpcHeaderMatch.normalize 归一化；拒绝空白字符串、空对象与 null，去重后最多 16 项，空结果省略。

  边界: 非数组或元素类型非法、数组元素为空白字符串/空对象/null、method 为空对象、字段取值非法时中断。
  入参: GRPCRouteMatch 对象 map，可包含 method 与 headers。
  返回值: 不含父键的 GRPCRouteMatch YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.grpcRouteMatch" (dict "method" "Exact foo.Bar Baz" "headers" (list "Exact x-version=2")) }}
*/ -}}
{{- define "gateway-api.definitions.grpcRouteMatch" -}}

  {{- /* method（GRPCMethodMatch，可选）: 接受对象或字符串简写，空字符串视为未设置；归一化后委托 gateway-api.definitions.grpcMethodMatch 渲染。 */ -}}
  {{- $_methodRaw := include "base.get" (list . "method") }}
  {{- $methodProvided := ne (trim $_methodRaw) "" }}
  {{- $method := dict }}
  {{- if $methodProvided }}
    {{- $_methodParsed := $_methodRaw | fromYaml }}
    {{- if and (ne (include "base.isFromYamlError" $_methodParsed) "true") (kindIs "map" $_methodParsed) }}
      {{- $method = $_methodParsed }}
    {{- else }}
      {{- $_methodString := include "base.string.normalize" (trim $_methodRaw) | trim }}
      {{- if $_methodString }}
        {{- $method = include "gateway-api.definitions.grpcMethodMatch.normalize" (dict "key" "method" "value" $_methodString) | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $method) "true" }}
          {{- fail "[gateway-api.definitions.grpcRouteMatch] method: gateway-api.definitions.grpcMethodMatch.normalize returned invalid YAML" }}
        {{- end }}
      {{- else }}
        {{- $methodProvided = false }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- if $methodProvided }}
    {{- $methodOutput := include "gateway-api.definitions.grpcMethodMatch" $method | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $methodOutput) "true" }}
      {{- fail "[gateway-api.definitions.grpcRouteMatch] method: gateway-api.definitions.grpcMethodMatch returned invalid YAML" }}
    {{- end }}
    {{- if empty $methodOutput }}
      {{- fail "[gateway-api.definitions.grpcRouteMatch] method: gateway-api.definitions.grpcMethodMatch returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "method" $methodOutput "base.map") }}
  {{- end }}

  {{- /* headers（GRPCHeaderMatch array，可选）: 对象或字符串简写拒绝空白字符串、空对象与 null，去重后最多 16 项；空结果省略。 */ -}}
  {{- $_headersParsed := include "base.get" (list . "headers") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_headersParsed) "true" }}
    {{- fail (printf "[gateway-api.definitions.grpcRouteMatch] headers: %s" (mustFirst $_headersParsed)) }}
  {{- end }}
  {{- $headers := list }}
  {{- range $_i, $_item := $_headersParsed }}
    {{- if kindIs "string" $_item }}
      {{- if not (trim $_item) }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteMatch] headers[%d]: must not be empty" $_i) }}
      {{- end }}
      {{- $_item = include "gateway-api.definitions.grpcHeaderMatch.normalize" (dict "key" (printf "headers[%d]" $_i) "value" (trim $_item)) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_item) "true" }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteMatch] headers[%d]: gateway-api.definitions.grpcHeaderMatch.normalize returned invalid YAML" $_i) }}
      {{- end }}

    {{- else if kindIs "map" $_item }}
      {{- if not $_item }}
        {{- fail (printf "[gateway-api.definitions.grpcRouteMatch] headers[%d]: object must not be empty" $_i) }}
      {{- end }}

    {{- else if kindIs "invalid" $_item }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteMatch] headers[%d]: must not be null" $_i) }}

    {{- else }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteMatch] headers[%d]: expected object or string type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include "gateway-api.definitions.grpcHeaderMatch" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[gateway-api.definitions.grpcRouteMatch] headers[%d]: gateway-api.definitions.grpcHeaderMatch returned invalid YAML" $_i) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $headers = mustAppend $headers $_rendered }}
    {{- end }}
  {{- end }}
  {{- $headers = mustUniq $headers }}
  {{- if gt (len $headers) 16 }}
    {{- fail "[gateway-api.definitions.grpcRouteMatch] headers: expected at most 16 entries" }}
  {{- end }}
  {{- if $headers }}
    {{- include "base.field" (list "headers" $headers "base.slice") }}
  {{- end }}
{{- end }}
