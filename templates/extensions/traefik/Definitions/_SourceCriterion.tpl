{{- /*
  渲染 SourceCriterion 字段片段。

  行为 (按 CRD schema 字段顺序):
    - ipStrategy (IPStrategy, 可选): Traefik 确定客户端 IP 时使用的 IP 策略配置。
    - requestHeaderName (string, 可选): 用于对入站请求分组的请求头名称。
    - requestHost (boolean, 可选): 是否把请求 Host 作为来源依据。

  边界:
    - 只输出 SourceCriterion 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.sourceCriterion] 前缀；委托 base.* 时保留其自身前缀。

  入参: SourceCriterion map。

  返回值: SourceCriterion 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.sourceCriterion" (dict "ipStrategy" (dict "depth" 0)) }}
*/ -}}
{{- define "traefik.definitions.sourceCriterion" -}}
  {{- /* ipStrategy（IPStrategy, 可选）: Traefik 确定客户端 IP 时使用的 IP 策略配置。 */ -}}
  {{- $_ipStrategyRaw := include "base.get" (list . "ipStrategy") | trim }}
  {{- if $_ipStrategyRaw }}
    {{- $_ipStrategyParsed := $_ipStrategyRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipStrategyParsed) "true" }}
      {{- fail "[traefik.definitions.sourceCriterion] ipStrategy: must be object type" }}
    {{- end }}
    {{- $_ipStrategyRendered := include "traefik.definitions.ipStrategy" $_ipStrategyParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipStrategyRendered) "true" }}
      {{- fail "[traefik.definitions.sourceCriterion] ipStrategy: traefik.definitions.ipStrategy returned invalid YAML" }}
    {{- end }}
    {{- if $_ipStrategyRendered }}
      {{- include "base.field" (list "ipStrategy" $_ipStrategyRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* requestHeaderName（string, 可选）: 用于对入站请求分组的请求头名称。 */ -}}
  {{- $requestHeaderName := include "base.string.normalize" (include "base.get" (list . "requestHeaderName")) | trim }}
  {{- if $requestHeaderName }}
    {{- include "base.field" (list "requestHeaderName" $requestHeaderName) }}
  {{- end }}

  {{- /* requestHost（boolean, 可选）: 是否把请求 Host 作为来源依据。 */ -}}
  {{- $requestHost := include "base.scalar.bool" (include "base.get" (list . "requestHost") | trim) }}
  {{- if $requestHost }}
    {{- include "base.field" (list "requestHost" $requestHost "base.bool") }}
  {{- end }}
{{- end }}
