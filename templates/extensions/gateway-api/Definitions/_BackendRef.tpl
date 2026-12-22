{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 BackendRef。

  行为 (按 API 字段顺序):
    - group (Group，可选): 允许显式空组或 DNS 子域名，如 foo.example.com。
    - kind (Kind，可选): 保留类型拼写，如 Service 或扩展类型 BackendPool。
    - name (ObjectName，必填): 标识后端。
    - namespace (Namespace，可选): 单个 DNS 标签，如 apps。
    - port (PortNumber，条件必填): 核心组 Service 必须指定 1～65535 的服务端口；group 为 gateway.networking.x-k8s.io 且 kind 为 XBackend 时不得设置。
    - weight (integer，可选): 相对权重范围为 0～1000000。

  边界: 只接收已归一化的 BackendRef 对象 map，不接受字符串简写或 ref 包装键；字符串简写由 gateway-api.definitions.backendRef.normalize 归一化；字段类型或取值非法、或 XBackend 引用设置 port 时中断。
  入参: BackendRef 对象 map，包含可选的 group、kind、namespace、port、weight 与必填 name。
  返回值: 不含列表标记的 BackendRef YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.backendRef" (dict "name" "dns" "namespace" "apps" "port" 53 "weight" 0) }}
*/ -}}
{{- define "gateway-api.definitions.backendRef" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}

  {{- /* group（Group，可选）: 显式空字符串指向核心 API 组。 */ -}}
  {{- $_group := include "base.get" (list . "group") }}
  {{- $group := include "base.string.normalize" $_group | trim | lower }}
  {{- if $_group }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.backendRef] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. foo.example.com" }}
    {{- end }}
  {{- end }}
  {{- if or $_group (and (kindIs "string" .group) (eq .group "")) }}
    {{- include "base.field" (list "group" (quote $group) "base.rawString") }}
  {{- end }}

  {{- /* kind（Kind，可选）: 被引用的资源类型。 */ -}}
  {{- $_kind := include "base.get" (list . "kind") }}
  {{- $kind := include "base.string.normalize" $_kind | trim }}
  {{- if or $_kind (hasKey . "kind") }}
    {{- if not (mustRegexMatch $patterns.KIND $kind) }}
      {{- fail "[gateway-api.definitions.backendRef] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. Service" }}
    {{- end }}
    {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}
  {{- end }}

  {{- /* name（ObjectName，必填）: 被引用的资源名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
    {{- fail "[gateway-api.definitions.backendRef] name: expected 1 to 253 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* namespace（Namespace，可选）: 被引用的资源所在命名空间。 */ -}}
  {{- $_namespace := include "base.get" (list . "namespace") }}
  {{- if or $_namespace (hasKey . "namespace") }}
    {{- $namespace := include "base.string.normalize" $_namespace | trim | lower }}
    {{- if not (mustRegexMatch $patterns.NAMESPACE $namespace) }}
      {{- fail "[gateway-api.definitions.backendRef] namespace: expected a single DNS label of 1 to 63 characters, e.g. apps" }}
    {{- end }}
    {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
  {{- end }}

  {{- /* port（PortNumber，Service 必填）: 后端服务端口；XBackend 引用禁止设置 port。 */ -}}
  {{- $service := and (eq $group "") (eq (default "Service" $kind) "Service") }}
  {{- $port := include "base.scalar.int" (include "base.get" (list . "port" (dict "allowEmpty" false "required" $service))) }}
  {{- if and (eq $group "gateway.networking.x-k8s.io") (eq $kind "XBackend") (ne $port "") }}
    {{- fail "[gateway-api.definitions.backendRef] port: must not be set for XBackend" }}
  {{- end }}
  {{- if ne $port "" }}
    {{- include "base.field" (list "port" (include "base.port" $port) "base.int") }}
  {{- end }}

  {{- /* weight（integer，可选）: 后端相对权重，保留显式零值。 */ -}}
  {{- $weight := include "base.scalar.int" (include "base.get" (list . "weight" (dict "allowEmpty" false))) }}
  {{- if ne $weight "" }}
    {{- include "base.field" (list "weight" (int (include "base.int.range" (list (int $weight) 0 1000000))) "base.int") }}
  {{- end }}
{{- end }}


{{- /*
  把 BackendRef 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.BACKEND_REF 全量匹配 <name>[@namespace][:port][#weight][/kind][/group]，捕获 name、namespace、port、weight、kind 与可选分隔符后的 group。
    - 仅保留非空捕获字段；/Kind/ 与 // 保留显式空组字段 group: ""。
    - 不校验端口范围、权重范围与字段格式；这些由 gateway-api.definitions.backendRef 负责。

  边界: 只解析已解码的字符串简写；格式不匹配或 / 后缺少 kind 时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。

  返回值: BackendRef 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.backendRef.normalize" (dict "key" "rules[0].backendRefs[0]" "value" "dns@apps:53#0") }}
*/ -}}
{{- define "gateway-api.definitions.backendRef.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.BACKEND_REF }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.backendRef] %s: invalid BackendRef %q. Expected name[@namespace][:port][#weight][/kind][/group], port 1..65535, weight 0..1000000" $key $value) }}
  {{- end }}
  {{- $ref := dict }}
  {{- $_name := mustRegexReplaceAll $pattern $value "$1" | trim }}
  {{- if $_name }}
    {{- $_ := set $ref "name" $_name }}
  {{- end }}
  {{- $_namespace := mustRegexReplaceAll $pattern $value "$2" | trim }}
  {{- if $_namespace }}
    {{- $_ := set $ref "namespace" $_namespace }}
  {{- end }}
  {{- $_port := mustRegexReplaceAll $pattern $value "$3" | trim }}
  {{- if $_port }}
    {{- $_ := set $ref "port" $_port }}
  {{- end }}
  {{- $_weight := mustRegexReplaceAll $pattern $value "$4" | trim }}
  {{- if $_weight }}
    {{- $_ := set $ref "weight" $_weight }}
  {{- end }}
  {{- $_kind := mustRegexReplaceAll $pattern $value "$5" | trim }}
  {{- if $_kind }}
    {{- $_ := set $ref "kind" $_kind }}
  {{- end }}
  {{- $_slash := mustRegexReplaceAll $pattern $value "$6" | trim }}
  {{- if $_slash }}
    {{- $_ := set $ref "group" (mustRegexReplaceAll $pattern $value "$7" | trim) }}
  {{- else if hasSuffix "/" $value }}
    {{- fail (printf "[gateway-api.definitions.backendRef] %s: kind: missing kind after slash" $key) }}
  {{- end }}
  {{- toYaml $ref }}
{{- end }}
