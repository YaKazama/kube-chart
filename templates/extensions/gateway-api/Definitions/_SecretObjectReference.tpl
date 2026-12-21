{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 SecretObjectReference。

  行为 (按 API 字段顺序):
    - group (Group，可选): 允许显式空字符串或 DNS 子域名，如 gateway.networking.k8s.io；非空值转小写输出，省略时不输出。
    - kind (Kind，可选): 保留类型拼写，如 Secret；省略时不输出，API 默认 Secret。
    - name (ObjectName，必填): 1～253 字符，保留原拼写。
    - namespace (Namespace，可选): 1～63 字符的单个 DNS 标签，非空值转小写输出。

  边界: 只接收 SecretObjectReference 对象 map，不接受字符串简写；字段缺失、为 null 或取值非法时中断。
  入参: SecretObjectReference 对象 map，包含必填 name 与可选 group、kind、namespace。
  返回值: 不含父键的 SecretObjectReference YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.secretObjectReference" (dict "group" "" "kind" "Secret" "name" "tls" "namespace" "infra") }}
*/ -}}
{{- define "gateway-api.definitions.secretObjectReference" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}

  {{- /* group（Group，可选）: 显式空字符串指向核心 API 组；非空值按 DNS 子域名校验并转小写。 */ -}}
  {{- $_groupRaw := include "base.get" (list . "group") }}
  {{- $group := include "base.string.normalize" $_groupRaw | trim | lower }}
  {{- if $_groupRaw }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.secretObjectReference] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. gateway.networking.k8s.io" }}
    {{- end }}
  {{- end }}
  {{- $_groupEmptyProvided := or (and (hasKey . "group") (kindIs "string" (get . "group")) (eq (get . "group") "")) (and (hasKey . "groupAlias") (kindIs "string" (get . "groupAlias")) (eq (get . "groupAlias") "")) }}
  {{- if or $_groupRaw $_groupEmptyProvided }}
    {{- include "base.field" (list "group" (quote $group) "base.rawString") }}
  {{- end }}

  {{- /* kind（Kind，可选）: 被引用的资源类型；省略时不输出。 */ -}}
  {{- $_kindProvided := or (and (hasKey . "kind") (ne (kindOf (get . "kind")) "invalid")) (and (hasKey . "kindAlias") (ne (kindOf (get . "kindAlias")) "invalid")) }}
  {{- if $_kindProvided }}
    {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind")) | trim }}
    {{- if not (mustRegexMatch $patterns.KIND $kind) }}
      {{- fail "[gateway-api.definitions.secretObjectReference] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. Secret" }}
    {{- end }}
    {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}
  {{- end }}

  {{- /* name（ObjectName，必填）: 被引用的资源名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 253) }}
    {{- fail "[gateway-api.definitions.secretObjectReference] name: expected 1 to 253 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* namespace（Namespace，可选）: 被引用资源所在命名空间；缺失或 null 时省略。 */ -}}
  {{- $_namespaceProvided := or (and (hasKey . "namespace") (ne (kindOf (get . "namespace")) "invalid")) (and (hasKey . "namespaceAlias") (ne (kindOf (get . "namespaceAlias")) "invalid")) }}
  {{- if $_namespaceProvided }}
    {{- $namespace := include "base.string.normalize" (include "base.get" (list . "namespace")) | trim | lower }}
    {{- if or (not $namespace) (gt (len $namespace) 63) (not (mustRegexMatch $patterns.NAMESPACE $namespace)) }}
      {{- fail "[gateway-api.definitions.secretObjectReference] namespace: expected a single DNS label of 1 to 63 characters, e.g. infra" }}
    {{- end }}
    {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
  {{- end }}
{{- end }}
