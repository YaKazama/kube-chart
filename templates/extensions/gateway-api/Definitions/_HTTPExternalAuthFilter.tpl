{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPExternalAuthFilter 字段片段。

  行为 (按 API 字段顺序):
    - protocol (HTTPRouteExternalAuthProtocol，必填): 只接受 HTTP 与 GRPC，输入不区分大小写并归一化为官方值。
    - backendRef (BackendObjectReference，必填): 接受对象或 <name>[@namespace][:port][/kind][/group] 简写，核心组 Service 必须指定 port，简写不接受 #weight；对象忽略 weight 字段。
    - grpc (GRPCAuthConfig，可选): 接受对象或空格/逗号分隔字符串（映射为 allowedHeaders），委托 gateway-api.definitions.grpcAuthConfig 渲染。
    - http (HTTPAuthConfig，可选): 仅接受对象，委托 gateway-api.definitions.httpAuthConfig 渲染。
    - grpc 与 http 同为非空时中断。
    - forwardBody (ForwardBodyConfig，可选): 接受对象或抽象整数（映射为 maxSize），委托 gateway-api.definitions.forwardBodyConfig 渲染。

  边界: 只接收 HTTPExternalAuthFilter 对象 map；protocol、backendRef、grpc/http 互斥、forwardBody 类型或子模板输出非法时中断。
  入参: HTTPExternalAuthFilter 对象 map，包含必填 protocol、backendRef 与可选 grpc、http、forwardBody。
  返回值: 不含父键的 HTTPExternalAuthFilter YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.httpExternalAuthFilter" (dict "protocol" "HTTP" "backendRef" (dict "name" "auth" "port" 8080) "http" (dict "allowedHeaders" "authorization")) }}
*/ -}}
{{- define "gateway-api.definitions.httpExternalAuthFilter" -}}
  {{- $protocolAllowed := list "HTTP" "GRPC" }}

  {{- /* protocol（HTTPRouteExternalAuthProtocol，必填）: 外部认证协议枚举，输入不区分大小写并归一化。 */ -}}
  {{- $protocolRaw := include "base.get" (list . "protocol" (dict "required" true)) }}
  {{- $protocol := include "base.string.enum" (list (include "base.string.normalize" $protocolRaw | trim) $protocolAllowed) }}

  {{- /* backendRef（BackendObjectReference，必填）: 对象或简写归一化，核心组 Service 必须指定 port，简写拒绝 #weight。 */ -}}
  {{- $_backendRaw := include "base.get" (list . "backendRef" (dict "required" true)) }}
  {{- $_backendParsed := $_backendRaw | fromYaml }}
  {{- $backendInput := dict }}
  {{- if and (ne (include "base.isFromYamlError" $_backendParsed) "true") (kindIs "map" $_backendParsed) }}
    {{- $backendInput = omit $_backendParsed "weight" "weightAlias" }}
  {{- else }}
    {{- $_backendText := include "base.string.normalize" (trim $_backendRaw) | trim }}
    {{- if not $_backendText }}
      {{- fail "[gateway-api.definitions.httpExternalAuthFilter] backendRef: must not be empty" }}
    {{- end }}
    {{- if contains "#" $_backendText }}
      {{- fail "[gateway-api.definitions.httpExternalAuthFilter] backendRef: shorthand must not include #weight" }}
    {{- end }}
    {{- $backendInput = include "gateway-api.definitions.backendRef.normalize" (dict "key" "backendRef" "value" $_backendText) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $backendInput) "true" }}
      {{- fail "[gateway-api.definitions.httpExternalAuthFilter] backendRef: gateway-api.definitions.backendRef.normalize returned invalid YAML" }}
    {{- end }}
  {{- end }}
  {{- $backendRef := include "gateway-api.definitions.backendRef" $backendInput | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $backendRef) "true" }}
    {{- fail "[gateway-api.definitions.httpExternalAuthFilter] backendRef: gateway-api.definitions.backendRef returned invalid YAML" }}
  {{- end }}
  {{- if empty $backendRef }}
    {{- fail "[gateway-api.definitions.httpExternalAuthFilter] backendRef: gateway-api.definitions.backendRef returned empty output" }}
  {{- end }}

  {{- /* grpc（GRPCAuthConfig，可选）: 对象直接使用，字符串映射为 allowedHeaders，委托 gateway-api.definitions.grpcAuthConfig 渲染。 */ -}}
  {{- $_grpcRaw := include "base.get" (list . "grpc") }}
  {{- $grpcInput := dict }}
  {{- if ne (trim $_grpcRaw) "" }}
    {{- $_grpcParsed := $_grpcRaw | fromYaml }}
    {{- if and (ne (include "base.isFromYamlError" $_grpcParsed) "true") (kindIs "map" $_grpcParsed) }}
      {{- if $_grpcParsed }}
        {{- $grpcInput = $_grpcParsed }}
      {{- end }}
    {{- else }}
      {{- $_grpcText := include "base.string.normalize" (trim $_grpcRaw) | trim }}
      {{- if $_grpcText }}
        {{- $grpcInput = dict "allowedHeaders" $_grpcText }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- $grpc := dict }}
  {{- if $grpcInput }}
    {{- $_grpcRendered := include "gateway-api.definitions.grpcAuthConfig" $grpcInput | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_grpcRendered) "true" }}
      {{- fail "[gateway-api.definitions.httpExternalAuthFilter] grpc: gateway-api.definitions.grpcAuthConfig returned invalid YAML" }}
    {{- end }}
    {{- if $_grpcRendered }}
      {{- $grpc = $_grpcRendered }}
    {{- end }}
  {{- end }}

  {{- /* http（HTTPAuthConfig，可选）: 仅接受对象，委托 gateway-api.definitions.httpAuthConfig 渲染。 */ -}}
  {{- $_httpRaw := include "base.get" (list . "http") }}
  {{- $httpInput := dict }}
  {{- if ne (trim $_httpRaw) "" }}
    {{- $_httpParsed := $_httpRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_httpParsed) "true" }}
      {{- fail "[gateway-api.definitions.httpExternalAuthFilter] http: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_httpParsed) }}
      {{- fail "[gateway-api.definitions.httpExternalAuthFilter] http: must be object type" }}
    {{- end }}
    {{- if $_httpParsed }}
      {{- $httpInput = $_httpParsed }}
    {{- end }}
  {{- end }}
  {{- $http := dict }}
  {{- if $httpInput }}
    {{- $_httpRendered := include "gateway-api.definitions.httpAuthConfig" $httpInput | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_httpRendered) "true" }}
      {{- fail "[gateway-api.definitions.httpExternalAuthFilter] http: gateway-api.definitions.httpAuthConfig returned invalid YAML" }}
    {{- end }}
    {{- if $_httpRendered }}
      {{- $http = $_httpRendered }}
    {{- end }}
  {{- end }}
  {{- if and $grpc $http }}
    {{- fail "[gateway-api.definitions.httpExternalAuthFilter] grpc: mutually exclusive with http" }}
  {{- end }}

  {{- /* forwardBody（ForwardBodyConfig，可选）: 对象直接使用，标量整数映射为 maxSize，委托 gateway-api.definitions.forwardBodyConfig 渲染。 */ -}}
  {{- $_forwardRaw := include "base.get" (list . "forwardBody") }}
  {{- $forwardInput := dict }}
  {{- if ne (trim $_forwardRaw) "" }}
    {{- $_forwardParsed := $_forwardRaw | fromYaml }}
    {{- if and (ne (include "base.isFromYamlError" $_forwardParsed) "true") (kindIs "map" $_forwardParsed) }}
      {{- if $_forwardParsed }}
        {{- $forwardInput = $_forwardParsed }}
      {{- end }}
    {{- else }}
      {{- $_forwardText := include "base.scalar.int" (trim $_forwardRaw) }}
      {{- if ne $_forwardText "" }}
        {{- $forwardInput = dict "maxSize" (int $_forwardText) }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- $forwardBody := dict }}
  {{- if $forwardInput }}
    {{- $_forwardRendered := include "gateway-api.definitions.forwardBodyConfig" $forwardInput | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_forwardRendered) "true" }}
      {{- fail "[gateway-api.definitions.httpExternalAuthFilter] forwardBody: gateway-api.definitions.forwardBodyConfig returned invalid YAML" }}
    {{- end }}
    {{- if $_forwardRendered }}
      {{- $forwardBody = $_forwardRendered }}
    {{- end }}
  {{- end }}

  {{- include "base.field" (list "protocol" $protocol "base.string" $protocolAllowed) }}
  {{- include "base.field" (list "backendRef" $backendRef "base.map") }}
  {{- if $grpc }}
    {{- include "base.field" (list "grpc" $grpc "base.map") }}
  {{- end }}
  {{- if $http }}
    {{- include "base.field" (list "http" $http "base.map") }}
  {{- end }}
  {{- if $forwardBody }}
    {{- include "base.field" (list "forwardBody" $forwardBody "base.map") }}
  {{- end }}
{{- end }}
