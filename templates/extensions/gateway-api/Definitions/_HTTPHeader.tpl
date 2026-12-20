{{- /*
  渲染 gateway.networking.k8s.io/v1 的单个 HTTPHeader。

  行为 (按 API 字段顺序):
    - name (HTTPHeaderName，必填): 去除首尾空白后须为 1～256 字符的合法 header 名称。
    - value (string，必填): 去除首尾空白后须为 1～4096 字符。

  边界: 只接收对象 map，不接受字符串简写；字段缺失、为空、超长、类型非法或格式不符时中断。
  入参: HTTPHeader 对象 map，包含必填 name 与 value。
  返回值: 不含列表标记的 HTTPHeader YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.httpHeader" (dict "name" "X-Foo" "value" "bar") }}
*/ -}}
{{- define "gateway-api.definitions.httpHeader" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $header := . }}

  {{- /* name（HTTPHeaderName，必填）: 合法 header 名称，最长 256 字符。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list $header "name" (dict "required" true))) | trim }}
  {{- if or (not $name) (gt (len (splitList "" $name)) 256) (not (mustRegexMatch $const.GATEWAY.GRPC_ROUTE.HEADER_NAME $name)) }}
    {{- fail "[gateway-api.definitions.httpHeader] name: expected a valid header name of 1 to 256 characters" }}
  {{- end }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* value（string，必填）: 去除首尾空白后 1～4096 字符。 */ -}}
  {{- $value := include "base.string.normalize" (include "base.get" (list $header "value" (dict "required" true))) | trim }}
  {{- if or (not $value) (gt (len (splitList "" $value)) 4096) }}
    {{- fail "[gateway-api.definitions.httpHeader] value: expected a value of 1 to 4096 characters" }}
  {{- end }}
  {{- include "base.field" (list "value" (quote $value) "base.rawString") }}
{{- end }}
