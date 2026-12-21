{{- /*
  渲染 gateway.networking.k8s.io/v1 的 HTTPAuthConfig 字段片段。

  行为 (按 API 字段顺序):
    - path (string，可选): 去除首尾空白后最多 1024 字符且匹配路径字符集；缺失或空白时省略。
    - allowedHeaders (string array，可选): 接受字符串数组或空格/逗号分隔字符串，拆分后去除首尾空白并丢弃空段，数组元素必须为非空字符串；归一化后去重并最多保留 64 项。
    - allowedResponseHeaders (string array，可选): 同上并最多 64 项；大小写不敏感拒绝 Content-Length、Transfer-Encoding、TE、Connection、Keep-Alive、Upgrade、Proxy-Connection、Trailer、HTTP2-Settings、Expect、Host、Authority、:authority、Proxy-Authenticate 与 Proxy-Authorization。

  边界: 只接收 HTTPAuthConfig 对象 map；字段类型、长度、列表格式、数量、被禁止的响应头或不被接受的输入时中断。
  入参: HTTPAuthConfig 对象 map，可包含 path、allowedHeaders 与 allowedResponseHeaders。
  返回值: 不含父键的 HTTPAuthConfig YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.httpAuthConfig" (dict "path" "/auth" "allowedHeaders" "authorization x-request-id" "allowedResponseHeaders" "x-user") }}
*/ -}}
{{- define "gateway-api.definitions.httpAuthConfig" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* path（string，可选）: 去除首尾空白后最多 1024 字符并匹配路径字符集。 */ -}}
  {{- $path := include "base.string.normalize" (include "base.get" (list . "path")) | trim }}
  {{- if $path }}
    {{- if gt (len (splitList "" $path)) 1024 }}
      {{- fail "[gateway-api.definitions.httpAuthConfig] path: expected at most 1024 characters" }}
    {{- end }}
    {{- if not (mustRegexMatch $const.GATEWAY.HTTP_ROUTE.AUTH_PATH $path) }}
      {{- fail "[gateway-api.definitions.httpAuthConfig] path: expected a valid prefix path" }}
    {{- end }}
  {{- end }}

  {{- /* allowedHeaders（string array，可选）: 数组或空格/逗号分隔字符串归一化为去重列表，最多 64 项。 */ -}}
  {{- $_allowedRaw := include "base.get" (list . "allowedHeaders") }}
  {{- $allowedHeaders := list }}
  {{- if ne (trim $_allowedRaw) "" }}
    {{- $_parsed := $_allowedRaw | fromYamlArray }}
    {{- if ne (include "base.isFromYamlArrayError" $_parsed) "true" }}
      {{- range $_i, $_item := $_parsed }}
        {{- if not (kindIs "string" $_item) }}
          {{- fail (printf "[gateway-api.definitions.httpAuthConfig] allowedHeaders[%d]: expected string type, got '%s'" $_i (kindOf $_item)) }}
        {{- end }}
        {{- $_value := trim $_item }}
        {{- if not $_value }}
          {{- fail (printf "[gateway-api.definitions.httpAuthConfig] allowedHeaders[%d]: must not be empty" $_i) }}
        {{- end }}
        {{- $allowedHeaders = mustAppend $allowedHeaders $_value }}
      {{- end }}
    {{- else }}
      {{- $_text := include "base.string.normalize" (trim $_allowedRaw) | trim }}
      {{- if $_text }}
        {{- $allowedHeaders = include "base.slice.cleanup" (list $_text $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
      {{- end }}
    {{- end }}
    {{- $allowedHeaders = mustUniq $allowedHeaders }}
    {{- if gt (len $allowedHeaders) 64 }}
      {{- fail "[gateway-api.definitions.httpAuthConfig] allowedHeaders: expected at most 64 entries" }}
    {{- end }}
  {{- end }}

  {{- /* allowedResponseHeaders（string array，可选）: 数组或空格/逗号分隔字符串归一化为去重列表，拒绝被禁止的控制头，最多 64 项。 */ -}}
  {{- $_responseRaw := include "base.get" (list . "allowedResponseHeaders") }}
  {{- $allowedResponseHeaders := list }}
  {{- if ne (trim $_responseRaw) "" }}
    {{- $_parsed := $_responseRaw | fromYamlArray }}
    {{- if ne (include "base.isFromYamlArrayError" $_parsed) "true" }}
      {{- range $_i, $_item := $_parsed }}
        {{- if not (kindIs "string" $_item) }}
          {{- fail (printf "[gateway-api.definitions.httpAuthConfig] allowedResponseHeaders[%d]: expected string type, got '%s'" $_i (kindOf $_item)) }}
        {{- end }}
        {{- $_value := trim $_item }}
        {{- if not $_value }}
          {{- fail (printf "[gateway-api.definitions.httpAuthConfig] allowedResponseHeaders[%d]: must not be empty" $_i) }}
        {{- end }}
        {{- $allowedResponseHeaders = mustAppend $allowedResponseHeaders $_value }}
      {{- end }}
    {{- else }}
      {{- $_text := include "base.string.normalize" (trim $_responseRaw) | trim }}
      {{- if $_text }}
        {{- $allowedResponseHeaders = include "base.slice.cleanup" (list $_text $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
      {{- end }}
    {{- end }}
    {{- $allowedResponseHeaders = mustUniq $allowedResponseHeaders }}
    {{- if gt (len $allowedResponseHeaders) 64 }}
      {{- fail "[gateway-api.definitions.httpAuthConfig] allowedResponseHeaders: expected at most 64 entries" }}
    {{- end }}
    {{- $forbidden := list "content-length" "transfer-encoding" "te" "connection" "keep-alive" "upgrade" "proxy-connection" "trailer" "http2-settings" "expect" "host" "authority" ":authority" "proxy-authenticate" "proxy-authorization" }}
    {{- range $_i, $_item := $allowedResponseHeaders }}
      {{- if has (lower $_item) $forbidden }}
        {{- fail (printf "[gateway-api.definitions.httpAuthConfig] allowedResponseHeaders[%d]: forbidden header '%s'" $_i $_item) }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- if $path }}
    {{- include "base.field" (list "path" (quote $path) "base.rawString") }}
  {{- end }}
  {{- if $allowedHeaders }}
    {{- include "base.field" (list "allowedHeaders" $allowedHeaders "base.slice") }}
  {{- end }}
  {{- if $allowedResponseHeaders }}
    {{- include "base.field" (list "allowedResponseHeaders" $allowedResponseHeaders "base.slice") }}
  {{- end }}
{{- end }}
