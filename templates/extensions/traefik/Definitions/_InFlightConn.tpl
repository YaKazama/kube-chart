{{- /*
  渲染 InFlightConn 字段片段。

  行为 (按 CRD schema 字段顺序):
    - amount (integer, 可选): 允许的最大并发连接数；已有 amount 个连接时中间件会关闭新连接。

  边界:
    - 只输出 InFlightConn 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.inFlightConn] 前缀；委托 base.* 时保留其自身前缀。

  入参: InFlightConn map。

  返回值: InFlightConn 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.inFlightConn" (dict "amount" 0) }}
*/ -}}
{{- define "traefik.definitions.inFlightConn" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* amount（integer, 可选）: 允许的最大并发连接数；已有 amount 个连接时中间件会关闭新连接。 */ -}}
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
      {{- fail (printf "[traefik.definitions.inFlightConn] amount: must be integer type, got '%s'" $_amountScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_amountText) }}
      {{- fail (printf "[traefik.definitions.inFlightConn] amount: must be integer type, got '%s'" $_amountText) }}
    {{- end }}
    {{- $amount := int (include "base.signedInt" $_amountText) }}
    {{- if lt $amount 0 }}
      {{- fail (printf "[traefik.definitions.inFlightConn] amount: minimum is 0, got '%d'" $amount) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $amount 0) }}
    {{- include "base.field" (list "amount" $amount "base.int") }}
  {{- end }}
{{- end }}
