{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPRequestMirrorFilter 字段片段。

  行为 (按 API 字段顺序):
    - backendRef (BackendObjectReference，必填): 委托 gateway-api.definitions.backendRef 校验并渲染，核心组 Service 必须指定 port；不读取 weight。
    - percent (integer，可选): 0～100；缺失或 null 时省略，显式空字符串中断。
    - fraction (Fraction，可选): 对象，包含必填 numerator（≥ 0）与可选 denominator（≥ 1，缺失时省略且不补默认值）。
    - percent 与 fraction 互斥，同时提供时中断；两者都不提供时合法。

  边界: 只接收已归一化的 HTTPRequestMirrorFilter 对象 map；backendRef、percent、fraction 类型或范围非法时中断。
  入参: HTTPRequestMirrorFilter 对象 map，包含必填 backendRef 与可选 percent、fraction。
  返回值: 不含父键的 HTTPRequestMirrorFilter YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.httpRequestMirrorFilter" (dict "backendRef" (dict "name" "mirror" "port" 443) "percent" 50) }}
*/ -}}
{{- define "gateway-api.definitions.httpRequestMirrorFilter" -}}
  {{- $mirror := . }}

  {{- /* percent、fraction 取值: 仅用于存在性判定，后续按官方字段顺序解析与渲染。 */ -}}
  {{- $_percentRaw := include "base.get" (list $mirror "percent" (dict "allowEmpty" false)) }}
  {{- $_fractionRaw := include "base.get" (list $mirror "fraction") }}
  {{- if and (ne (trim $_percentRaw) "") (ne (trim $_fractionRaw) "") }}
    {{- fail "[gateway-api.definitions.httpRequestMirrorFilter] percent: mutually exclusive with fraction" }}
  {{- end }}

  {{- /* backendRef（BackendObjectReference，必填）: 仅保留 BackendObjectReference 字段并委托 gateway-api.definitions.backendRef 渲染。 */ -}}
  {{- $_backendRefRaw := include "base.get" (list $mirror "backendRef" (dict "required" true)) }}
  {{- $_backendRefParsed := $_backendRefRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_backendRefParsed) "true" }}
    {{- fail "[gateway-api.definitions.httpRequestMirrorFilter] backendRef: must be object type" }}
  {{- end }}
  {{- if not (kindIs "map" $_backendRefParsed) }}
    {{- fail "[gateway-api.definitions.httpRequestMirrorFilter] backendRef: must be object type" }}
  {{- end }}
  {{- $_backendRefInput := omit $_backendRefParsed "weight" "weightAlias" }}
  {{- $_backendRef := include "gateway-api.definitions.backendRef" $_backendRefInput | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_backendRef) "true" }}
    {{- fail "[gateway-api.definitions.httpRequestMirrorFilter] backendRef: gateway-api.definitions.backendRef returned invalid YAML" }}
  {{- end }}
  {{- if empty $_backendRef }}
    {{- fail "[gateway-api.definitions.httpRequestMirrorFilter] backendRef: gateway-api.definitions.backendRef returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "backendRef" $_backendRef "base.map") }}

  {{- /* percent（integer，可选）: 0～100，缺失或 null 时省略。 */ -}}
  {{- if $_percentRaw }}
    {{- $_percentText := include "base.scalar.int" $_percentRaw }}
    {{- if ne $_percentText "" }}
      {{- $percent := int (include "base.int.range" (list (int $_percentText) 0 100)) }}
      {{- include "base.field" (list "percent" $percent "base.int") }}
    {{- end }}
  {{- end }}

  {{- /* fraction（Fraction，可选）: numerator 必填且 ≥ 0，denominator 可选且 ≥ 1；空对象按缺少 numerator 中断。 */ -}}
  {{- if ne (trim $_fractionRaw) "" }}
    {{- $_fractionParsed := $_fractionRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_fractionParsed) "true" }}
      {{- fail "[gateway-api.definitions.httpRequestMirrorFilter] fraction: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_fractionParsed) }}
      {{- fail "[gateway-api.definitions.httpRequestMirrorFilter] fraction: must be object type" }}
    {{- end }}
    {{- $_numeratorRaw := include "base.get" (list $_fractionParsed "numerator" (dict "allowEmpty" false "required" true)) }}
    {{- $_numeratorText := include "base.scalar.int" $_numeratorRaw }}
    {{- if eq $_numeratorText "" }}
      {{- fail "[gateway-api.definitions.httpRequestMirrorFilter] fraction.numerator: required field is missing or empty" }}
    {{- end }}
    {{- $numerator := int $_numeratorText }}
    {{- if lt $numerator 0 }}
      {{- fail "[gateway-api.definitions.httpRequestMirrorFilter] fraction.numerator: expected a non-negative integer" }}
    {{- end }}
    {{- $fraction := dict "numerator" $numerator }}
    {{- $_denominatorRaw := include "base.get" (list $_fractionParsed "denominator" (dict "allowEmpty" false)) }}
    {{- if $_denominatorRaw }}
      {{- $_denominatorText := include "base.scalar.int" $_denominatorRaw }}
      {{- if ne $_denominatorText "" }}
        {{- $denominator := int $_denominatorText }}
        {{- if lt $denominator 1 }}
          {{- fail "[gateway-api.definitions.httpRequestMirrorFilter] fraction.denominator: expected an integer of at least 1" }}
        {{- end }}
        {{- $_ := set $fraction "denominator" $denominator }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "fraction" $fraction "base.map") }}
  {{- end }}
{{- end }}


{{- /*
  把 HTTPRequestMirrorFilter 引用简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.GRPC_ROUTE.FILTER_MIRROR 匹配 <name>[@namespace][:port][/kind][/group][#percent|#numerator/denominator]。
    - 基础引用部分委托 gateway-api.definitions.backendRef.normalize 归一化为 backendRef 对象。
    - #<integer> 映射为 percent，#<numerator>/<denominator> 映射为 fraction；无 # 后缀时两者都不设置。
    - 不校验范围与字段格式，由 gateway-api.definitions.httpRequestMirrorFilter 负责。

  边界: 只解析已解码的字符串简写；格式不匹配时中断。

  入参: dict，包含字段路径 key 与箭头右侧字符串 value。
  返回值: HTTPRequestMirrorFilter 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.httpRequestMirrorFilter.normalize" (dict "key" "filters[0].requestMirror" "value" "mirror@apps:443#50") }}
*/ -}}
{{- define "gateway-api.definitions.httpRequestMirrorFilter.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.GRPC_ROUTE.FILTER_MIRROR }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.httpRequestMirrorFilter] %s: invalid RequestMirror %q. Expected <name>[@namespace][:port][/kind][/group][#percent|#numerator/denominator]" $key $value) }}
  {{- end }}
  {{- $_base := mustRegexReplaceAll $pattern $value "$1" | trim }}
  {{- $_suffix := mustRegexReplaceAll $pattern $value "$2" | trim }}
  {{- $_backendRef := include "gateway-api.definitions.backendRef.normalize" (dict "key" (printf "%s.backendRef" $key) "value" $_base) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_backendRef) "true" }}
    {{- fail (printf "[gateway-api.definitions.httpRequestMirrorFilter] %s: gateway-api.definitions.backendRef.normalize returned invalid YAML" $key) }}
  {{- end }}
  {{- $mirror := dict "backendRef" $_backendRef }}
  {{- if $_suffix }}
    {{- if contains "/" $_suffix }}
      {{- $_parts := splitList "/" $_suffix }}
      {{- if ne (len $_parts) 2 }}
        {{- fail (printf "[gateway-api.definitions.httpRequestMirrorFilter] %s: invalid fraction suffix %q" $key $_suffix) }}
      {{- end }}
      {{- $_ := set $mirror "fraction" (dict "numerator" (index $_parts 0) "denominator" (index $_parts 1)) }}
    {{- else }}
      {{- $_ := set $mirror "percent" $_suffix }}
    {{- end }}
  {{- end }}
  {{- toYaml $mirror }}
{{- end }}
