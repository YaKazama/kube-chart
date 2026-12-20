{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 LocalObjectReference。

  行为 (按 API 字段顺序):
    - group (Group，必填): 允许显式空字符串或 DNS 子域名，如 gateway.networking.k8s.io；非空值转小写输出。
    - kind (Kind，必填): 保留类型拼写，如 ConfigMap。
    - name (ObjectName，必填): 1～253 字符，保留原拼写。

  边界: 只接收已归一化的 LocalObjectReference 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.localObjectReference.normalize 归一化；字段缺失、为 null 或取值非法时中断。
  入参: LocalObjectReference 对象 map，包含必填 group、kind 与 name。
  返回值: 不含列表标记的 LocalObjectReference YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.localObjectReference" (dict "group" "" "kind" "ConfigMap" "name" "ca") }}
*/ -}}
{{- define "gateway-api.definitions.localObjectReference" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}
  {{- $ref := . }}

  {{- /* group（Group，必填）: 显式空字符串指向核心 API 组；非空值按 DNS 子域名校验并转小写。 */ -}}
  {{- $_groupDirect := or (and (hasKey $ref "group") (ne (kindOf (get $ref "group")) "invalid")) (and (hasKey $ref "groupAlias") (ne (kindOf (get $ref "groupAlias")) "invalid")) }}
  {{- $_group := include "base.get" (list $ref "group" (dict "required" (not $_groupDirect))) }}
  {{- $group := include "base.string.normalize" $_group | trim | lower }}
  {{- if $_group }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.localObjectReference] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. gateway.networking.k8s.io" }}
    {{- end }}
  {{- end }}
  {{- include "base.field" (list "group" (quote $group) "base.rawString") }}

  {{- /* kind（Kind，必填）: 被引用的资源类型。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list $ref "kind" (dict "required" true))) | trim }}
  {{- if not (mustRegexMatch $patterns.KIND $kind) }}
    {{- fail "[gateway-api.definitions.localObjectReference] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. ConfigMap" }}
  {{- end }}
  {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}

  {{- /* name（ObjectName，必填）: 被引用的资源名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list $ref "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
    {{- fail "[gateway-api.definitions.localObjectReference] name: expected 1 to 253 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}
{{- end }}


{{- /*
  把 LocalObjectReference 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.BACKEND_TLS_POLICY.LOCAL_OBJECT_REFERENCE 全量匹配 <group>/<kind>/<name>，捕获 group、kind 与 name。
    - 空 group 保留为空字符串；不校验字段格式与名称长度，由 gateway-api.definitions.localObjectReference 负责。

  边界: 只解析已解码的字符串简写；格式不匹配时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。

  返回值: LocalObjectReference 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.localObjectReference.normalize" (dict "key" "caCertificateRefs[0]" "value" "/ConfigMap/ca") }}
*/ -}}
{{- define "gateway-api.definitions.localObjectReference.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.BACKEND_TLS_POLICY.LOCAL_OBJECT_REFERENCE }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.localObjectReference] %s: invalid LocalObjectReference %q. Expected <group>/<kind>/<name>" $key $value) }}
  {{- end }}
  {{- $ref := dict
        "group" (mustRegexReplaceAll $pattern $value "$1" | trim)
        "kind" (mustRegexReplaceAll $pattern $value "$2" | trim)
        "name" (mustRegexReplaceAll $pattern $value "$3" | trim) }}
  {{- toYaml $ref }}
{{- end }}
