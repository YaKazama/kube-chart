{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPPathMatch 字段片段。

  行为 (按 API 字段顺序):
    - type (PathMatchType，可选): 只接受 Exact、PathPrefix 与 RegularExpression，输入不区分大小写并归一化为官方值；缺失或空白时省略，不补默认值。
    - value (string，可选): 去除首尾空白后长度最多 1024 字符；未指定 type 或 type 为 Exact、PathPrefix 时必须以 / 开头且不得包含连续 //。
    - 空对象或无字段时返回空内容。

  边界: 只接收 HTTPPathMatch 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.httpPathMatch.normalize 归一化；字段类型、枚举、长度或路径约束非法时中断。
  入参: HTTPPathMatch 对象 map，可包含 type 与 value。
  返回值: 不含父键的 HTTPPathMatch YAML 字段片段；无有效字段时返回空内容。

  示例:
    {{- include "gateway-api.definitions.httpPathMatch" (dict "type" "PathPrefix" "value" "/api") }}
*/ -}}
{{- define "gateway-api.definitions.httpPathMatch" -}}
  {{- $allowed := list "Exact" "PathPrefix" "RegularExpression" }}

  {{- /* type（PathMatchType，可选）: 匹配类型枚举，输入不区分大小写并归一化；缺失或空白省略。 */ -}}
  {{- $_typeRaw := include "base.get" (list . "type") }}
  {{- $type := "" }}
  {{- if $_typeRaw }}
    {{- $_typeValue := include "base.string.normalize" $_typeRaw | trim }}
    {{- if $_typeValue }}
      {{- $type = include "base.string.enum" (list $_typeValue $allowed) }}
    {{- end }}
  {{- end }}

  {{- /* value（string，可选）: 去除首尾空白后最多 1024 字符；非正则匹配时须以 / 开头且不含连续 //。 */ -}}
  {{- $value := include "base.string.normalize" (include "base.get" (list . "value")) | trim }}
  {{- if $value }}
    {{- if gt (len (splitList "" $value)) 1024 }}
      {{- fail "[gateway-api.definitions.httpPathMatch] value: expected at most 1024 characters" }}
    {{- end }}
    {{- if or (not $type) (eq $type "Exact") (eq $type "PathPrefix") }}
      {{- if not (hasPrefix "/" $value) }}
        {{- fail "[gateway-api.definitions.httpPathMatch] value: must begin with '/'" }}
      {{- end }}
      {{- if contains "//" $value }}
        {{- fail "[gateway-api.definitions.httpPathMatch] value: must not contain consecutive '/' characters" }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- if $type }}
    {{- include "base.field" (list "type" $type "base.string" $allowed) }}
  {{- end }}
  {{- if $value }}
    {{- include "base.field" (list "value" (quote $value) "base.rawString") }}
  {{- end }}
{{- end }}


{{- /*
  把 HTTPPathMatch 字符串简写归一化为对象 map。

  行为:
    - 按空白或逗号拆分为最多两段；首段大小写不敏感为 Exact、PathPrefix 或 RegularExpression 时视为 type，后续最多一段为 value；首段不是枚举时整段作为 value。
    - 仅保留非空字段，type 保留原拼写，由 gateway-api.definitions.httpPathMatch 负责枚举归一化与校验。

  边界: 只解析已解码的字符串简写；段数超限、首段非 type 且出现第二段或空输入时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: HTTPPathMatch 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.httpPathMatch.normalize" (dict "key" "path" "value" "PathPrefix /api") }}
*/ -}}
{{- define "gateway-api.definitions.httpPathMatch.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $tokens := mustWithout (mustRegexSplit $const.SPLIT.SPACE_COMMA $value -1) "" }}
  {{- if not $tokens }}
    {{- fail (printf "[gateway-api.definitions.httpPathMatch] %s: invalid HTTPPathMatch %q. Expected [type] [value]" $key $value) }}
  {{- end }}
  {{- $typeTokens := list "exact" "pathprefix" "regularexpression" }}
  {{- $hasType := has (lower (index $tokens 0)) $typeTokens }}
  {{- $max := ternary 2 1 $hasType }}
  {{- if gt (len $tokens) $max }}
    {{- fail (printf "[gateway-api.definitions.httpPathMatch] %s: invalid HTTPPathMatch %q. Expected %s" $key $value (ternary "[type] [value]" "[value]" $hasType)) }}
  {{- end }}
  {{- $path := dict }}
  {{- if $hasType }}
    {{- $_ := set $path "type" (trim (index $tokens 0)) }}
    {{- if ge (len $tokens) 2 }}
      {{- $_ := set $path "value" (trim (index $tokens 1)) }}
    {{- end }}
  {{- else }}
    {{- $_ := set $path "value" (trim (index $tokens 0)) }}
  {{- end }}
  {{- toYaml $path }}
{{- end }}
