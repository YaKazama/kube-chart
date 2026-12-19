{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 ReferenceGrantTo。

  行为 (按 API 字段顺序):
    - group (Group，必填): 允许显式空字符串或 DNS 子域名，如 gateway.networking.k8s.io；非空值转小写输出。
    - kind (Kind，必填): 保留类型拼写，如 Service。
    - name (ObjectName，可选): 1～253 字符，保留原拼写；缺失或 null 时省略。

  边界: 只接收已归一化的 ReferenceGrantTo 对象 map，不接受字符串简写；字段缺失、为 null 或取值非法时中断。
  入参: ReferenceGrantTo 对象 map，包含必填 group、kind 与可选 name。
  返回值: 不含列表标记的 ReferenceGrantTo YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.referenceGrantTo" (dict "group" "gateway.networking.k8s.io" "kind" "Service" "name" "api") }}
*/ -}}
{{- define "gateway-api.definitions.referenceGrantTo" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}
  {{- $ref := . }}

  {{- /* group（Group，必填）: 显式空字符串或 DNS 子域名；非空值转小写。 */ -}}
  {{- $_groupDirect := or (and (hasKey $ref "group") (ne (kindOf (get $ref "group")) "invalid")) (and (hasKey $ref "groupAlias") (ne (kindOf (get $ref "groupAlias")) "invalid")) }}
  {{- $_group := include "base.get" (list $ref "group" (dict "required" (not $_groupDirect))) }}
  {{- $group := include "base.string.normalize" $_group | trim | lower }}
  {{- if $_group }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.referenceGrantTo] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. foo.example.com" }}
    {{- end }}
  {{- end }}
  {{- include "base.field" (list "group" (quote $group) "base.rawString") }}

  {{- /* kind（Kind，必填）: 被引用的资源类型。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list $ref "kind" (dict "required" true))) | trim }}
  {{- if not (mustRegexMatch $patterns.KIND $kind) }}
    {{- fail "[gateway-api.definitions.referenceGrantTo] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. Service" }}
  {{- end }}
  {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}

  {{- /* name（ObjectName，可选）: 被引用的资源名称；缺失或 null 时省略。 */ -}}
  {{- $_nameDirect := or (and (hasKey $ref "name") (ne (kindOf (get $ref "name")) "invalid")) (and (hasKey $ref "nameAlias") (ne (kindOf (get $ref "nameAlias")) "invalid")) }}
  {{- if $_nameDirect }}
    {{- $name := include "base.string.normalize" (include "base.get" (list $ref "name" (dict "required" true))) | trim }}
    {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
      {{- fail "[gateway-api.definitions.referenceGrantTo] name: expected 1 to 253 characters" }}
    {{- end }}
    {{- include "base.field" (list "name" (quote $name) "base.rawString") }}
  {{- end }}
{{- end }}
