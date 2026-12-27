{{- /*
  渲染 IPAllowList 字段片段。

  行为 (按 CRD schema 字段顺序):
    - ipStrategy (IPStrategy, 可选): Traefik 确定客户端 IP 时使用的 IP 策略配置。
    - rejectStatusCode (integer, 可选): 拒绝请求时使用的 HTTP 状态码；未设置时默认 403（Forbidden）。
    - sourceRange (string array, 可选): 允许的 IP 或 IP 范围（支持 CIDR 表示法）。

  边界:
    - 只输出 IPAllowList 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.middlewareIPAllowList] 前缀；委托 base.* 时保留其自身前缀。

  入参: IPAllowList map。

  返回值: IPAllowList 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.middlewareIPAllowList" (dict "ipStrategy" (dict "depth" 0)) }}
*/ -}}
{{- define "traefik.definitions.middlewareIPAllowList" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* ipStrategy（IPStrategy, 可选）: Traefik 确定客户端 IP 时使用的 IP 策略配置。 */ -}}
  {{- $_ipStrategyRaw := include "base.get" (list . "ipStrategy") | trim }}
  {{- if $_ipStrategyRaw }}
    {{- $_ipStrategyParsed := $_ipStrategyRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipStrategyParsed) "true" }}
      {{- fail "[traefik.definitions.middlewareIPAllowList] ipStrategy: must be object type" }}
    {{- end }}
    {{- $_ipStrategyRendered := include "traefik.definitions.ipStrategy" $_ipStrategyParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipStrategyRendered) "true" }}
      {{- fail "[traefik.definitions.middlewareIPAllowList] ipStrategy: traefik.definitions.ipStrategy returned invalid YAML" }}
    {{- end }}
    {{- if $_ipStrategyRendered }}
      {{- include "base.field" (list "ipStrategy" $_ipStrategyRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* rejectStatusCode（integer, 可选）: 拒绝请求时使用的 HTTP 状态码；未设置时默认 403（Forbidden）。 */ -}}
  {{- $_rejectStatusCodeRaw := include "base.get" (list . "rejectStatusCode" (dict "allowEmpty" false)) | trim }}
  {{- if $_rejectStatusCodeRaw }}
    {{- $_rejectStatusCodeScalar := include "base.scalar" $_rejectStatusCodeRaw | fromYaml }}
    {{- $_rejectStatusCodeText := $_rejectStatusCodeRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_rejectStatusCodeRaw }}
      {{- $_rejectStatusCodeText = $_rejectStatusCodeRaw }}

    {{- else if eq $_rejectStatusCodeScalar.kind "string" }}
      {{- $_rejectStatusCodeText = trim $_rejectStatusCodeScalar.value }}

    {{- else if or (eq $_rejectStatusCodeScalar.kind "int") (eq $_rejectStatusCodeScalar.kind "int64") (eq $_rejectStatusCodeScalar.kind "float64") }}
      {{- $_rejectStatusCodeText = $_rejectStatusCodeScalar.value }}

    {{- else if ne $_rejectStatusCodeScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.middlewareIPAllowList] rejectStatusCode: must be integer type, got '%s'" $_rejectStatusCodeScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_rejectStatusCodeText) }}
      {{- fail (printf "[traefik.definitions.middlewareIPAllowList] rejectStatusCode: must be integer type, got '%s'" $_rejectStatusCodeText) }}
    {{- end }}
    {{- $rejectStatusCode := int (include "base.signedInt" $_rejectStatusCodeText) }}
    {{- include "base.field" (list "rejectStatusCode" $rejectStatusCode "base.int") }}
  {{- end }}

  {{- /* sourceRange（string array, 可选）: 允许的 IP 或 IP 范围（支持 CIDR 表示法）。 */ -}}
  {{- $_sourceRangeParsed := include "base.get" (list . "sourceRange") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_sourceRangeParsed) "true" }}
    {{- fail "[traefik.definitions.middlewareIPAllowList] sourceRange: must be array type" }}
  {{- end }}
  {{- $sourceRange := list }}
  {{- range $index, $_item := $_sourceRangeParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.middlewareIPAllowList] sourceRange[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $sourceRange = mustAppend $sourceRange (trim $_item) }}
  {{- end }}
  {{- if $sourceRange }}
    {{- include "base.field" (list "sourceRange" $sourceRange "base.slice") }}
  {{- end }}
{{- end }}
