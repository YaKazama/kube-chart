{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 ParentReference。

  行为 (按 API 字段顺序):
    - group (Group，可选): 允许显式空组或 DNS 子域名，如 gateway.networking.k8s.io。
    - kind (Kind，可选): 保留类型拼写，如 Gateway 或 Service。
    - namespace (Namespace，可选): 单个 DNS 标签，如 infra。
    - name (ObjectName，必填): 标识父资源。
    - sectionName (SectionName，可选): 允许单个标签或点分标签，如 dns-udp、dns.example.com。
    - port (PortNumber，可选): 父资源端口范围为 1～65535。

  边界: 只接收已归一化的 ParentReference 对象 map，不接受字符串简写或 ref 包装键；字符串简写由 gateway-api.definitions.parentReference.normalize 归一化；字段类型或取值非法时中断。
  入参: ParentReference 对象 map，包含可选的 group、kind、namespace、sectionName、port 与必填 name。
  返回值: 不含列表标记的 ParentReference YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.parentReference" (dict "name" "edge" "namespace" "infra" "port" 53 "sectionName" "dns") }}
*/ -}}
{{- define "gateway-api.definitions.parentReference" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}

  {{- /* group（Group，可选）: 显式空字符串指向核心 API 组。 */ -}}
  {{- $_group := include "base.get" (list . "group") }}
  {{- $group := include "base.string.normalize" $_group | trim | lower }}
  {{- if $_group }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.parentReference] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. foo.example.com" }}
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
      {{- fail "[gateway-api.definitions.parentReference] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. Service" }}
    {{- end }}
    {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}
  {{- end }}

  {{- /* namespace（Namespace，可选）: 被引用的资源所在命名空间。 */ -}}
  {{- $_namespace := include "base.get" (list . "namespace") }}
  {{- if or $_namespace (hasKey . "namespace") }}
    {{- $namespace := include "base.string.normalize" $_namespace | trim | lower }}
    {{- if not (mustRegexMatch $patterns.NAMESPACE $namespace) }}
      {{- fail "[gateway-api.definitions.parentReference] namespace: expected a single DNS label of 1 to 63 characters, e.g. apps" }}
    {{- end }}
    {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
  {{- end }}

  {{- /* name（ObjectName，必填）: 被引用的资源名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
    {{- fail "[gateway-api.definitions.parentReference] name: expected 1 to 253 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* sectionName（SectionName，可选）: 父资源中的目标分区。 */ -}}
  {{- $_section := include "base.get" (list . "sectionName") }}
  {{- if or $_section (hasKey . "sectionName") }}
    {{- $section := include "base.string.normalize" $_section | trim | lower }}
    {{- if or (gt (len $section) 253) (not (mustRegexMatch $patterns.SECTION_NAME $section)) }}
      {{- fail "[gateway-api.definitions.parentReference] sectionName: expected a DNS subdomain of 1 to 253 characters, e.g. dns-udp or dns.example.com" }}
    {{- end }}
    {{- include "base.field" (list "sectionName" (quote $section) "base.rawString") }}
  {{- end }}

  {{- /* port（PortNumber，可选）: 父资源上选择的端口。 */ -}}
  {{- $port := include "base.scalar.int" (include "base.get" (list . "port" (dict "allowEmpty" false))) }}
  {{- if ne $port "" }}
    {{- include "base.field" (list "port" (include "base.port" $port) "base.int") }}
  {{- end }}
{{- end }}


{{- /*
  把 ParentReference 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.PARENT_REFERENCE 全量匹配 <name>[@namespace][:port][#sectionName][/kind][/group]，捕获 name、namespace、port、sectionName、kind 与可选分隔符后的 group。
    - 仅保留非空捕获字段；/Kind/ 与 // 保留显式空组字段 group: ""。
    - 不校验端口范围、名称长度与字段格式；这些由 gateway-api.definitions.parentReference 负责。

  边界: 只解析已解码的字符串简写；格式不匹配或 / 后缺少 kind 时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。

  返回值: ParentReference 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.parentReference.normalize" (dict "key" "parentRefs[0]" "value" "edge@infra:53#dns") }}
*/ -}}
{{- define "gateway-api.definitions.parentReference.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.PARENT_REFERENCE }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.parentReference] %s: invalid ParentReference %q. Expected name[@namespace][:port][#sectionName][/kind][/group], port 1..65535" $key $value) }}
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
  {{- $_sectionName := mustRegexReplaceAll $pattern $value "$4" | trim }}
  {{- if $_sectionName }}
    {{- $_ := set $ref "sectionName" $_sectionName }}
  {{- end }}
  {{- $_kind := mustRegexReplaceAll $pattern $value "$5" | trim }}
  {{- if $_kind }}
    {{- $_ := set $ref "kind" $_kind }}
  {{- end }}
  {{- $_slash := mustRegexReplaceAll $pattern $value "$6" | trim }}
  {{- if $_slash }}
    {{- $_ := set $ref "group" (mustRegexReplaceAll $pattern $value "$7" | trim) }}
  {{- else if hasSuffix "/" $value }}
    {{- fail (printf "[gateway-api.definitions.parentReference] %s: kind: missing kind after slash" $key) }}
  {{- end }}
  {{- toYaml $ref }}
{{- end }}
