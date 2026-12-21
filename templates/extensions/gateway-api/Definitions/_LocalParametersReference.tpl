{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 LocalParametersReference。

  行为 (按 API 字段顺序):
    - group (Group，必填): 允许显式空字符串或 DNS 子域名，如 gateway.networking.k8s.io；非空值转小写输出。
    - kind (Kind，必填): 保留类型拼写，如 ConfigMap。
    - name (string，必填): 1～253 字符，保留原拼写。

  边界: 只接收 LocalParametersReference 对象 map，不接受字符串简写；字段缺失、为 null 或取值非法时中断。
  入参: LocalParametersReference 对象 map，包含必填 group、kind 与 name。
  返回值: 不含父键的 LocalParametersReference YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.localParametersReference" (dict "group" "" "kind" "ConfigMap" "name" "params") }}
*/ -}}
{{- define "gateway-api.definitions.localParametersReference" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}

  {{- /* group（Group，必填）: 显式空字符串指向核心 API 组；非空值按 DNS 子域名校验并转小写。 */ -}}
  {{- $_groupDirect := or (and (hasKey . "group") (ne (kindOf (get . "group")) "invalid")) (and (hasKey . "groupAlias") (ne (kindOf (get . "groupAlias")) "invalid")) }}
  {{- $_groupRaw := include "base.get" (list . "group" (dict "required" (not $_groupDirect))) }}
  {{- $group := include "base.string.normalize" $_groupRaw | trim | lower }}
  {{- if $_groupRaw }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.localParametersReference] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. gateway.networking.k8s.io" }}
    {{- end }}
  {{- end }}
  {{- include "base.field" (list "group" (quote $group) "base.rawString") }}

  {{- /* kind（Kind，必填）: 被引用的资源类型。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind" (dict "required" true))) | trim }}
  {{- if not (mustRegexMatch $patterns.KIND $kind) }}
    {{- fail "[gateway-api.definitions.localParametersReference] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. ConfigMap" }}
  {{- end }}
  {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}

  {{- /* name（string，必填）: 被引用的资源名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
    {{- fail "[gateway-api.definitions.localParametersReference] name: expected 1 to 253 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}
{{- end }}
