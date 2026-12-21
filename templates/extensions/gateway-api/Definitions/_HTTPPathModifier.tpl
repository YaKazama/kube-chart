{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPPathModifier 字段片段。

  行为 (按 API 字段顺序):
    - type (HTTPPathModifierType，必填): 只接受 ReplaceFullPath 与 ReplacePrefixMatch，输入不区分大小写并归一化为官方值。
    - replaceFullPath (string，可选): 去除首尾空白后最多 1024 字符。
    - replacePrefixMatch (string，可选): 去除首尾空白后最多 1024 字符。
    - replaceFullPath 与 replacePrefixMatch 互斥，同时非空时中断；原生对象不强制 type 与具体替换字段对应。

  边界: 只接收已归一化的 HTTPPathModifier 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.httpPathModifier.normalize 归一化；字段缺失、枚举、长度或互斥非法时中断。
  入参: HTTPPathModifier 对象 map，包含必填 type 与可选 replaceFullPath、replacePrefixMatch。
  返回值: 不含父键的 HTTPPathModifier YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.httpPathModifier" (dict "type" "ReplacePrefixMatch" "replacePrefixMatch" "/new") }}
*/ -}}
{{- define "gateway-api.definitions.httpPathModifier" -}}
  {{- $allowed := list "ReplaceFullPath" "ReplacePrefixMatch" }}

  {{- /* type（HTTPPathModifierType，必填）: 路径修饰类型枚举，输入不区分大小写并归一化。 */ -}}
  {{- $typeRaw := include "base.get" (list . "type" (dict "required" true)) }}
  {{- $type := include "base.string.enum" (list (include "base.string.normalize" $typeRaw | trim) $allowed) }}

  {{- /* replaceFullPath（string，可选）: 完整路径替换值，最长 1024 字符。 */ -}}
  {{- $replaceFullPath := include "base.string.normalize" (include "base.get" (list . "replaceFullPath")) | trim }}
  {{- if $replaceFullPath }}
    {{- if gt (len (splitList "" $replaceFullPath)) 1024 }}
      {{- fail "[gateway-api.definitions.httpPathModifier] replaceFullPath: expected at most 1024 characters" }}
    {{- end }}
  {{- end }}

  {{- /* replacePrefixMatch（string，可选）: 前缀路径替换值，最长 1024 字符；与 replaceFullPath 互斥。 */ -}}
  {{- $replacePrefixMatch := include "base.string.normalize" (include "base.get" (list . "replacePrefixMatch")) | trim }}
  {{- if $replacePrefixMatch }}
    {{- if gt (len (splitList "" $replacePrefixMatch)) 1024 }}
      {{- fail "[gateway-api.definitions.httpPathModifier] replacePrefixMatch: expected at most 1024 characters" }}
    {{- end }}
  {{- end }}
  {{- if and $replaceFullPath $replacePrefixMatch }}
    {{- fail "[gateway-api.definitions.httpPathModifier] replaceFullPath: mutually exclusive with replacePrefixMatch" }}
  {{- end }}

  {{- include "base.field" (list "type" $type "base.string" $allowed) }}
  {{- if $replaceFullPath }}
    {{- include "base.field" (list "replaceFullPath" (quote $replaceFullPath) "base.rawString") }}
  {{- end }}
  {{- if $replacePrefixMatch }}
    {{- include "base.field" (list "replacePrefixMatch" (quote $replacePrefixMatch) "base.rawString") }}
  {{- end }}
{{- end }}


{{- /*
  把 HTTPPathModifier 路径段简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.HTTP_ROUTE.PATH_MODIFIER 匹配 @<type>[<value>]；type 只接受 ReplaceFullPath 或 ReplacePrefixMatch（大小写不敏感）。
    - type 非空时写入；value 去除首尾空白后非空时按 type 写入 replaceFullPath 或 replacePrefixMatch，空 value 不写入替换字段。
    - 不校验枚举与长度，由 gateway-api.definitions.httpPathModifier 负责。

  边界: 只解析已解码的路径段简写；格式不匹配时中断。

  入参: dict，包含字段路径 key 与路径段字符串 value。
  返回值: HTTPPathModifier 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.httpPathModifier.normalize" (dict "key" "requestRedirect.path" "value" "@ReplacePrefixMatch[/new]") }}
*/ -}}
{{- define "gateway-api.definitions.httpPathModifier.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.HTTP_ROUTE.PATH_MODIFIER }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.httpPathModifier] %s: invalid HTTPPathModifier %q. Expected @ReplaceFullPath[...] or @ReplacePrefixMatch[...]" $key $value) }}
  {{- end }}
  {{- $_type := mustRegexReplaceAll $pattern $value "$1" | trim }}
  {{- $_replace := mustRegexReplaceAll $pattern $value "$2" | trim }}
  {{- $modifier := dict "type" $_type }}
  {{- if $_replace }}
    {{- $_fieldKey := ternary "replaceFullPath" "replacePrefixMatch" (eq (lower $_type) "replacefullpath") }}
    {{- $_ := set $modifier $_fieldKey $_replace }}
  {{- end }}
  {{- toYaml $modifier }}
{{- end }}
