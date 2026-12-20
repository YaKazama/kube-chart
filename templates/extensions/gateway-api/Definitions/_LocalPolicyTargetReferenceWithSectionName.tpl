{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 LocalPolicyTargetReferenceWithSectionName。

  行为 (按 API 字段顺序):
    - group (Group，必填): 允许显式空字符串或 DNS 子域名，如 gateway.networking.k8s.io；非空值转小写输出。
    - kind (Kind，必填): 保留类型拼写，如 Service。
    - name (ObjectName，必填): 1～253 字符，保留原拼写。
    - sectionName (SectionName，可选): 1～253 字符的 DNS 子域名，如 https 或 https.example.com；非空值转小写输出。

  边界: 只接收已归一化的 LocalPolicyTargetReferenceWithSectionName 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.localPolicyTargetReferenceWithSectionName.normalize 归一化；字段缺失、为 null 或取值非法时中断。
  入参: LocalPolicyTargetReferenceWithSectionName 对象 map，包含必填 group、kind、name 与可选 sectionName。
  返回值: 不含列表标记的 LocalPolicyTargetReferenceWithSectionName YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.localPolicyTargetReferenceWithSectionName" (dict "group" "" "kind" "Service" "name" "backend" "sectionName" "https") }}
*/ -}}
{{- define "gateway-api.definitions.localPolicyTargetReferenceWithSectionName" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}
  {{- $ref := . }}

  {{- /* group（Group，必填）: 显式空字符串指向核心 API 组；非空值按 DNS 子域名校验并转小写。 */ -}}
  {{- $_groupDirect := or (and (hasKey $ref "group") (ne (kindOf (get $ref "group")) "invalid")) (and (hasKey $ref "groupAlias") (ne (kindOf (get $ref "groupAlias")) "invalid")) }}
  {{- $_group := include "base.get" (list $ref "group" (dict "required" (not $_groupDirect))) }}
  {{- $group := include "base.string.normalize" $_group | trim | lower }}
  {{- if $_group }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.localPolicyTargetReferenceWithSectionName] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. gateway.networking.k8s.io" }}
    {{- end }}
  {{- end }}
  {{- include "base.field" (list "group" (quote $group) "base.rawString") }}

  {{- /* kind（Kind，必填）: 被引用的资源类型。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list $ref "kind" (dict "required" true))) | trim }}
  {{- if not (mustRegexMatch $patterns.KIND $kind) }}
    {{- fail "[gateway-api.definitions.localPolicyTargetReferenceWithSectionName] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. Service" }}
  {{- end }}
  {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}

  {{- /* name（ObjectName，必填）: 被引用的资源名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list $ref "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
    {{- fail "[gateway-api.definitions.localPolicyTargetReferenceWithSectionName] name: expected 1 to 253 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* sectionName（SectionName，可选）: 目标资源中的分区名称。 */ -}}
  {{- $_section := include "base.get" (list $ref "sectionName") }}
  {{- if or $_section (hasKey $ref "sectionName") }}
    {{- $section := include "base.string.normalize" $_section | trim | lower }}
    {{- if or (gt (len $section) 253) (not (mustRegexMatch $patterns.SECTION_NAME $section)) }}
      {{- fail "[gateway-api.definitions.localPolicyTargetReferenceWithSectionName] sectionName: expected a DNS subdomain of 1 to 253 characters, e.g. https or https.example.com" }}
    {{- end }}
    {{- include "base.field" (list "sectionName" (quote $section) "base.rawString") }}
  {{- end }}
{{- end }}


{{- /*
  把 LocalPolicyTargetReferenceWithSectionName 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.BACKEND_TLS_POLICY.TARGET_REF 全量匹配 <name>[#sectionName]/<kind>/<group>，依次捕获 name、可选 sectionName、kind 与 group。
    - 省略 sectionName 时不写入该字段；group 段为空时保留显式空字符串 group。
    - 不校验名称长度、kind、group 与 sectionName 格式，由 gateway-api.definitions.localPolicyTargetReferenceWithSectionName 负责。

  边界: 只解析已解码的字符串简写；格式不匹配、缺少 kind 或缺少 group 尾段时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。

  返回值: LocalPolicyTargetReferenceWithSectionName 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.localPolicyTargetReferenceWithSectionName.normalize" (dict "key" "targetRefs[0]" "value" "backend#https/Service/") }}
*/ -}}
{{- define "gateway-api.definitions.localPolicyTargetReferenceWithSectionName.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.BACKEND_TLS_POLICY.TARGET_REF }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.localPolicyTargetReferenceWithSectionName] %s: invalid LocalPolicyTargetReferenceWithSectionName %q. Expected <name>[#sectionName]/<kind>/<group>" $key $value) }}
  {{- end }}
  {{- $ref := dict
        "group" (mustRegexReplaceAll $pattern $value "$4" | trim)
        "kind" (mustRegexReplaceAll $pattern $value "$3" | trim)
        "name" (mustRegexReplaceAll $pattern $value "$1" | trim) }}
  {{- $_section := mustRegexReplaceAll $pattern $value "$2" | trim }}
  {{- if $_section }}
    {{- $_ := set $ref "sectionName" $_section }}
  {{- end }}
  {{- toYaml $ref }}
{{- end }}
