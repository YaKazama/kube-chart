{{- /*
  渲染 Failover 字段片段。

  行为 (按 CRD schema 字段顺序):
    - errors (Errors, 必填): 触发使用 fallback 服务的错误定义。
    - fallback (Fallback, 必填): 主服务返回错误时使用的 fallback 服务。
    - service (Service, 必填): 要使用的主服务。

  边界:
    - 只输出 Failover 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.failover] 前缀；委托 base.* 时保留其自身前缀。

  入参: Failover map。

  返回值: Failover 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.failover" (dict "errors" (dict "maxRequestBodyBytes" 1) "fallback" (dict "name" "example") "service" (dict "name" "example")) }}
*/ -}}
{{- define "traefik.definitions.failover" -}}
  {{- /* errors（Errors, 必填）: 触发使用 fallback 服务的错误定义。 */ -}}
  {{- $_errorsParsed := include "base.get" (list . "errors") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_errorsParsed) "true" }}
    {{- fail "[traefik.definitions.failover] errors: must be object type" }}
  {{- end }}
  {{- if empty $_errorsParsed }}
    {{- fail "[traefik.definitions.failover] errors: required field is missing or empty" }}
  {{- end }}
  {{- $_errorsRendered := include "traefik.definitions.errors" $_errorsParsed | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_errorsRendered) "true" }}
    {{- fail "[traefik.definitions.failover] errors: traefik.definitions.errors returned invalid YAML" }}
  {{- end }}
  {{- if $_errorsRendered }}
    {{- include "base.field" (list "errors" $_errorsRendered "base.map") }}
  {{- end }}

  {{- /* fallback（Fallback, 必填）: 主服务返回错误时使用的 fallback 服务。 */ -}}
  {{- $_fallbackParsed := include "base.get" (list . "fallback") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_fallbackParsed) "true" }}
    {{- fail "[traefik.definitions.failover] fallback: must be object type" }}
  {{- end }}
  {{- if empty $_fallbackParsed }}
    {{- fail "[traefik.definitions.failover] fallback: required field is missing or empty" }}
  {{- end }}
  {{- $_fallbackRendered := include "traefik.definitions.fallback" $_fallbackParsed | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_fallbackRendered) "true" }}
    {{- fail "[traefik.definitions.failover] fallback: traefik.definitions.fallback returned invalid YAML" }}
  {{- end }}
  {{- if $_fallbackRendered }}
    {{- include "base.field" (list "fallback" $_fallbackRendered "base.map") }}
  {{- end }}

  {{- /* service（Service, 必填）: 要使用的主服务。 */ -}}
  {{- $_serviceParsed := include "base.get" (list . "service") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_serviceParsed) "true" }}
    {{- fail "[traefik.definitions.failover] service: must be object type" }}
  {{- end }}
  {{- if empty $_serviceParsed }}
    {{- fail "[traefik.definitions.failover] service: required field is missing or empty" }}
  {{- end }}
  {{- $_serviceRendered := include "traefik.definitions.service" $_serviceParsed | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_serviceRendered) "true" }}
    {{- fail "[traefik.definitions.failover] service: traefik.definitions.service returned invalid YAML" }}
  {{- end }}
  {{- if $_serviceRendered }}
    {{- include "base.field" (list "service" $_serviceRendered "base.map") }}
  {{- end }}
{{- end }}
