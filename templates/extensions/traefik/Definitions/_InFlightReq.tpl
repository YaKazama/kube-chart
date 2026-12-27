{{- /*
  渲染 InFlightReq 字段片段。

  行为 (按 CRD schema 字段顺序):
    - amount (integer, 可选): 允许的最大并发在途请求数；已有 amount 个请求在处理（按同一 sourceCriterion 分组）时返回 HTTP 429。
    - sourceCriterion (SourceCriterion, 可选): 请求分组依据：若同时定义多个策略会报错；都未设置时默认使用 requestHost。

  边界:
    - 只输出 InFlightReq 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.inFlightReq] 前缀；委托 base.* 时保留其自身前缀。

  入参: InFlightReq map。

  返回值: InFlightReq 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.inFlightReq" (dict "amount" 0) }}
*/ -}}
{{- define "traefik.definitions.inFlightReq" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* amount（integer, 可选）: 允许的最大并发在途请求数；已有 amount 个请求在处理（按同一 sourceCriterion 分组）时返回 HTTP 429。 */ -}}
  {{- $_amountRaw := include "base.get" (list . "amount" (dict "allowEmpty" false)) | trim }}
  {{- if $_amountRaw }}
    {{- $_amountScalar := include "base.scalar" $_amountRaw | fromYaml }}
    {{- $_amountText := $_amountRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_amountRaw }}
      {{- $_amountText = $_amountRaw }}

    {{- else if eq $_amountScalar.kind "string" }}
      {{- $_amountText = trim $_amountScalar.value }}

    {{- else if or (eq $_amountScalar.kind "int") (eq $_amountScalar.kind "int64") (eq $_amountScalar.kind "float64") }}
      {{- $_amountText = $_amountScalar.value }}

    {{- else if ne $_amountScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.inFlightReq] amount: must be integer type, got '%s'" $_amountScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_amountText) }}
      {{- fail (printf "[traefik.definitions.inFlightReq] amount: must be integer type, got '%s'" $_amountText) }}
    {{- end }}
    {{- $amount := int (include "base.signedInt" $_amountText) }}
    {{- if lt $amount 0 }}
      {{- fail (printf "[traefik.definitions.inFlightReq] amount: minimum is 0, got '%d'" $amount) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $amount 0) }}
    {{- include "base.field" (list "amount" $amount "base.int") }}
  {{- end }}

  {{- /* sourceCriterion（SourceCriterion, 可选）: 请求分组依据：若同时定义多个策略会报错；都未设置时默认使用 requestHost。 */ -}}
  {{- $_sourceCriterionRaw := include "base.get" (list . "sourceCriterion") | trim }}
  {{- if $_sourceCriterionRaw }}
    {{- $_sourceCriterionParsed := $_sourceCriterionRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_sourceCriterionParsed) "true" }}
      {{- fail "[traefik.definitions.inFlightReq] sourceCriterion: must be object type" }}
    {{- end }}
    {{- $_sourceCriterionRendered := include "traefik.definitions.sourceCriterion" $_sourceCriterionParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_sourceCriterionRendered) "true" }}
      {{- fail "[traefik.definitions.inFlightReq] sourceCriterion: traefik.definitions.sourceCriterion returned invalid YAML" }}
    {{- end }}
    {{- if $_sourceCriterionRendered }}
      {{- include "base.field" (list "sourceCriterion" $_sourceCriterionRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
