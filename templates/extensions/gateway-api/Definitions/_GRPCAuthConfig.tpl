{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GRPCAuthConfig 字段片段。

  行为 (按 API 字段顺序):
    - allowedHeaders (string array，可选): 接受字符串数组或空格/逗号分隔字符串，拆分后去除首尾空白并丢弃空段，数组元素必须为非空字符串；归一化后去重并最多保留 64 项；缺失、null、空白或清洗后为空时省略。

  边界: 只接收 GRPCAuthConfig 对象 map；非数组/字符串类型、数组元素非字符串或为空、数量超限时中断。
  入参: GRPCAuthConfig 对象 map，可包含 allowedHeaders。
  返回值: 不含父键的 GRPCAuthConfig YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.grpcAuthConfig" (dict "allowedHeaders" (list "authorization" "x-request-id")) }}
*/ -}}
{{- define "gateway-api.definitions.grpcAuthConfig" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* allowedHeaders（string array，可选）: 数组或空格/逗号分隔字符串归一化为去重列表，最多 64 项。 */ -}}
  {{- $_raw := include "base.get" (list . "allowedHeaders") }}
  {{- if ne (trim $_raw) "" }}
    {{- $_parsed := $_raw | fromYamlArray }}
    {{- $headers := list }}
    {{- if ne (include "base.isFromYamlArrayError" $_parsed) "true" }}
      {{- range $_i, $_item := $_parsed }}
        {{- if not (kindIs "string" $_item) }}
          {{- fail (printf "[gateway-api.definitions.grpcAuthConfig] allowedHeaders[%d]: expected string type, got '%s'" $_i (kindOf $_item)) }}
        {{- end }}
        {{- $_value := trim $_item }}
        {{- if not $_value }}
          {{- fail (printf "[gateway-api.definitions.grpcAuthConfig] allowedHeaders[%d]: must not be empty" $_i) }}
        {{- end }}
        {{- $headers = mustAppend $headers $_value }}
      {{- end }}
    {{- else }}
      {{- $_text := include "base.string.normalize" (trim $_raw) | trim }}
      {{- if $_text }}
        {{- $headers = include "base.slice.cleanup" (list $_text $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
      {{- end }}
    {{- end }}
    {{- $headers = mustUniq $headers }}
    {{- if gt (len $headers) 64 }}
      {{- fail "[gateway-api.definitions.grpcAuthConfig] allowedHeaders: expected at most 64 entries" }}
    {{- end }}
    {{- if $headers }}
      {{- include "base.field" (list "allowedHeaders" $headers "base.slice") }}
    {{- end }}
  {{- end }}
{{- end }}
