{{- /*
  渲染腾讯云 TKE Domain 字段片段。

  行为 (按 API 字段顺序):
    - domain (string, 必填): 缺失、null 或非字符串时中断；显式空字符串输出 domain: ""（表示使用 VIP 作为域名）；非空值去除首尾空白后输出。
    - http2 (boolean, 可选): 显式 true/false 输出；缺失、null、空字符串或空白时省略。
    - rules (DomainRule array, 必填): 非空原生对象数组，逐项委托 tencent.tke.definitions.domainRule 渲染并保持输入顺序；缺失、null、空数组或非对象元素时中断。

  边界:
    - 只输出 domain、http2 与 rules，不包含 domains 父键、apiVersion 或 kind。
    - 仅接受原生格式的 Domain 对象 map 与原生对象数组，拒绝字符串简写。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: Domain 对象 map，可包含 domain、http2 与 rules。

  返回值: 可嵌入 L7Listener.domains 元素的 YAML 字段片段；非法输入中断渲染。

  示例:
    {{- include "tencent.tke.definitions.domain" (dict "domain" "" "http2" true "rules" (list (dict "url" "/"))) }}
*/ -}}
{{- define "tencent.tke.definitions.domain" -}}
  {{- /* domain（string，必填）: 域名；显式空字符串表示使用 VIP，必须输出 domain: ""。 */ -}}
  {{- $domain := include "base.string.normalize" (include "base.get" (list . "domain")) | trim }}
  {{- if not $domain }}
    {{- if not (and (hasKey . "domain") (kindIs "string" (get . "domain"))) }}
      {{- fail "[tencent.tke.definitions.domain] domain: required field is missing or empty" }}
    {{- end }}
  {{- end }}
  {{- if $domain }}
    {{- include "base.field" (list "domain" $domain "quote") }}
  {{- else }}
    {{- include "base.field" (list "domain" "" "base.string.empty") }}
  {{- end }}

  {{- /* http2（boolean，可选）: 是否启用 HTTP/2；显式 true/false 输出，缺失或空白时省略。 */ -}}
  {{- $http2 := include "base.scalar.bool" (include "base.get" (list . "http2") | trim) }}
  {{- if $http2 }}
    {{- include "base.field" (list "http2" $http2 "base.bool") }}
  {{- end }}

  {{- /* rules（DomainRule array，必填）: 非空原生对象数组，逐项委托 tencent.tke.definitions.domainRule 渲染并保持输入顺序。 */ -}}
  {{- $_rulesParsed := include "base.get" (list . "rules" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_rulesParsed) "true" }}
    {{- fail "[tencent.tke.definitions.domain] rules: must be array type" }}
  {{- end }}
  {{- $rules := list }}
  {{- range $_i, $_item := $_rulesParsed }}
    {{- if not (and (kindIs "map" $_item) $_item) }}
      {{- fail (printf "[tencent.tke.definitions.domain] rules[%d]: each item must be non-empty object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "tencent.tke.definitions.domainRule" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[tencent.tke.definitions.domain] rules[%d]: tencent.tke.definitions.domainRule returned invalid YAML" $_i) }}
    {{- end }}
    {{- if not $_rendered }}
      {{- fail (printf "[tencent.tke.definitions.domain] rules[%d]: tencent.tke.definitions.domainRule returned empty output" $_i) }}
    {{- end }}
    {{- $rules = mustAppend $rules $_rendered }}
  {{- end }}
  {{- include "base.field" (list "rules" $rules "base.slice") }}
{{- end }}
