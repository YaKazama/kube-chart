{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPRouteTimeouts 字段片段。

  行为 (按 API 字段顺序):
    - request (Duration，可选): 匹配 Gateway API Duration 格式 `^([0-9]{1,5}(h|m|s|ms)){1,4}$`；缺失或空白时省略。
    - backendRequest (Duration，可选): 同上；与 request 同时提供时不得大于 request。

  边界: 只接收 HTTPRouteTimeouts 对象 map，或由 gateway-api.definitions.httpRouteTimeouts.normalize 归一化的对象；字段类型、Duration 格式非法或 backendRequest 大于 request 时中断。
  入参: HTTPRouteTimeouts 对象 map，可包含 request 与 backendRequest。
  返回值: 不含父键的 HTTPRouteTimeouts YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.httpRouteTimeouts" (dict "request" "10s" "backendRequest" "5s") }}
*/ -}}
{{- define "gateway-api.definitions.httpRouteTimeouts" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* request（Duration，可选）: 请求总超时时长，匹配 Duration 格式。 */ -}}
  {{- $request := include "base.string.normalize" (include "base.get" (list . "request")) | trim }}
  {{- if $request }}
    {{- if not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.DURATION $request) }}
      {{- fail "[gateway-api.definitions.httpRouteTimeouts] request: expected a duration matching the Gateway API Duration format, e.g. 10s" }}
    {{- end }}
    {{- include "base.field" (list "request" (quote $request) "base.rawString") }}
  {{- end }}

  {{- /* backendRequest（Duration，可选）: 单个后端请求超时时长，匹配 Duration 格式且不得大于 request。 */ -}}
  {{- $backendRequest := include "base.string.normalize" (include "base.get" (list . "backendRequest")) | trim }}
  {{- if $backendRequest }}
    {{- if not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.DURATION $backendRequest) }}
      {{- fail "[gateway-api.definitions.httpRouteTimeouts] backendRequest: expected a duration matching the Gateway API Duration format, e.g. 5s" }}
    {{- end }}
    {{- if $request }}
      {{- $_epoch := mustToDate "2006-01-02T15:04:05Z07:00" "2000-01-01T00:00:00Z" }}
      {{- $_requestEnd := mustDateModify $request $_epoch }}
      {{- $_backendEnd := mustDateModify $backendRequest $_epoch }}
      {{- if gt $_backendEnd.UnixMilli $_requestEnd.UnixMilli }}
        {{- fail "[gateway-api.definitions.httpRouteTimeouts] backendRequest: must not exceed request" }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "backendRequest" (quote $backendRequest) "base.rawString") }}
  {{- end }}
{{- end }}


{{- /*
  把 HTTPRouteTimeouts 字符串简写归一化为对象 map。

  行为:
    - 按空白或逗号拆分为最多两段，依次映射为 request 与 backendRequest；省略段不写入字段。
    - 不校验 Duration 格式，由 gateway-api.definitions.httpRouteTimeouts 负责。

  边界: 只解析已解码的字符串简写；空输入或超过两段时中断。

  入参: dict，包含字段路径 key 与字符串简写 value。
  返回值: HTTPRouteTimeouts 对象 map 的 YAML 字符串。

  示例:
    {{- include "gateway-api.definitions.httpRouteTimeouts.normalize" (dict "key" "timeouts" "value" "10s 5s") }}
*/ -}}
{{- define "gateway-api.definitions.httpRouteTimeouts.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $key := .key }}
  {{- $value := trim .value }}
  {{- $tokens := mustWithout (mustRegexSplit $const.SPLIT.SPACE_COMMA $value -1) "" }}
  {{- if not $tokens }}
    {{- fail (printf "[gateway-api.definitions.httpRouteTimeouts] %s: invalid HTTPRouteTimeouts %q. Expected [request] [backendRequest]" $key $value) }}
  {{- end }}
  {{- if gt (len $tokens) 2 }}
    {{- fail (printf "[gateway-api.definitions.httpRouteTimeouts] %s: invalid HTTPRouteTimeouts %q. Expected [request] [backendRequest]" $key $value) }}
  {{- end }}
  {{- $timeouts := dict "request" (trim (index $tokens 0)) }}
  {{- if ge (len $tokens) 2 }}
    {{- $_ := set $timeouts "backendRequest" (trim (index $tokens 1)) }}
  {{- end }}
  {{- toYaml $timeouts }}
{{- end }}
