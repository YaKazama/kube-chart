{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPRouteRetry 字段片段。

  行为 (按 API 字段顺序):
    - codes (HTTPRouteRetryStatusCode array，可选): 整数数组，每项 400～599，归一化后去重；空结果省略。
    - attempts (integer，可选): 不小于 0 的整数，显式 0 保留；缺失或空白时省略。
    - backoff (Duration，可选): 匹配 Gateway API Duration 格式；缺失或空白时省略。

  边界: 只接收 HTTPRouteRetry 对象 map，或由 gateway-api.definitions.httpRouteRetry.normalize 归一化的对象；数组类型、状态码范围、整数范围或 Duration 格式非法时中断。
  入参: HTTPRouteRetry 对象 map，可包含 codes、attempts 与 backoff。
  返回值: 不含父键的 HTTPRouteRetry YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.httpRouteRetry" (dict "codes" (list 500 502) "attempts" 2 "backoff" "1s") }}
*/ -}}
{{- define "gateway-api.definitions.httpRouteRetry" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* codes（HTTPRouteRetryStatusCode array，可选）: 400～599 整数数组，去重后保留非空结果。 */ -}}
  {{- $_codesParsed := include "base.get" (list . "codes") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_codesParsed) "true" }}
    {{- fail "[gateway-api.definitions.httpRouteRetry] codes: must be integer array type" }}
  {{- end }}
  {{- $codes := list }}
  {{- range $_item := $_codesParsed }}
    {{- $_code := int (include "base.int" $_item) }}
    {{- $_code = int (include "base.int.range" (list $_code 400 599)) }}
    {{- $codes = mustAppend $codes $_code }}
  {{- end }}
  {{- $codes = mustUniq $codes }}

  {{- /* attempts（integer，可选）: 重试次数，不小于 0，显式 0 保留。 */ -}}
  {{- $attemptsText := include "base.scalar.int" (trim (include "base.get" (list . "attempts"))) }}
  {{- $attempts := 0 }}
  {{- if ne $attemptsText "" }}
    {{- $attempts = int (include "base.int.range" (list (int $attemptsText) 0)) }}
  {{- end }}

  {{- /* backoff（Duration，可选）: 重试间隔基础时长，匹配 Duration 格式。 */ -}}
  {{- $backoff := include "base.string.normalize" (include "base.get" (list . "backoff")) | trim }}
  {{- if $backoff }}
    {{- if not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.DURATION $backoff) }}
      {{- fail "[gateway-api.definitions.httpRouteRetry] backoff: expected a duration matching the Gateway API Duration format, e.g. 1s" }}
    {{- end }}
  {{- end }}

  {{- if $codes }}
    {{- include "base.field" (list "codes" $codes "base.slice") }}
  {{- end }}
  {{- if ne $attemptsText "" }}
    {{- include "base.field" (list "attempts" $attempts "base.int") }}
  {{- end }}
  {{- if $backoff }}
    {{- include "base.field" (list "backoff" (quote $backoff) "base.rawString") }}
  {{- end }}
{{- end }}


{{- /*
  把 HTTPRouteRetry 字符串简写归一化为对象 map。

  行为:
    - 使用 GATEWAY.HTTP_ROUTE.RETRY 匹配 [attempts] [backoff] codes (codes, ...)；codes 关键字与括号内容必填。
    - codes 括号内按逗号与空白拆分为非空状态码文本列表，空段时中断。
    - codes 前只有一段时，匹配 Duration 格式的作为 backoff，其余作为 attempts；两段时依次为 attempts 与 backoff。
    - 不校验整数范围与 Duration 格式，由 gateway-api.definitions.httpRouteRetry 负责。

  边界: 只解析已解码的字符串简写；格式不匹配、codes 为空或含空段时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: HTTPRouteRetry 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.httpRouteRetry.normalize" (dict "key" "retry" "value" "2 1s codes (500, 502)") }}
*/ -}}
{{- define "gateway-api.definitions.httpRouteRetry.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $pattern := $const.GATEWAY.HTTP_ROUTE.RETRY }}
  {{- if not (mustRegexMatch $pattern $value) }}
    {{- fail (printf "[gateway-api.definitions.httpRouteRetry] %s: invalid HTTPRouteRetry %q. Expected [attempts] [backoff] codes (codes, ...)" $key $value) }}
  {{- end }}
  {{- $_first := mustRegexReplaceAll $pattern $value "$1" | trim }}
  {{- $_second := mustRegexReplaceAll $pattern $value "$2" | trim }}
  {{- $_codesRaw := mustRegexReplaceAll $pattern $value "$3" | trim }}
  {{- if not $_codesRaw }}
    {{- fail (printf "[gateway-api.definitions.httpRouteRetry] %s: codes (...) must contain at least one status code" $key) }}
  {{- end }}
  {{- $codes := list }}
  {{- range $_part := mustRegexSplit $const.SPLIT.COMMA $_codesRaw -1 }}
    {{- $_chunk := trim $_part }}
    {{- if not $_chunk }}
      {{- fail (printf "[gateway-api.definitions.httpRouteRetry] %s: codes (...) must not contain empty entries" $key) }}
    {{- end }}
    {{- range $_code := mustRegexSplit $const.SPLIT.SPACE $_chunk -1 }}
      {{- $_token := trim $_code }}
      {{- if not $_token }}
        {{- fail (printf "[gateway-api.definitions.httpRouteRetry] %s: codes (...) must not contain empty entries" $key) }}
      {{- end }}
      {{- $codes = mustAppend $codes $_token }}
    {{- end }}
  {{- end }}
  {{- if not $codes }}
    {{- fail (printf "[gateway-api.definitions.httpRouteRetry] %s: codes (...) must contain at least one status code" $key) }}
  {{- end }}
  {{- $retry := dict "codes" $codes }}
  {{- if and $_first $_second }}
    {{- $_ := set $retry "attempts" $_first }}
    {{- $_ := set $retry "backoff" $_second }}
  {{- else if $_first }}
    {{- if mustRegexMatch $const.GATEWAY.GRPC_ROUTE.DURATION $_first }}
      {{- $_ := set $retry "backoff" $_first }}
    {{- else }}
      {{- $_ := set $retry "attempts" $_first }}
    {{- end }}
  {{- else if $_second }}
    {{- if mustRegexMatch $const.GATEWAY.GRPC_ROUTE.DURATION $_second }}
      {{- $_ := set $retry "backoff" $_second }}
    {{- else }}
      {{- $_ := set $retry "attempts" $_second }}
    {{- end }}
  {{- end }}
  {{- toYaml $retry }}
{{- end }}
