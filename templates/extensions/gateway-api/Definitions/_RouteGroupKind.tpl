{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 RouteGroupKind。

  行为 (按 API 字段顺序):
    - group (Group，可选): 允许显式空字符串或 DNS 子域名，最长 253 字符，非空值转小写输出；省略时不输出。
    - kind (Kind，必填): 保留类型拼写，1～63 字符。

  边界: 只接收 RouteGroupKind 对象 map，不接受字符串简写；字段缺失、为 null 或取值非法时中断。
  入参: RouteGroupKind 对象 map，包含必填 kind 与可选 group。
  返回值: 不含父键的 RouteGroupKind YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.routeGroupKind" (dict "group" "gateway.networking.k8s.io" "kind" "HTTPRoute") }}
*/ -}}
{{- define "gateway-api.definitions.routeGroupKind" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}

  {{- /* group（Group，可选）: 显式空字符串指向核心 API 组；省略时不输出，API 默认 gateway.networking.k8s.io。 */ -}}
  {{- $_groupRaw := include "base.get" (list . "group") }}
  {{- $group := include "base.string.normalize" $_groupRaw | trim | lower }}
  {{- if $_groupRaw }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.routeGroupKind] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. gateway.networking.k8s.io" }}
    {{- end }}
  {{- end }}
  {{- $_groupEmptyProvided := or (and (hasKey . "group") (kindIs "string" (get . "group")) (eq (get . "group") "")) (and (hasKey . "groupAlias") (kindIs "string" (get . "groupAlias")) (eq (get . "groupAlias") "")) }}
  {{- if or $_groupRaw $_groupEmptyProvided }}
    {{- include "base.field" (list "group" (quote $group) "base.rawString") }}
  {{- end }}

  {{- /* kind（Kind，必填）: 被允许的 Route 类型。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind" (dict "required" true))) | trim }}
  {{- if not (mustRegexMatch $patterns.KIND $kind) }}
    {{- fail "[gateway-api.definitions.routeGroupKind] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. HTTPRoute" }}
  {{- end }}
  {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}
{{- end }}
