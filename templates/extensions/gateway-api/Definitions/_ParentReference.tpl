{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 ParentReference。

  行为 (按 API 字段顺序):
    - group (Group，可选): 允许显式空组或 DNS 子域名，如 gateway.networking.k8s.io。
    - kind (Kind，可选): 保留类型拼写，如 Gateway 或 Service。
    - namespace (Namespace，可选): 单个 DNS 标签，如 infra。
    - name (ObjectName，必填): 标识父资源。
    - sectionName (SectionName，可选): 允许单个标签或点分标签，如 dns-udp、dns.example.com。
    - port (PortNumber，可选): 父资源端口范围为 1～65535。

  边界: 引用格式、字段类型或取值非法时中断。
  入参: 局部 map，ref 为对象或字符串简写，_rkind 为顶层资源身份。
  返回值: 不含列表标记的 ParentReference YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.parentReference" (dict "ref" "edge@infra:53#dns" "_rkind" "UDPRoute") }}
*/ -}}
{{- define "gateway-api.definitions.parentReference" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}
  {{- $_raw := include "base.get" (list . "ref" (dict "required" true)) }}
  {{- $_input := fromYaml (printf "ref:%s" (nindent 2 $_raw)) }}
  {{- if eq (include "base.isFromYamlError" $_input) "true" }}
    {{- fail (printf "[gateway-api.definitions.parentReference] ref: %s" $_input.Error) }}
  {{- end }}
  {{- $ref := $_input.ref }}
  {{- if kindIs "string" $ref }}
    {{- $value := include "base.string.normalize" $_raw | trim }}
    {{- $pattern := $patterns.PARENT_REFERENCE }}
    {{- if not (mustRegexMatch $pattern $value) }}
      {{- fail (printf "[gateway-api.definitions.parentReference] ref: invalid ParentReference %q. Expected name[@namespace][:port][#sectionName][/kind][/group], port 1..65535" $value) }}
    {{- end }}
    {{- $ref = dict }}
    {{- range $_i, $_key := list "name" "namespace" "port" "sectionName" "kind" }}
      {{- $_capture := mustRegexReplaceAll $pattern $value (printf "$%d" (add1 $_i)) | trim }}
      {{- if ne $_capture "" }}
        {{- $_ := set $ref $_key $_capture }}
      {{- end }}
    {{- end }}
    {{- if mustRegexReplaceAll $pattern $value "$6" | trim }}
      {{- $_ := set $ref "group" (mustRegexReplaceAll $pattern $value "$7" | trim) }}

    {{- else if hasSuffix "/" $value }}
      {{- fail "[gateway-api.definitions.parentReference] kind: missing kind after slash" }}
    {{- end }}

  {{- else if not (kindIs "map" $ref) }}
    {{- fail "[gateway-api.definitions.parentReference] ref: expected object or string" }}
  {{- end }}

  {{- /* group（Group，可选）: 显式空字符串指向核心 API 组。 */ -}}
  {{- $_group := include "base.get" (list $ref "group") }}
  {{- $group := include "base.string.normalize" $_group | trim | lower }}
  {{- if $_group }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.parentReference] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. foo.example.com" }}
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
      {{- fail "[gateway-api.definitions.parentReference] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. Service" }}
    {{- end }}
    {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}
  {{- end }}

  {{- /* namespace（Namespace，可选）: 被引用的资源所在命名空间。 */ -}}
  {{- $_namespace := include "base.get" (list $ref "namespace") }}
  {{- if or $_namespace (hasKey $ref "namespace") }}
    {{- $namespace := include "base.string.normalize" $_namespace | trim | lower }}
    {{- if not (mustRegexMatch $patterns.NAMESPACE $namespace) }}
      {{- fail "[gateway-api.definitions.parentReference] namespace: expected a single DNS label of 1 to 63 characters, e.g. apps" }}
    {{- end }}
    {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
  {{- end }}

  {{- /* name（ObjectName，必填）: 被引用的资源名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list $ref "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
    {{- fail "[gateway-api.definitions.parentReference] name: expected 1 to 253 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* sectionName（SectionName，可选）: 父资源中的目标分区。 */ -}}
  {{- $_section := include "base.get" (list $ref "sectionName") }}
  {{- if or $_section (hasKey $ref "sectionName") }}
    {{- $section := include "base.string.normalize" $_section | trim | lower }}
    {{- if or (gt (len $section) 253) (not (mustRegexMatch $patterns.SECTION_NAME $section)) }}
      {{- fail "[gateway-api.definitions.parentReference] sectionName: expected a DNS subdomain of 1 to 253 characters, e.g. dns-udp or dns.example.com" }}
    {{- end }}
    {{- include "base.field" (list "sectionName" (quote $section) "base.rawString") }}
  {{- end }}

  {{- /* port（PortNumber，可选）: 父资源上选择的端口。 */ -}}
  {{- $port := include "base.scalar.int" (include "base.get" (list $ref "port" (dict "allowEmpty" false))) }}
  {{- if ne $port "" }}
    {{- if not (mustRegexMatch $patterns.PORT $port) }}
      {{- fail "[gateway-api.definitions.parentReference] port: expected 1 to 65535" }}
    {{- end }}
    {{- include "base.field" (list "port" $port "base.int") }}
  {{- end }}
{{- end }}
