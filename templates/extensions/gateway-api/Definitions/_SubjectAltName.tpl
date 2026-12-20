{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 SubjectAltName。

  行为 (按 API 字段顺序):
    - type (SubjectAltNameType，必填): 只接受 Hostname 与 URI，输入不区分大小写并归一化为官方值。
    - hostname (Hostname，条件必填): type 为 Hostname 时必填，按 Hostname 格式校验并最多 253 字符；其他类型忽略且不输出。
    - uri (AbsoluteURI，条件必填): type 为 URI 时必填，按 AbsoluteURI 格式校验并最多 253 字符；其他类型忽略且不输出。

  边界: 只接收已归一化的 SubjectAltName 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.subjectAltName.normalize 归一化；字段缺失、枚举非法、条件必填缺失或取值非法时中断。
  入参: SubjectAltName 对象 map，包含必填 type 与按 type 条件必填的 hostname 或 uri。
  返回值: 不含列表标记的 SubjectAltName YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.subjectAltName" (dict "type" "Hostname" "hostname" "api.example.com") }}
*/ -}}
{{- define "gateway-api.definitions.subjectAltName" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $patterns := $const.GATEWAY }}
  {{- $alt := . }}

  {{- /* type（SubjectAltNameType，必填）: 指定 Subject Alternative Name 的格式。 */ -}}
  {{- $allowed := list "Hostname" "URI" }}
  {{- $type := include "base.string.enum" (list (include "base.string.normalize" (include "base.get" (list $alt "type" (dict "required" true))) | trim) $allowed) }}
  {{- include "base.field" (list "type" $type "base.string" $allowed) }}

  {{- /* hostname（Hostname，条件必填）: type 为 Hostname 时必填；其他类型不输出。 */ -}}
  {{- if eq $type "Hostname" }}
    {{- $hostname := include "base.string.normalize" (include "base.get" (list $alt "hostname" (dict "required" true))) | trim }}
    {{- if or (not $hostname) (gt (len $hostname) 253) (not (mustRegexMatch $patterns.HOSTNAME $hostname)) (mustRegexMatch $const.NET.IPV4 $hostname) }}
      {{- fail "[gateway-api.definitions.subjectAltName] hostname: expected a hostname up to 253 characters without IP addresses when type is Hostname, e.g. api.example.com or *.example.com" }}
    {{- end }}
    {{- include "base.field" (list "hostname" (quote $hostname) "base.rawString") }}

  {{- /* uri（AbsoluteURI，条件必填）: type 为 URI 时必填；其他类型不输出。 */ -}}
  {{- else }}
    {{- $uri := include "base.string.normalize" (include "base.get" (list $alt "uri" (dict "required" true))) | trim }}
    {{- if or (not $uri) (gt (len $uri) 253) (not (mustRegexMatch $patterns.BACKEND_TLS_POLICY.ABSOLUTE_URI $uri)) }}
      {{- fail "[gateway-api.definitions.subjectAltName] uri: expected an absolute URI up to 253 characters when type is URI, e.g. spiffe://example.com/ns/default/sa/api" }}
    {{- end }}
    {{- include "base.field" (list "uri" (quote $uri) "base.rawString") }}
  {{- end }}
{{- end }}


{{- /*
  把 SubjectAltName 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.BACKEND_TLS_POLICY.SUBJECT_ALT_NAME 全量匹配 <type>:<hostname|uri>，按首个冒号捕获 type 与值。
    - type 为 Hostname（不区分大小写）时把值写入 hostname；type 为 URI（不区分大小写）时把值写入 uri；其他 type 只保留 type，由 gateway-api.definitions.subjectAltName 拒绝。
    - 不校验 type 枚举与值格式，由 gateway-api.definitions.subjectAltName 负责。

  边界: 只解析已解码的字符串简写；格式不匹配时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。

  返回值: SubjectAltName 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.subjectAltName.normalize" (dict "key" "subjectAltNames[0]" "value" "Hostname:api.example.com") }}
*/ -}}
{{- define "gateway-api.definitions.subjectAltName.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.BACKEND_TLS_POLICY.SUBJECT_ALT_NAME }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.subjectAltName] %s: invalid SubjectAltName %q. Expected <type>:<hostname|uri>" $key $value) }}
  {{- end }}
  {{- $_type := mustRegexReplaceAll $pattern $value "$1" | trim }}
  {{- $_value := mustRegexReplaceAll $pattern $value "$2" | trim }}
  {{- $alt := dict "type" $_type }}
  {{- if eq (lower $_type) "hostname" }}
    {{- $_ := set $alt "hostname" $_value }}
  {{- else if eq (lower $_type) "uri" }}
    {{- $_ := set $alt "uri" $_value }}
  {{- end }}
  {{- toYaml $alt }}
{{- end }}
