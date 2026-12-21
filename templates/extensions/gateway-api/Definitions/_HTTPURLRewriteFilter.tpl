{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPURLRewriteFilter 字段片段。

  行为 (按 API 字段顺序):
    - hostname (PreciseHostname，可选): 去除首尾空白并转小写，长度 1～253 字符且匹配 PreciseHostname；缺失或空白时省略。
    - path (HTTPPathModifier，可选): 委托 gateway-api.definitions.httpPathModifier 渲染；缺失或空白时省略。

  边界: 只接收已归一化的 HTTPURLRewriteFilter 对象 map，不接受字符串简写；字符串简写由 gateway-api.definitions.httpURLRewriteFilter.normalize 归一化；字段类型、枚举、范围或子模板输出非法时中断。
  入参: HTTPURLRewriteFilter 对象 map，可包含 hostname 与 path。
  返回值: 不含父键的 HTTPURLRewriteFilter YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.httpURLRewriteFilter" (dict "hostname" "new.example.com" "path" (dict "type" "ReplacePrefixMatch" "replacePrefixMatch" "/new")) }}
*/ -}}
{{- define "gateway-api.definitions.httpURLRewriteFilter" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* hostname（PreciseHostname，可选）: 去除首尾空白并转小写，校验非空、长度与格式。 */ -}}
  {{- $hostname := include "base.string.normalize" (include "base.get" (list . "hostname")) | trim | lower }}
  {{- if $hostname }}
    {{- if or (gt (len $hostname) 253) (not (mustRegexMatch $const.GATEWAY.BACKEND_TLS_POLICY.PRECISE_HOSTNAME $hostname)) }}
      {{- fail "[gateway-api.definitions.httpURLRewriteFilter] hostname: expected a PreciseHostname of 1 to 253 characters" }}
    {{- end }}
  {{- end }}

  {{- /* path（HTTPPathModifier，可选）: 仅接受对象，委托 gateway-api.definitions.httpPathModifier 校验并渲染。 */ -}}
  {{- $path := dict }}
  {{- $_pathRaw := include "base.get" (list . "path") }}
  {{- if ne (trim $_pathRaw) "" }}
    {{- $_pathParsed := $_pathRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_pathParsed) "true" }}
      {{- fail "[gateway-api.definitions.httpURLRewriteFilter] path: must be object type" }}
    {{- end }}
    {{- if not (kindIs "map" $_pathParsed) }}
      {{- fail "[gateway-api.definitions.httpURLRewriteFilter] path: must be object type" }}
    {{- end }}
    {{- $_pathRendered := include "gateway-api.definitions.httpPathModifier" $_pathParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_pathRendered) "true" }}
      {{- fail "[gateway-api.definitions.httpURLRewriteFilter] path: gateway-api.definitions.httpPathModifier returned invalid YAML" }}
    {{- end }}
    {{- if empty $_pathRendered }}
      {{- fail "[gateway-api.definitions.httpURLRewriteFilter] path: gateway-api.definitions.httpPathModifier returned empty output" }}
    {{- end }}
    {{- $path = $_pathRendered }}
  {{- end }}

  {{- if $hostname }}
    {{- include "base.field" (list "hostname" (quote $hostname) "base.rawString") }}
  {{- end }}
  {{- if $path }}
    {{- include "base.field" (list "path" $path "base.map") }}
  {{- end }}
{{- end }}


{{- /*
  把 HTTPURLRewriteFilter 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.HTTP_ROUTE.URL_REWRITE 匹配 [hostname][@<path type>[<value>]]。
    - hostname 非空时写入；路径段委托 gateway-api.definitions.httpPathModifier.normalize 解析为 path 对象。
    - 不校验 hostname 格式与路径内容，由 gateway-api.definitions.httpURLRewriteFilter 负责。

  边界: 只解析已解码的字符串简写；格式不匹配、路径段非法或未产生任何字段时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: HTTPURLRewriteFilter 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.httpURLRewriteFilter.normalize" (dict "key" "filters[0].urlRewrite" "value" "new.example.com@ReplacePrefixMatch[/new]") }}
*/ -}}
{{- define "gateway-api.definitions.httpURLRewriteFilter.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.HTTP_ROUTE.URL_REWRITE }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.httpURLRewriteFilter] %s: invalid HTTPURLRewriteFilter %q. Expected [hostname][@<path type>[<value>]]" $key $value) }}
  {{- end }}
  {{- $rewrite := dict }}
  {{- $_hostname := mustRegexReplaceAll $pattern $value "$1" | trim }}
  {{- if $_hostname }}
    {{- $_ := set $rewrite "hostname" $_hostname }}
  {{- end }}
  {{- $_pathSegment := mustRegexReplaceAll $pattern $value "$2" | trim }}
  {{- if $_pathSegment }}
    {{- $_path := include "gateway-api.definitions.httpPathModifier.normalize" (dict "key" (printf "%s.path" $key) "value" $_pathSegment) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_path) "true" }}
      {{- fail (printf "[gateway-api.definitions.httpURLRewriteFilter] %s: gateway-api.definitions.httpPathModifier.normalize returned invalid YAML" $key) }}
    {{- end }}
    {{- $_ := set $rewrite "path" $_path }}
  {{- end }}
  {{- if not $rewrite }}
    {{- fail (printf "[gateway-api.definitions.httpURLRewriteFilter] %s: urlRewrite shorthand must not be empty" $key) }}
  {{- end }}
  {{- toYaml $rewrite }}
{{- end }}
