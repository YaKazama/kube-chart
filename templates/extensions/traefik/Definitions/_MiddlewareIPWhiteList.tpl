{{- /*
  渲染 ipWhiteList 字段片段。

  行为 (按 CRD schema 字段顺序):
    - ipStrategy (IPStrategy, 可选): Traefik 确定客户端 IP 时使用的 IP 策略配置。
    - sourceRange (string array, 可选): 允许的 IP 或 IP 范围（支持 CIDR 表示法）。必填。

  边界:
    - 只输出 ipWhiteList 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.middlewareIPWhiteList] 前缀；委托 base.* 时保留其自身前缀。

  入参: ipWhiteList map。

  返回值: ipWhiteList 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.middlewareIPWhiteList" (dict "ipStrategy" (dict "depth" 0)) }}
*/ -}}
{{- define "traefik.definitions.middlewareIPWhiteList" -}}
  {{- /* ipStrategy（IPStrategy, 可选）: Traefik 确定客户端 IP 时使用的 IP 策略配置。 */ -}}
  {{- $_ipStrategyRaw := include "base.get" (list . "ipStrategy") | trim }}
  {{- if $_ipStrategyRaw }}
    {{- $_ipStrategyParsed := $_ipStrategyRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipStrategyParsed) "true" }}
      {{- fail "[traefik.definitions.middlewareIPWhiteList] ipStrategy: must be object type" }}
    {{- end }}
    {{- $_ipStrategyRendered := include "traefik.definitions.ipStrategy" $_ipStrategyParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_ipStrategyRendered) "true" }}
      {{- fail "[traefik.definitions.middlewareIPWhiteList] ipStrategy: traefik.definitions.ipStrategy returned invalid YAML" }}
    {{- end }}
    {{- if $_ipStrategyRendered }}
      {{- include "base.field" (list "ipStrategy" $_ipStrategyRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* sourceRange（string array, 可选）: 允许的 IP 或 IP 范围（支持 CIDR 表示法）。必填。 */ -}}
  {{- $_sourceRangeParsed := include "base.get" (list . "sourceRange") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_sourceRangeParsed) "true" }}
    {{- fail "[traefik.definitions.middlewareIPWhiteList] sourceRange: must be array type" }}
  {{- end }}
  {{- $sourceRange := list }}
  {{- range $index, $_item := $_sourceRangeParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.middlewareIPWhiteList] sourceRange[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $sourceRange = mustAppend $sourceRange (trim $_item) }}
  {{- end }}
  {{- if $sourceRange }}
    {{- include "base.field" (list "sourceRange" $sourceRange "base.slice") }}
  {{- end }}
{{- end }}
