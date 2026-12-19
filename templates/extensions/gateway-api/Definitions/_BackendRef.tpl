{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 BackendRef。

  行为 (按 API 字段顺序):
    - group (Group，可选): 允许显式空组或 DNS 子域名，如 foo.example.com。
    - kind (Kind，可选): 保留类型拼写，如 Service 或扩展类型 BackendPool。
    - name (ObjectName，必填): 标识后端。
    - namespace (Namespace，可选): 单个 DNS 标签，如 apps。
    - port (PortNumber，条件必填): 核心组 Service 必须指定 1～65535 的服务端口。
    - weight (integer，可选): 相对权重范围为 0～1000000。

  边界: 引用格式、字段类型或取值非法时中断。
  入参: 局部 map，ref 为对象或字符串简写，_rkind 为顶层资源身份。
  返回值: 不含列表标记的 BackendRef YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.backendRef" (dict "ref" "dns@apps:53#0" "_rkind" "UDPRoute") }}
*/ -}}
{{- define "gateway-api.definitions.backendRef" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}
  {{- $_raw := include "base.get" (list . "ref" (dict "required" true)) }}
  {{- $_input := fromYaml (printf "ref:%s" (nindent 2 $_raw)) }}
  {{- if eq (include "base.isFromYamlError" $_input) "true" }}
    {{- fail (printf "[gateway-api.definitions.backendRef] ref: %s" $_input.Error) }}
  {{- end }}
  {{- $ref := $_input.ref }}
  {{- if kindIs "string" $ref }}
    {{- $value := include "base.string.normalize" $_raw | trim }}
    {{- $pattern := $patterns.BACKEND_REF }}
    {{- if not (mustRegexMatch $pattern $value) }}
      {{- fail (printf "[gateway-api.definitions.backendRef] ref: invalid BackendRef %q. Expected name[@namespace][:port][#weight][/kind][/group], port 1..65535, weight 0..1000000" $value) }}
    {{- end }}
    {{- $ref = dict }}
    {{- range $_i, $_key := list "name" "namespace" "port" "weight" "kind" }}
      {{- $_capture := mustRegexReplaceAll $pattern $value (printf "$%d" (add1 $_i)) | trim }}
      {{- if ne $_capture "" }}
        {{- $_ := set $ref $_key $_capture }}
      {{- end }}
    {{- end }}
    {{- if mustRegexReplaceAll $pattern $value "$6" | trim }}
      {{- $_ := set $ref "group" (mustRegexReplaceAll $pattern $value "$7" | trim) }}

    {{- else if hasSuffix "/" $value }}
      {{- fail "[gateway-api.definitions.backendRef] kind: missing kind after slash" }}
    {{- end }}

  {{- else if not (kindIs "map" $ref) }}
    {{- fail "[gateway-api.definitions.backendRef] ref: expected object or string" }}
  {{- end }}

  {{- /* group（Group，可选）: 显式空字符串指向核心 API 组。 */ -}}
  {{- $_group := include "base.get" (list $ref "group") }}
  {{- $group := include "base.string.normalize" $_group | trim | lower }}
  {{- if $_group }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.backendRef] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. foo.example.com" }}
    {{- end }}
  {{- end }}
  {{- if or $_group (and (kindIs "string" $ref.group) (eq $ref.group "")) }}
    {{- include "base.field" (list "group" (quote $group) "base.rawString") }}
  {{- end }}

  {{- /* kind（Kind，可选）: 被引用的资源类型。 */ -}}
  {{- $_kind := include "base.get" (list $ref "kind") }}
  {{- $kind := include "base.string.normalize" $_kind | trim }}
  {{- if or $_kind (hasKey $ref "kind") }}
    {{- if not (mustRegexMatch $patterns.KIND $kind) }}
      {{- fail "[gateway-api.definitions.backendRef] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. Service" }}
    {{- end }}
    {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}
  {{- end }}

  {{- /* name（ObjectName，必填）: 被引用的资源名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list $ref "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
    {{- fail "[gateway-api.definitions.backendRef] name: expected 1 to 253 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* namespace（Namespace，可选）: 被引用的资源所在命名空间。 */ -}}
  {{- $_namespace := include "base.get" (list $ref "namespace") }}
  {{- if or $_namespace (hasKey $ref "namespace") }}
    {{- $namespace := include "base.string.normalize" $_namespace | trim | lower }}
    {{- if not (mustRegexMatch $patterns.NAMESPACE $namespace) }}
      {{- fail "[gateway-api.definitions.backendRef] namespace: expected a single DNS label of 1 to 63 characters, e.g. apps" }}
    {{- end }}
    {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
  {{- end }}

  {{- /* port（PortNumber，Service 必填）: 后端服务端口。 */ -}}
  {{- $service := and (eq $group "") (eq (default "Service" $kind) "Service") }}
  {{- $port := include "base.scalar.int" (include "base.get" (list $ref "port" (dict "allowEmpty" false "required" $service))) }}
  {{- if ne $port "" }}
    {{- if not (mustRegexMatch $patterns.PORT $port) }}
      {{- fail "[gateway-api.definitions.backendRef] port: expected 1 to 65535" }}
    {{- end }}
    {{- include "base.field" (list "port" $port "base.int") }}
  {{- end }}

  {{- /* weight（integer，可选）: 后端相对权重，保留显式零值。 */ -}}
  {{- $weight := include "base.scalar.int" (include "base.get" (list $ref "weight" (dict "allowEmpty" false))) }}
  {{- if ne $weight "" }}
    {{- if not (mustRegexMatch $patterns.WEIGHT $weight) }}
      {{- fail "[gateway-api.definitions.backendRef] weight: expected 0 to 1000000" }}
    {{- end }}
    {{- include "base.field" (list "weight" $weight "base.int") }}
  {{- end }}
{{- end }}
