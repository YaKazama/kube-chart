{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GRPCHeaderMatch 字段片段。

  行为 (按 API 字段顺序):
    - type (GRPCHeaderMatchType，可选): 只接受 Exact 与 RegularExpression，输入不区分大小写并归一化为官方值；缺失时不补默认值。
    - name (GRPCHeaderName，必填): 去除首尾空白后须为 1～256 字符的合法 header 名称。
    - value (string，必填): 去除首尾空白后须为 1～4096 字符。

  边界: 只接收已归一化的 GRPCHeaderMatch 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.grpcHeaderMatch.normalize 归一化。
  入参: GRPCHeaderMatch 对象 map，可包含 type 与必填 name、value。
  返回值: 不含列表标记的 GRPCHeaderMatch YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.grpcHeaderMatch" (dict "type" "Exact" "name" "x-version" "value" "2") }}
*/ -}}
{{- define "gateway-api.definitions.grpcHeaderMatch" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $match := . }}
  {{- $allowed := list "Exact" "RegularExpression" }}

  {{- /* type（GRPCHeaderMatchType，可选）: 匹配类型枚举，输入不区分大小写并归一化。 */ -}}
  {{- $_typeRaw := include "base.get" (list $match "type") }}
  {{- if $_typeRaw }}
    {{- $_typeValue := include "base.string.normalize" $_typeRaw | trim }}
    {{- if $_typeValue }}
      {{- $type := include "base.string.enum" (list $_typeValue $allowed) }}
      {{- include "base.field" (list "type" $type "base.string" $allowed) }}
    {{- end }}
  {{- end }}

  {{- /* name（GRPCHeaderName，必填）: 合法 header 名称，最长 256 字符。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list $match "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 256) (not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.HEADER_NAME $name)) }}
    {{- fail "[gateway-api.definitions.grpcHeaderMatch] name: expected a valid header name of 1 to 256 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* value（string，必填）: 去除首尾空白后 1～4096 字符。 */ -}}
  {{- $value := include "base.string.normalize" (include "base.get" (list $match "value" (dict "required" true))) | trim }}
  {{- if or (not $value) (gt (len (splitList "" $value)) 4096) }}
    {{- fail "[gateway-api.definitions.grpcHeaderMatch] value: expected a value of 1 to 4096 characters" }}
  {{- end }}
  {{- include "base.field" (list "value" (quote $value) "base.rawString") }}
{{- end }}


{{- /*
  把 GRPCHeaderMatch 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.GRPC_ROUTE.HEADER_MATCH 匹配 [type] <name=value>，分隔符为空白或逗号，type 为 Exact 或 RegularExpression。
    - 依次捕获可选 type、name 与 value；省略 type 时不写入该字段。
    - 不校验字段格式与长度，由 gateway-api.definitions.grpcHeaderMatch 负责。

  边界: 只解析已解码的字符串简写；格式不匹配时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: GRPCHeaderMatch 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.grpcHeaderMatch.normalize" (dict "key" "matches[0].headers[0]" "value" "Exact x-version=2") }}
*/ -}}
{{- define "gateway-api.definitions.grpcHeaderMatch.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.GRPC_ROUTE.HEADER_MATCH }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.grpcHeaderMatch] %s: invalid GRPCHeaderMatch %q. Expected [Exact|RegularExpression] <name=value>" $key $value) }}
  {{- end }}
  {{- $match := dict
        "name" (mustRegexReplaceAll $pattern $value "$2" | trim)
        "value" (mustRegexReplaceAll $pattern $value "$3" | trim) }}
  {{- $_type := mustRegexReplaceAll $pattern $value "$1" | trim }}
  {{- if $_type }}
    {{- $_ := set $match "type" $_type }}
  {{- end }}
  {{- toYaml $match }}
{{- end }}
