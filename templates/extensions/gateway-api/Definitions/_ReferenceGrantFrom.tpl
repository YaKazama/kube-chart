{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 ReferenceGrantFrom。

  行为 (按 API 字段顺序):
    - group (Group，必填): 允许显式空字符串或 DNS 子域名，如 gateway.networking.k8s.io；非空值转小写输出。
    - kind (Kind，必填): 保留类型拼写，如 HTTPRoute。
    - namespace (Namespace，必填): 单个 DNS 标签，如 default；转小写输出。

  边界: 只接收已归一化的 ReferenceGrantFrom 对象 map，不接受字符串简写；字段缺失、为 null 或取值非法时中断。
  入参: ReferenceGrantFrom 对象 map，包含必填 group、kind 与 namespace。
  返回值: 不含列表标记的 ReferenceGrantFrom YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.referenceGrantFrom" (dict "group" "gateway.networking.k8s.io" "kind" "HTTPRoute" "namespace" "default") }}
*/ -}}
{{- define "gateway-api.definitions.referenceGrantFrom" -}}
  {{- $patterns := (include "base.env" "" | fromYaml).GATEWAY }}
  {{- $ref := . }}

  {{- /* group（Group，必填）: 显式空字符串或 DNS 子域名；非空值转小写。 */ -}}
  {{- $_groupDirect := or (and (hasKey $ref "group") (ne (kindOf (get $ref "group")) "invalid")) (and (hasKey $ref "groupAlias") (ne (kindOf (get $ref "groupAlias")) "invalid")) }}
  {{- $_group := include "base.get" (list $ref "group" (dict "required" (not $_groupDirect))) }}
  {{- $group := include "base.string.normalize" $_group | trim | lower }}
  {{- if $_group }}
    {{- if or (gt (len $group) 253) (not (mustRegexMatch $patterns.SECTION_NAME $group)) }}
      {{- fail "[gateway-api.definitions.referenceGrantFrom] group: expected an empty string or a DNS subdomain up to 253 characters, e.g. foo.example.com" }}
    {{- end }}
  {{- end }}
  {{- include "base.field" (list "group" (quote $group) "base.rawString") }}

  {{- /* kind（Kind，必填）: 被引用的资源类型。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list $ref "kind" (dict "required" true))) | trim }}
  {{- if not (mustRegexMatch $patterns.KIND $kind) }}
    {{- fail "[gateway-api.definitions.referenceGrantFrom] kind: expected 1 to 63 letters, digits or internal hyphens starting with a letter, e.g. HTTPRoute" }}
  {{- end }}
  {{- include "base.field" (list "kind" (quote $kind) "base.rawString") }}

  {{- /* namespace（Namespace，必填）: 被引用资源所在的命名空间。 */ -}}
  {{- $namespace := include "base.string.normalize" (include "base.get" (list $ref "namespace" (dict "required" true))) | trim | lower }}
  {{- if not (mustRegexMatch $patterns.NAMESPACE $namespace) }}
    {{- fail "[gateway-api.definitions.referenceGrantFrom] namespace: expected a single DNS label of 1 to 63 characters, e.g. default" }}
  {{- end }}
  {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
{{- end }}
