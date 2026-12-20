{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GRPCMethodMatch 字段片段。

  行为 (按 API 字段顺序):
    - type (GRPCMethodMatchType，可选): 只接受 Exact 与 RegularExpression，输入不区分大小写并归一化为官方值；缺失时不补默认值。
    - service (string，可选): 去除首尾空白后最长 1024 字符；空值省略。
    - method (string，可选): 去除首尾空白后最长 1024 字符；空值省略。
    - service 与 method 至少有一个非空，否则中断。

  边界: 只接收已归一化的 GRPCMethodMatch 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.grpcMethodMatch.normalize 归一化。
  入参: GRPCMethodMatch 对象 map，可包含 type、service 与 method。
  返回值: 不含父键的 GRPCMethodMatch YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.grpcMethodMatch" (dict "type" "Exact" "service" "foo.Bar" "method" "Baz") }}
*/ -}}
{{- define "gateway-api.definitions.grpcMethodMatch" -}}
  {{- $methodMatch := . }}
  {{- $allowed := list "Exact" "RegularExpression" }}

  {{- /* type（GRPCMethodMatchType，可选）: 匹配类型枚举，输入不区分大小写并归一化。 */ -}}
  {{- $_typeRaw := include "base.get" (list $methodMatch "type") }}
  {{- if $_typeRaw }}
    {{- $_typeValue := include "base.string.normalize" $_typeRaw | trim }}
    {{- if $_typeValue }}
      {{- $type := include "base.string.enum" (list $_typeValue $allowed) }}
      {{- include "base.field" (list "type" $type "base.string" $allowed) }}
    {{- end }}
  {{- end }}

  {{- /* service（string，可选）: 要匹配的 gRPC service，最长 1024 字符。 */ -}}
  {{- $service := include "base.string.normalize" (include "base.get" (list $methodMatch "service")) | trim }}
  {{- if $service }}
    {{- if gt (len (splitList "" $service)) 1024 }}
      {{- fail "[gateway-api.definitions.grpcMethodMatch] service: expected at most 1024 characters" }}
    {{- end }}
    {{- include "base.field" (list "service" (quote $service) "base.rawString") }}
  {{- end }}

  {{- /* method（string，可选）: 要匹配的 gRPC method，最长 1024 字符。 */ -}}
  {{- $method := include "base.string.normalize" (include "base.get" (list $methodMatch "method")) | trim }}
  {{- if $method }}
    {{- if gt (len (splitList "" $method)) 1024 }}
      {{- fail "[gateway-api.definitions.grpcMethodMatch] method: expected at most 1024 characters" }}
    {{- end }}
    {{- include "base.field" (list "method" (quote $method) "base.rawString") }}
  {{- end }}

  {{- if and (not $service) (not $method) }}
    {{- fail "[gateway-api.definitions.grpcMethodMatch] method: at least one of service or method must be provided" }}
  {{- end }}
{{- end }}


{{- /*
  把 GRPCMethodMatch 字符串简写归一化为对象 map。

  行为:
    - 按空白或逗号拆分，依次识别可选 type（Exact / RegularExpression，大小写不敏感）、可选 service 与可选 method。
    - 首段为 type 枚举时最多 3 段，否则最多 2 段；仅保留非空捕获字段。
    - 不校验字段格式、长度与至少一个非空约束，由 gateway-api.definitions.grpcMethodMatch 负责。

  边界: 只解析已解码的字符串简写；格式或段数不合法时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: GRPCMethodMatch 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.grpcMethodMatch.normalize" (dict "key" "matches[0].method" "value" "Exact foo.Bar Baz") }}
*/ -}}
{{- define "gateway-api.definitions.grpcMethodMatch.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $tokens := mustWithout (mustRegexSplit $const.SPLIT.SPACE_COMMA $value -1) "" }}
  {{- if not $tokens }}
    {{- fail (printf "[gateway-api.definitions.grpcMethodMatch] %s: invalid GRPCMethodMatch %q. Expected [type] [service] [method]" $key $value) }}
  {{- end }}
  {{- $typeTokens := list "exact" "regularexpression" }}
  {{- $hasType := has (lower (index $tokens 0)) $typeTokens }}
  {{- $max := ternary 3 2 $hasType }}
  {{- if gt (len $tokens) $max }}
    {{- fail (printf "[gateway-api.definitions.grpcMethodMatch] %s: invalid GRPCMethodMatch %q. Expected %s" $key $value (ternary "[type] [service] [method]" "[service] [method]" $hasType)) }}
  {{- end }}
  {{- $match := dict }}
  {{- $service := "" }}
  {{- $method := "" }}
  {{- if $hasType }}
    {{- $_ := set $match "type" (trim (index $tokens 0)) }}
    {{- if ge (len $tokens) 2 }}
      {{- $service = trim (index $tokens 1) }}
    {{- end }}
    {{- if ge (len $tokens) 3 }}
      {{- $method = trim (index $tokens 2) }}
    {{- end }}
  {{- else }}
    {{- $service = trim (index $tokens 0) }}
    {{- if ge (len $tokens) 2 }}
      {{- $method = trim (index $tokens 1) }}
    {{- end }}
  {{- end }}
  {{- if $service }}
    {{- $_ := set $match "service" $service }}
  {{- end }}
  {{- if $method }}
    {{- $_ := set $match "method" $method }}
  {{- end }}
  {{- toYaml $match }}
{{- end }}
