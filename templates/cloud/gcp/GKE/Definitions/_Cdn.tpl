{{- /*
  渲染 GCP GKE CDN 字段片段。

  行为 (按字段顺序):
    - cacheMode (string, 可选): 枚举 CACHE_ALL_STATIC、USE_ORIGIN_HEADERS、FORCE_CACHE_ALL，大小写不敏感归一化为官方拼写。
    - cachePolicy (CachePolicy, 可选): 委托 cdnCachePolicy 渲染。
    - clientTtl (integer, 可选): 客户端 TTL。
    - defaultTtl (integer, 可选): 默认 TTL。
    - enabled (boolean, 必填): 显式 true/false 输出。
    - maxTtl (integer, 可选): 最大 TTL。
    - negativeCaching (boolean, 可选): 显式 true/false 输出。
    - negativeCachingPolicy (NegativeCachingPolicy, 可选): 委托 cdnNegativeCachingPolicy 渲染。
    - requestCoalescing (boolean, 可选): 显式 true/false 输出。
    - serveWhileStale (integer, 可选): 响应过期后继续提供服务的时间。
    - signedUrlCacheMaxAgeSec (integer, 可选): 可缓存响应的最长时间。
    - signedUrlKeys (SignedUrlKeys, 可选): 委托 cdnSignedUrlKeys 渲染。

  边界: 只输出当前层字段；enabled 缺失、枚举或类型非法、子模板输出非法时中断；可选字段缺失、null、空字符串或空白省略；未定义键忽略。

  入参: CDN 原生对象 map。

  返回值: CDN 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.cdn" (dict "enabled" true "cacheMode" "CACHE_ALL_STATIC") }}
*/ -}}
{{- define "gcp.gke.definitions.cdn" -}}
  {{- /* cacheMode (string, 可选): 缓存模式枚举。 */ -}}
  {{- $cacheMode := include "base.string.normalize" (include "base.get" (list . "cacheMode")) | trim }}
  {{- if $cacheMode }}
    {{- $cacheModes := list "CACHE_ALL_STATIC" "USE_ORIGIN_HEADERS" "FORCE_CACHE_ALL" }}
    {{- $cacheMode = include "base.string.enum" (list $cacheMode $cacheModes) }}
    {{- include "base.field" (list "cacheMode" $cacheMode "base.string" $cacheModes) }}
  {{- end }}

  {{- /* cachePolicy (CachePolicy, 可选): 缓存键策略。 */ -}}
  {{- $_cachePolicyRaw := include "base.get" (list . "cachePolicy") }}
  {{- $_cachePolicyParsed := $_cachePolicyRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_cachePolicyParsed) "true") (not (kindIs "map" $_cachePolicyParsed)) }}
    {{- $_cachePolicyScalar := include "base.scalar" $_cachePolicyRaw | fromYaml }}
    {{- if not (and (eq $_cachePolicyScalar.kind "string") (eq (trim $_cachePolicyScalar.value) "")) }}
      {{- fail "[gcp.gke.definitions.cdn] cachePolicy: must be object type" }}
    {{- end }}
  {{- else if $_cachePolicyParsed }}
    {{- $_cachePolicyChild := include "gcp.gke.definitions.cdnCachePolicy" $_cachePolicyParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_cachePolicyChild) "true" }}
      {{- fail "[gcp.gke.definitions.cdn] cachePolicy: invalid YAML output from gcp.gke.definitions.cdnCachePolicy" }}
    {{- end }}
    {{- if not (kindIs "map" $_cachePolicyChild) }}
      {{- fail "[gcp.gke.definitions.cdn] cachePolicy: must be object type" }}
    {{- end }}
    {{- if $_cachePolicyChild }}
      {{- include "base.field" (list "cachePolicy" $_cachePolicyChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* clientTtl (integer, 可选): 客户端 TTL（秒）。 */ -}}
  {{- $_clientTtlRaw := include "base.get" (list . "clientTtl") }}
  {{- $_clientTtlScalar := include "base.scalar" $_clientTtlRaw | fromYaml }}
  {{- $clientTtl := "" }}
  {{- if not (or (eq $_clientTtlScalar.kind "invalid") (and (eq $_clientTtlScalar.kind "string") (eq (trim $_clientTtlScalar.value) ""))) }}
    {{- $clientTtl = include "base.scalar.int" $_clientTtlRaw | trim }}
  {{- end }}
  {{- if $clientTtl }}
    {{- include "base.field" (list "clientTtl" (int $clientTtl) "base.int") }}
  {{- end }}

  {{- /* defaultTtl (integer, 可选): 默认 TTL（秒）。 */ -}}
  {{- $_defaultTtlRaw := include "base.get" (list . "defaultTtl") }}
  {{- $_defaultTtlScalar := include "base.scalar" $_defaultTtlRaw | fromYaml }}
  {{- $defaultTtl := "" }}
  {{- if not (or (eq $_defaultTtlScalar.kind "invalid") (and (eq $_defaultTtlScalar.kind "string") (eq (trim $_defaultTtlScalar.value) ""))) }}
    {{- $defaultTtl = include "base.scalar.int" $_defaultTtlRaw | trim }}
  {{- end }}
  {{- if $defaultTtl }}
    {{- include "base.field" (list "defaultTtl" (int $defaultTtl) "base.int") }}
  {{- end }}

  {{- /* enabled (boolean, 必填): 是否启用 Cloud CDN。 */ -}}
  {{- $enabled := include "base.scalar.bool" (include "base.get" (list . "enabled" (dict "required" true)) | trim) }}
  {{- if not $enabled }}
    {{- fail "[gcp.gke.definitions.cdn] enabled: required boolean field must not be empty" }}
  {{- end }}
  {{- include "base.field" (list "enabled" $enabled "base.bool") }}

  {{- /* maxTtl (integer, 可选): 最大 TTL（秒）。 */ -}}
  {{- $_maxTtlRaw := include "base.get" (list . "maxTtl") }}
  {{- $_maxTtlScalar := include "base.scalar" $_maxTtlRaw | fromYaml }}
  {{- $maxTtl := "" }}
  {{- if not (or (eq $_maxTtlScalar.kind "invalid") (and (eq $_maxTtlScalar.kind "string") (eq (trim $_maxTtlScalar.value) ""))) }}
    {{- $maxTtl = include "base.scalar.int" $_maxTtlRaw | trim }}
  {{- end }}
  {{- if $maxTtl }}
    {{- include "base.field" (list "maxTtl" (int $maxTtl) "base.int") }}
  {{- end }}

  {{- /* negativeCaching (boolean, 可选): 是否启用负缓存。 */ -}}
  {{- $negativeCaching := include "base.scalar.bool" (include "base.get" (list . "negativeCaching") | trim) }}
  {{- if $negativeCaching }}
    {{- include "base.field" (list "negativeCaching" $negativeCaching "base.bool") }}
  {{- end }}

  {{- /* negativeCachingPolicy (NegativeCachingPolicy, 可选): 负缓存策略。 */ -}}
  {{- $_negativeCachingPolicyRaw := include "base.get" (list . "negativeCachingPolicy") }}
  {{- $_negativeCachingPolicyParsed := $_negativeCachingPolicyRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_negativeCachingPolicyParsed) "true") (not (kindIs "map" $_negativeCachingPolicyParsed)) }}
    {{- $_negativeCachingPolicyScalar := include "base.scalar" $_negativeCachingPolicyRaw | fromYaml }}
    {{- if not (and (eq $_negativeCachingPolicyScalar.kind "string") (eq (trim $_negativeCachingPolicyScalar.value) "")) }}
      {{- fail "[gcp.gke.definitions.cdn] negativeCachingPolicy: must be object type" }}
    {{- end }}
  {{- else if $_negativeCachingPolicyParsed }}
    {{- $_negativeCachingPolicyChild := include "gcp.gke.definitions.cdnNegativeCachingPolicy" $_negativeCachingPolicyParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_negativeCachingPolicyChild) "true" }}
      {{- fail "[gcp.gke.definitions.cdn] negativeCachingPolicy: invalid YAML output from gcp.gke.definitions.cdnNegativeCachingPolicy" }}
    {{- end }}
    {{- if not (kindIs "map" $_negativeCachingPolicyChild) }}
      {{- fail "[gcp.gke.definitions.cdn] negativeCachingPolicy: must be object type" }}
    {{- end }}
    {{- if $_negativeCachingPolicyChild }}
      {{- include "base.field" (list "negativeCachingPolicy" $_negativeCachingPolicyChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* requestCoalescing (boolean, 可选): 是否启用请求折叠。 */ -}}
  {{- $requestCoalescing := include "base.scalar.bool" (include "base.get" (list . "requestCoalescing") | trim) }}
  {{- if $requestCoalescing }}
    {{- include "base.field" (list "requestCoalescing" $requestCoalescing "base.bool") }}
  {{- end }}

  {{- /* serveWhileStale (integer, 可选): 响应过期后继续提供过时版本的时间（秒）。 */ -}}
  {{- $_serveWhileStaleRaw := include "base.get" (list . "serveWhileStale") }}
  {{- $_serveWhileStaleScalar := include "base.scalar" $_serveWhileStaleRaw | fromYaml }}
  {{- $serveWhileStale := "" }}
  {{- if not (or (eq $_serveWhileStaleScalar.kind "invalid") (and (eq $_serveWhileStaleScalar.kind "string") (eq (trim $_serveWhileStaleScalar.value) ""))) }}
    {{- $serveWhileStale = include "base.scalar.int" $_serveWhileStaleRaw | trim }}
  {{- end }}
  {{- if $serveWhileStale }}
    {{- include "base.field" (list "serveWhileStale" (int $serveWhileStale) "base.int") }}
  {{- end }}

  {{- /* signedUrlCacheMaxAgeSec (integer, 可选): 可缓存响应的最长时间（秒）。 */ -}}
  {{- $_signedUrlCacheMaxAgeSecRaw := include "base.get" (list . "signedUrlCacheMaxAgeSec") }}
  {{- $_signedUrlCacheMaxAgeSecScalar := include "base.scalar" $_signedUrlCacheMaxAgeSecRaw | fromYaml }}
  {{- $signedUrlCacheMaxAgeSec := "" }}
  {{- if not (or (eq $_signedUrlCacheMaxAgeSecScalar.kind "invalid") (and (eq $_signedUrlCacheMaxAgeSecScalar.kind "string") (eq (trim $_signedUrlCacheMaxAgeSecScalar.value) ""))) }}
    {{- $signedUrlCacheMaxAgeSec = include "base.scalar.int" $_signedUrlCacheMaxAgeSecRaw | trim }}
  {{- end }}
  {{- if $signedUrlCacheMaxAgeSec }}
    {{- include "base.field" (list "signedUrlCacheMaxAgeSec" (int $signedUrlCacheMaxAgeSec) "base.int") }}
  {{- end }}

  {{- /* signedUrlKeys (SignedUrlKeys, 可选): 签名网址密钥配置。 */ -}}
  {{- $_signedUrlKeysRaw := include "base.get" (list . "signedUrlKeys") }}
  {{- $_signedUrlKeysParsed := $_signedUrlKeysRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_signedUrlKeysParsed) "true") (not (kindIs "map" $_signedUrlKeysParsed)) }}
    {{- $_signedUrlKeysScalar := include "base.scalar" $_signedUrlKeysRaw | fromYaml }}
    {{- if not (and (eq $_signedUrlKeysScalar.kind "string") (eq (trim $_signedUrlKeysScalar.value) "")) }}
      {{- fail "[gcp.gke.definitions.cdn] signedUrlKeys: must be object type" }}
    {{- end }}
  {{- else if $_signedUrlKeysParsed }}
    {{- $_signedUrlKeysChild := include "gcp.gke.definitions.cdnSignedUrlKeys" $_signedUrlKeysParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_signedUrlKeysChild) "true" }}
      {{- fail "[gcp.gke.definitions.cdn] signedUrlKeys: invalid YAML output from gcp.gke.definitions.cdnSignedUrlKeys" }}
    {{- end }}
    {{- if not (kindIs "map" $_signedUrlKeysChild) }}
      {{- fail "[gcp.gke.definitions.cdn] signedUrlKeys: must be object type" }}
    {{- end }}
    {{- if $_signedUrlKeysChild }}
      {{- include "base.field" (list "signedUrlKeys" $_signedUrlKeysChild "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
