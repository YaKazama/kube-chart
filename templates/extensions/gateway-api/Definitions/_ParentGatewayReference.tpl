{{- /*
  渲染 gateway.networking.k8s.io/v1 的 ParentGatewayReference 字段片段。

  行为 (按 API 字段顺序):
    - group (Group，可选): 省略或 null 时不输出；显式空字符串输出为空字符串；非空值去除首尾空白并转为小写，为最长 253 字符的 DNS 子域，API 默认 gateway.networking.k8s.io。
    - kind (Kind，可选): 省略或 null 时不输出；提供时去除首尾空白并保留原拼写，为 1～63 字符且以字母开头、只含字母、数字和连字符，API 默认 Gateway。
    - name (ObjectName，必填): 去除首尾空白并保留原拼写，为 1～253 字符。
    - namespace (Namespace，可选): 省略或 null 时不输出；提供时去除首尾空白并转为小写，为 1～63 字符的单个 DNS 标签。

  边界: 只接收已归一化的 ParentGatewayReference 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.parentGatewayReference.normalize 归一化；字段类型、长度或格式非法时中断；忽略未定义字段，不输出 sectionName 与 port。
  入参: ParentGatewayReference 对象 map，包含必填 name 与可选 group、kind、namespace。
  返回值: 不含父键的 ParentGatewayReference YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.parentGatewayReference" (dict "name" "edge" "namespace" "infra") }}
*/ -}}
{{- define "gateway-api.definitions.parentGatewayReference" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}

  {{- /* group（Group，可选）: 允许显式空字符串或 DNS 子域；省略或 null 时不输出，API 默认 gateway.networking.k8s.io。 */ -}}
  {{- $_groupRaw := include "base.get" (list . "group") }}
  {{- $group := include "base.string.normalize" $_groupRaw | trim | lower }}
  {{- if $_groupRaw }}
    {{- if or (gt (len (splitList "" $group)) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.parentGatewayReference] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. gateway.networking.k8s.io" }}
    {{- end }}
  {{- end }}
  {{- $_groupEmptyProvided := or (and (hasKey . "group") (kindIs "string" (get . "group")) (eq (get . "group") "")) (and (hasKey . "groupAlias") (kindIs "string" (get . "groupAlias")) (eq (get . "groupAlias") "")) }}
  {{- if or $_groupRaw $_groupEmptyProvided }}
    {{- include "base.field" (list "group" (quote $group) "base.rawString") }}
  {{- end }}

  {{- /* kind（Kind，可选）: 被引用的资源类型；省略或 null 时不输出，API 默认 Gateway。 */ -}}
  {{- $_kindProvided := or (and (hasKey . "kind") (ne (kindOf (get . "kind")) "invalid")) (and (hasKey . "kindAlias") (ne (kindOf (get . "kindAlias")) "invalid")) }}
  {{- if $_kindProvided }}
    {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind")) | trim }}
    {{- if not (mustRegexMatch $patterns.KIND $kind) }}
      {{- fail "[gateway-api.definitions.parentGatewayReference] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. Gateway" }}
    {{- end }}
    {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}
  {{- end }}

  {{- /* name（ObjectName，必填）: 被引用的 Gateway 名称，1～253 字符并保留原拼写。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
    {{- fail "[gateway-api.definitions.parentGatewayReference] name: expected 1 to 253 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* namespace（Namespace，可选）: 被引用资源所在命名空间，1～63 字符的单个 DNS 标签；省略或 null 时不输出。 */ -}}
  {{- $_namespaceProvided := or (and (hasKey . "namespace") (ne (kindOf (get . "namespace")) "invalid")) (and (hasKey . "namespaceAlias") (ne (kindOf (get . "namespaceAlias")) "invalid")) }}
  {{- if $_namespaceProvided }}
    {{- $namespace := include "base.string.normalize" (include "base.get" (list . "namespace")) | trim | lower }}
    {{- if or (not $namespace) (gt (len (splitList "" $namespace)) 63) (not (mustRegexMatch $patterns.NAMESPACE $namespace)) }}
      {{- fail "[gateway-api.definitions.parentGatewayReference] namespace: expected a single DNS label of 1 to 63 characters, e.g. infra" }}
    {{- end }}
    {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
  {{- end }}
{{- end }}


{{- /*
  把 ParentGatewayReference 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.PARENT_REFERENCE 全量匹配 <name>[@namespace][/kind][/group]，捕获 name、namespace、kind、组分隔符与 group；拒绝 port 与 sectionName 段。
    - 仅保留非空捕获字段；/Kind/ 与 // 保留显式空组字段 group: ""。
    - 不校验名称长度与字段格式；这些由 gateway-api.definitions.parentGatewayReference 负责。

  边界: 只解析已解码的字符串简写；格式不匹配、包含 port 或 sectionName 段、或 / 后缺少 kind 时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。

  返回值: ParentGatewayReference 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.parentGatewayReference.normalize" (dict "key" "parentRef" "value" "edge@infra/Gateway/gateway.networking.k8s.io") }}
*/ -}}
{{- define "gateway-api.definitions.parentGatewayReference.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.PARENT_REFERENCE }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.parentGatewayReference] %s: invalid ParentGatewayReference %q. Expected name[@namespace][/kind][/group]" $key $value) }}
  {{- end }}
  {{- $_port := mustRegexReplaceAll $pattern $value "$3" | trim }}
  {{- $_sectionName := mustRegexReplaceAll $pattern $value "$4" | trim }}
  {{- if or $_port $_sectionName }}
    {{- fail (printf "[gateway-api.definitions.parentGatewayReference] %s: port and sectionName are not supported, expected name[@namespace][/kind][/group], got %q" $key $value) }}
  {{- end }}
  {{- $ref := dict
        "name" (mustRegexReplaceAll $pattern $value "$1" | trim) }}
  {{- $_namespace := mustRegexReplaceAll $pattern $value "$2" | trim }}
  {{- if $_namespace }}
    {{- $_ := set $ref "namespace" $_namespace }}
  {{- end }}
  {{- $_kind := mustRegexReplaceAll $pattern $value "$5" | trim }}
  {{- if $_kind }}
    {{- $_ := set $ref "kind" $_kind }}
  {{- end }}
  {{- $_slash := mustRegexReplaceAll $pattern $value "$6" | trim }}
  {{- if $_slash }}
    {{- $_ := set $ref "group" (mustRegexReplaceAll $pattern $value "$7" | trim) }}
  {{- else if hasSuffix "/" $value }}
    {{- fail (printf "[gateway-api.definitions.parentGatewayReference] %s: kind: missing kind after slash" $key) }}
  {{- end }}
  {{- toYaml $ref }}
{{- end }}
