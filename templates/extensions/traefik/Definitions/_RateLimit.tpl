{{- /*
  渲染 RateLimit 字段片段。

  行为 (按 CRD schema 字段顺序):
    - average (integer, 可选): 对给定来源允许的最大速率，默认单位请求/秒。默认 0 表示不限速；实际速率由 average/period 决定，低于 1 请 求/秒时需把 period 设置得大于一秒。
    - burst (integer, 可选): 在任意极短时间窗内允许到达的最大请求数，默认 1。
    - period (integer 或 string, 可选): 与 average 共同决定实际最大速率：r = average / period，默认一秒。
    - redis (redis, 可选): Redis 配置（限流器的存储桶）。
    - sourceCriterion (SourceCriterion, 可选): 请求分组依据：若同时定义多个策略会报错；都未设置时默认使用请求的 remote address（按 ipStrategy 处理）。

  边界:
    - 只输出 RateLimit 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.rateLimit] 前缀；委托 base.* 时保留其自身前缀。

  入参: RateLimit map。

  返回值: RateLimit 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.rateLimit" (dict "average" 0) }}
*/ -}}
{{- define "traefik.definitions.rateLimit" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* average（integer, 可选）: 对给定来源允许的最大速率，默认单位请求/秒。默认 0 表示不限速；实际速率由 average/period 决定，低于 1 请 求/秒时需把 period 设置得大于一秒。 */ -}}
  {{- $_averageRaw := include "base.get" (list . "average" (dict "allowEmpty" false)) | trim }}
  {{- if $_averageRaw }}
    {{- $_averageScalar := include "base.scalar" $_averageRaw | fromYaml }}
    {{- $_averageText := $_averageRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_averageRaw }}
      {{- $_averageText = $_averageRaw }}

    {{- else if eq $_averageScalar.kind "string" }}
      {{- $_averageText = trim $_averageScalar.value }}

    {{- else if or (eq $_averageScalar.kind "int") (eq $_averageScalar.kind "int64") (eq $_averageScalar.kind "float64") }}
      {{- $_averageText = $_averageScalar.value }}

    {{- else if ne $_averageScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.rateLimit] average: must be integer type, got '%s'" $_averageScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_averageText) }}
      {{- fail (printf "[traefik.definitions.rateLimit] average: must be integer type, got '%s'" $_averageText) }}
    {{- end }}
    {{- $average := int (include "base.signedInt" $_averageText) }}
    {{- if lt $average 0 }}
      {{- fail (printf "[traefik.definitions.rateLimit] average: minimum is 0, got '%d'" $average) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $average 0) }}
    {{- include "base.field" (list "average" $average "base.int") }}
  {{- end }}

  {{- /* burst（integer, 可选）: 在任意极短时间窗内允许到达的最大请求数，默认 1。 */ -}}
  {{- $_burstRaw := include "base.get" (list . "burst" (dict "allowEmpty" false)) | trim }}
  {{- if $_burstRaw }}
    {{- $_burstScalar := include "base.scalar" $_burstRaw | fromYaml }}
    {{- $_burstText := $_burstRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_burstRaw }}
      {{- $_burstText = $_burstRaw }}

    {{- else if eq $_burstScalar.kind "string" }}
      {{- $_burstText = trim $_burstScalar.value }}

    {{- else if or (eq $_burstScalar.kind "int") (eq $_burstScalar.kind "int64") (eq $_burstScalar.kind "float64") }}
      {{- $_burstText = $_burstScalar.value }}

    {{- else if ne $_burstScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.rateLimit] burst: must be integer type, got '%s'" $_burstScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_burstText) }}
      {{- fail (printf "[traefik.definitions.rateLimit] burst: must be integer type, got '%s'" $_burstText) }}
    {{- end }}
    {{- $burst := int (include "base.signedInt" $_burstText) }}
    {{- if lt $burst 0 }}
      {{- fail (printf "[traefik.definitions.rateLimit] burst: minimum is 0, got '%d'" $burst) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $burst 0) }}
    {{- include "base.field" (list "burst" $burst "base.int") }}
  {{- end }}

  {{- /* period（integer 或 string, 可选）: 与 average 共同决定实际最大速率：r = average / period，默认一秒。 */ -}}
  {{- $_periodRaw := include "base.get" (list . "period" (dict "allowEmpty" false)) | trim }}
  {{- if $_periodRaw }}
    {{- $_periodScalar := include "base.scalar" $_periodRaw | fromYaml }}
    {{- if or (eq $_periodScalar.kind "int") (eq $_periodScalar.kind "int64") }}
      {{- include "base.field" (list "period" (int (include "base.signedInt" $_periodScalar.value)) "base.int") }}

    {{- else if and (eq $_periodScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_periodScalar.value) }}
      {{- include "base.field" (list "period" (int (include "base.signedInt" $_periodScalar.value)) "base.int") }}

    {{- else if eq $_periodScalar.kind "string" }}
      {{- $period := trim $_periodScalar.value }}
      {{- if $period }}
        {{- if mustRegexMatch $_const.TYPES.INT $period }}
          {{- include "base.field" (list "period" $period "quote") }}

        {{- else }}
          {{- include "base.field" (list "period" $period) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.rateLimit] period: must be integer or string type, got '%s'" $_periodScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* redis（redis, 可选）: Redis 配置（限流器的存储桶）。 */ -}}
  {{- $_redisRaw := include "base.get" (list . "redis") | trim }}
  {{- if $_redisRaw }}
    {{- $_redisParsed := $_redisRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_redisParsed) "true" }}
      {{- fail "[traefik.definitions.rateLimit] redis: must be object type" }}
    {{- end }}
    {{- $_redisRendered := include "traefik.definitions.redis" $_redisParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_redisRendered) "true" }}
      {{- fail "[traefik.definitions.rateLimit] redis: traefik.definitions.redis returned invalid YAML" }}
    {{- end }}
    {{- if $_redisRendered }}
      {{- include "base.field" (list "redis" $_redisRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* sourceCriterion（SourceCriterion, 可选）: 请求分组依据：若同时定义多个策略会报错；都未设置时默认使用请求的 remote address（按 ipStrategy 处理）。 */ -}}
  {{- $_sourceCriterionRaw := include "base.get" (list . "sourceCriterion") | trim }}
  {{- if $_sourceCriterionRaw }}
    {{- $_sourceCriterionParsed := $_sourceCriterionRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_sourceCriterionParsed) "true" }}
      {{- fail "[traefik.definitions.rateLimit] sourceCriterion: must be object type" }}
    {{- end }}
    {{- $_sourceCriterionRendered := include "traefik.definitions.sourceCriterion" $_sourceCriterionParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_sourceCriterionRendered) "true" }}
      {{- fail "[traefik.definitions.rateLimit] sourceCriterion: traefik.definitions.sourceCriterion returned invalid YAML" }}
    {{- end }}
    {{- if $_sourceCriterionRendered }}
      {{- include "base.field" (list "sourceCriterion" $_sourceCriterionRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
