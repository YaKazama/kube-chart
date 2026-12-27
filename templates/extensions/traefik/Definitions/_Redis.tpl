{{- /*
  渲染 redis 字段片段。

  行为 (按 CRD schema 字段顺序):
    - db (integer, 可选): 连接 Redis 后要选择的数据库编号。
    - dialTimeout (integer 或 string, 可选): 建立新连接的超时时间，默认 5 秒。
    - endpoints (string array, 可选): 单个地址或 seed 列表形式的 `host:port` 地址，默认 `["localhost:6379"]`。
    - maxActiveConns (integer, 可选): 给定时间点连接池分配的最大连接数，默认 0 表示不限制。
    - minIdleConns (integer, 可选): 最小空闲连接数，默认 0 表示空闲连接不会被关闭。
    - poolSize (integer, 可选): 初始 socket 连接数。连接池用尽时会继续创建新连接，可用 maxActiveConns 限制。默认 0 表示按 runtime.GOMAXPROCS 为每个可用 CPU 分配 10 个连接。
    - readTimeout (integer 或 string, 可选): socket 读操作超时，默认 3 秒。
    - secret (string, 可选): 保存 Redis 凭据的 Kubernetes Secret 名称。
    - tls (TLS, 可选): TLS 相关配置，包括 CA、证书与密钥，可用文件路径或文件内容提供。
    - writeTimeout (integer 或 string, 可选): socket 写操作超时，默认 3 秒。

  边界:
    - 只输出 redis 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.redis] 前缀；委托 base.* 时保留其自身前缀。

  入参: redis map。

  返回值: redis 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.redis" (dict "db" 1) }}
*/ -}}
{{- define "traefik.definitions.redis" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* db（integer, 可选）: 连接 Redis 后要选择的数据库编号。 */ -}}
  {{- $_dbRaw := include "base.get" (list . "db" (dict "allowEmpty" false)) | trim }}
  {{- if $_dbRaw }}
    {{- $_dbScalar := include "base.scalar" $_dbRaw | fromYaml }}
    {{- $_dbText := $_dbRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_dbRaw }}
      {{- $_dbText = $_dbRaw }}

    {{- else if eq $_dbScalar.kind "string" }}
      {{- $_dbText = trim $_dbScalar.value }}

    {{- else if or (eq $_dbScalar.kind "int") (eq $_dbScalar.kind "int64") (eq $_dbScalar.kind "float64") }}
      {{- $_dbText = $_dbScalar.value }}

    {{- else if ne $_dbScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.redis] db: must be integer type, got '%s'" $_dbScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_dbText) }}
      {{- fail (printf "[traefik.definitions.redis] db: must be integer type, got '%s'" $_dbText) }}
    {{- end }}
    {{- $db := int (include "base.signedInt" $_dbText) }}
    {{- include "base.field" (list "db" $db "base.int") }}
  {{- end }}

  {{- /* dialTimeout（integer 或 string, 可选）: 建立新连接的超时时间，默认 5 秒。 */ -}}
  {{- $_dialTimeoutRaw := include "base.get" (list . "dialTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_dialTimeoutRaw }}
    {{- $_dialTimeoutScalar := include "base.scalar" $_dialTimeoutRaw | fromYaml }}
    {{- if or (eq $_dialTimeoutScalar.kind "int") (eq $_dialTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "dialTimeout" (int (include "base.signedInt" $_dialTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_dialTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_dialTimeoutScalar.value) }}
      {{- include "base.field" (list "dialTimeout" (int (include "base.signedInt" $_dialTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_dialTimeoutScalar.kind "string" }}
      {{- $dialTimeout := trim $_dialTimeoutScalar.value }}
      {{- if $dialTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $dialTimeout) }}
          {{- fail (printf "[traefik.definitions.redis] dialTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $dialTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $dialTimeout }}
          {{- include "base.field" (list "dialTimeout" $dialTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "dialTimeout" $dialTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.redis] dialTimeout: must be integer or string type, got '%s'" $_dialTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* endpoints（string array, 可选）: 单个地址或 seed 列表形式的 `host:port` 地址，默认 `["localhost:6379"]`。 */ -}}
  {{- $_endpointsParsed := include "base.get" (list . "endpoints") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_endpointsParsed) "true" }}
    {{- fail "[traefik.definitions.redis] endpoints: must be array type" }}
  {{- end }}
  {{- $endpoints := list }}
  {{- range $index, $_item := $_endpointsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.redis] endpoints[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $endpoints = mustAppend $endpoints (trim $_item) }}
  {{- end }}
  {{- if $endpoints }}
    {{- include "base.field" (list "endpoints" $endpoints "base.slice") }}
  {{- end }}

  {{- /* maxActiveConns（integer, 可选）: 给定时间点连接池分配的最大连接数，默认 0 表示不限制。 */ -}}
  {{- $_maxActiveConnsRaw := include "base.get" (list . "maxActiveConns" (dict "allowEmpty" false)) | trim }}
  {{- if $_maxActiveConnsRaw }}
    {{- $_maxActiveConnsScalar := include "base.scalar" $_maxActiveConnsRaw | fromYaml }}
    {{- $_maxActiveConnsText := $_maxActiveConnsRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_maxActiveConnsRaw }}
      {{- $_maxActiveConnsText = $_maxActiveConnsRaw }}

    {{- else if eq $_maxActiveConnsScalar.kind "string" }}
      {{- $_maxActiveConnsText = trim $_maxActiveConnsScalar.value }}

    {{- else if or (eq $_maxActiveConnsScalar.kind "int") (eq $_maxActiveConnsScalar.kind "int64") (eq $_maxActiveConnsScalar.kind "float64") }}
      {{- $_maxActiveConnsText = $_maxActiveConnsScalar.value }}

    {{- else if ne $_maxActiveConnsScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.redis] maxActiveConns: must be integer type, got '%s'" $_maxActiveConnsScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_maxActiveConnsText) }}
      {{- fail (printf "[traefik.definitions.redis] maxActiveConns: must be integer type, got '%s'" $_maxActiveConnsText) }}
    {{- end }}
    {{- $maxActiveConns := int (include "base.signedInt" $_maxActiveConnsText) }}
    {{- include "base.field" (list "maxActiveConns" $maxActiveConns "base.int") }}
  {{- end }}

  {{- /* minIdleConns（integer, 可选）: 最小空闲连接数，默认 0 表示空闲连接不会被关闭。 */ -}}
  {{- $_minIdleConnsRaw := include "base.get" (list . "minIdleConns" (dict "allowEmpty" false)) | trim }}
  {{- if $_minIdleConnsRaw }}
    {{- $_minIdleConnsScalar := include "base.scalar" $_minIdleConnsRaw | fromYaml }}
    {{- $_minIdleConnsText := $_minIdleConnsRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_minIdleConnsRaw }}
      {{- $_minIdleConnsText = $_minIdleConnsRaw }}

    {{- else if eq $_minIdleConnsScalar.kind "string" }}
      {{- $_minIdleConnsText = trim $_minIdleConnsScalar.value }}

    {{- else if or (eq $_minIdleConnsScalar.kind "int") (eq $_minIdleConnsScalar.kind "int64") (eq $_minIdleConnsScalar.kind "float64") }}
      {{- $_minIdleConnsText = $_minIdleConnsScalar.value }}

    {{- else if ne $_minIdleConnsScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.redis] minIdleConns: must be integer type, got '%s'" $_minIdleConnsScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_minIdleConnsText) }}
      {{- fail (printf "[traefik.definitions.redis] minIdleConns: must be integer type, got '%s'" $_minIdleConnsText) }}
    {{- end }}
    {{- $minIdleConns := int (include "base.signedInt" $_minIdleConnsText) }}
    {{- include "base.field" (list "minIdleConns" $minIdleConns "base.int") }}
  {{- end }}

  {{- /* poolSize（integer, 可选）: 初始 socket 连接数。连接池用尽时会继续创建新连接，可用 maxActiveConns 限制。默认 0 表示按 runtime.GOMAXPROCS 为每个可用 CPU 分配 10 个连接。 */ -}}
  {{- $_poolSizeRaw := include "base.get" (list . "poolSize" (dict "allowEmpty" false)) | trim }}
  {{- if $_poolSizeRaw }}
    {{- $_poolSizeScalar := include "base.scalar" $_poolSizeRaw | fromYaml }}
    {{- $_poolSizeText := $_poolSizeRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_poolSizeRaw }}
      {{- $_poolSizeText = $_poolSizeRaw }}

    {{- else if eq $_poolSizeScalar.kind "string" }}
      {{- $_poolSizeText = trim $_poolSizeScalar.value }}

    {{- else if or (eq $_poolSizeScalar.kind "int") (eq $_poolSizeScalar.kind "int64") (eq $_poolSizeScalar.kind "float64") }}
      {{- $_poolSizeText = $_poolSizeScalar.value }}

    {{- else if ne $_poolSizeScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.redis] poolSize: must be integer type, got '%s'" $_poolSizeScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_poolSizeText) }}
      {{- fail (printf "[traefik.definitions.redis] poolSize: must be integer type, got '%s'" $_poolSizeText) }}
    {{- end }}
    {{- $poolSize := int (include "base.signedInt" $_poolSizeText) }}
    {{- include "base.field" (list "poolSize" $poolSize "base.int") }}
  {{- end }}

  {{- /* readTimeout（integer 或 string, 可选）: socket 读操作超时，默认 3 秒。 */ -}}
  {{- $_readTimeoutRaw := include "base.get" (list . "readTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_readTimeoutRaw }}
    {{- $_readTimeoutScalar := include "base.scalar" $_readTimeoutRaw | fromYaml }}
    {{- if or (eq $_readTimeoutScalar.kind "int") (eq $_readTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "readTimeout" (int (include "base.signedInt" $_readTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_readTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_readTimeoutScalar.value) }}
      {{- include "base.field" (list "readTimeout" (int (include "base.signedInt" $_readTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_readTimeoutScalar.kind "string" }}
      {{- $readTimeout := trim $_readTimeoutScalar.value }}
      {{- if $readTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $readTimeout) }}
          {{- fail (printf "[traefik.definitions.redis] readTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $readTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $readTimeout }}
          {{- include "base.field" (list "readTimeout" $readTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "readTimeout" $readTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.redis] readTimeout: must be integer or string type, got '%s'" $_readTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}

  {{- /* secret（string, 可选）: 保存 Redis 凭据的 Kubernetes Secret 名称。 */ -}}
  {{- $secret := include "base.string.normalize" (include "base.get" (list . "secret")) | trim }}
  {{- if $secret }}
    {{- include "base.field" (list "secret" $secret) }}
  {{- end }}

  {{- /* tls（TLS, 可选）: TLS 相关配置，包括 CA、证书与密钥，可用文件路径或文件内容提供。 */ -}}
  {{- $_tlsRaw := include "base.get" (list . "tls") | trim }}
  {{- if $_tlsRaw }}
    {{- $_tlsParsed := $_tlsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsParsed) "true" }}
      {{- fail "[traefik.definitions.redis] tls: must be object type" }}
    {{- end }}
    {{- $_tlsRendered := include "traefik.definitions.redisTLS" $_tlsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tlsRendered) "true" }}
      {{- fail "[traefik.definitions.redis] tls: traefik.definitions.redisTLS returned invalid YAML" }}
    {{- end }}
    {{- if $_tlsRendered }}
      {{- include "base.field" (list "tls" $_tlsRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* writeTimeout（integer 或 string, 可选）: socket 写操作超时，默认 3 秒。 */ -}}
  {{- $_writeTimeoutRaw := include "base.get" (list . "writeTimeout" (dict "allowEmpty" false)) | trim }}
  {{- if $_writeTimeoutRaw }}
    {{- $_writeTimeoutScalar := include "base.scalar" $_writeTimeoutRaw | fromYaml }}
    {{- if or (eq $_writeTimeoutScalar.kind "int") (eq $_writeTimeoutScalar.kind "int64") }}
      {{- include "base.field" (list "writeTimeout" (int (include "base.signedInt" $_writeTimeoutScalar.value)) "base.int") }}

    {{- else if and (eq $_writeTimeoutScalar.kind "float64") (mustRegexMatch $_const.TYPES.INT $_writeTimeoutScalar.value) }}
      {{- include "base.field" (list "writeTimeout" (int (include "base.signedInt" $_writeTimeoutScalar.value)) "base.int") }}

    {{- else if eq $_writeTimeoutScalar.kind "string" }}
      {{- $writeTimeout := trim $_writeTimeoutScalar.value }}
      {{- if $writeTimeout }}
        {{- if not (mustRegexMatch $_const.TRAEFIK.DURATION $writeTimeout) }}
          {{- fail (printf "[traefik.definitions.redis] writeTimeout: must match duration pattern (%s), got '%s'" $_const.TRAEFIK.DURATION $writeTimeout) }}
        {{- end }}
        {{- if mustRegexMatch $_const.TYPES.INT $writeTimeout }}
          {{- include "base.field" (list "writeTimeout" $writeTimeout "quote") }}

        {{- else }}
          {{- include "base.field" (list "writeTimeout" $writeTimeout) }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- fail (printf "[traefik.definitions.redis] writeTimeout: must be integer or string type, got '%s'" $_writeTimeoutScalar.kind) }}
    {{- end }}
  {{- end }}
{{- end }}
