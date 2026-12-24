{{- /*
  渲染 GCP GKE CachePolicy 字段片段。

  行为 (按字段顺序):
    - includeHost (boolean, 可选): 显式 true/false 输出，缺失或空白省略。
    - includeProtocol (boolean, 可选): 显式 true/false 输出，缺失或空白省略。
    - includeQueryString (boolean, 可选): 显式 true/false 输出，缺失或空白省略。
    - queryStringBlacklist (string array, 可选): 去除首尾空白且非空时输出。
    - queryStringWhitelist (string array, 可选): 去除首尾空白且非空时输出。

  边界: 只输出当前层字段；黑名单与白名单同时非空时中断；布尔、数组或元素类型非法、元素为空时中断；未定义键忽略。

  入参: CachePolicy 原生对象 map，可包含 includeHost、includeProtocol、includeQueryString、queryStringBlacklist 与 queryStringWhitelist。

  返回值: CachePolicy 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.definitions.cdnCachePolicy" (dict "includeHost" true "queryStringBlacklist" (list "debug")) }}
*/ -}}
{{- define "gcp.gke.definitions.cdnCachePolicy" -}}
  {{- /* includeHost (boolean, 可选): 是否将请求主机名纳入缓存键。 */ -}}
  {{- $includeHost := include "base.scalar.bool" (include "base.get" (list . "includeHost") | trim) }}
  {{- if $includeHost }}
    {{- include "base.field" (list "includeHost" $includeHost "base.bool") }}
  {{- end }}

  {{- /* includeProtocol (boolean, 可选): 是否将请求协议纳入缓存键。 */ -}}
  {{- $includeProtocol := include "base.scalar.bool" (include "base.get" (list . "includeProtocol") | trim) }}
  {{- if $includeProtocol }}
    {{- include "base.field" (list "includeProtocol" $includeProtocol "base.bool") }}
  {{- end }}

  {{- /* includeQueryString (boolean, 可选): 是否将查询字符串纳入缓存键。 */ -}}
  {{- $includeQueryString := include "base.scalar.bool" (include "base.get" (list . "includeQueryString") | trim) }}
  {{- if $includeQueryString }}
    {{- include "base.field" (list "includeQueryString" $includeQueryString "base.bool") }}
  {{- end }}

  {{- /* queryStringBlacklist (string array, 可选): 从缓存键中排除的查询参数名称列表。 */ -}}
  {{- $queryStringBlacklist := list }}
  {{- $_queryStringBlacklistRaw := include "base.get" (list . "queryStringBlacklist") }}
  {{- $_queryStringBlacklistParsed := $_queryStringBlacklistRaw | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_queryStringBlacklistParsed) "true" }}
    {{- $_queryStringBlacklistScalar := include "base.scalar" $_queryStringBlacklistRaw | fromYaml }}
    {{- if not (and (eq $_queryStringBlacklistScalar.kind "string") (eq (trim $_queryStringBlacklistScalar.value) "")) }}
      {{- fail "[gcp.gke.definitions.cdnCachePolicy] queryStringBlacklist: must be string array" }}
    {{- end }}
  {{- else }}
    {{- range $_item := $_queryStringBlacklistParsed }}
      {{- if not (kindIs "string" $_item) }}
        {{- fail "[gcp.gke.definitions.cdnCachePolicy] queryStringBlacklist: each item must be string" }}
      {{- end }}
      {{- $_itemTrimmed := trim $_item }}
      {{- if eq $_itemTrimmed "" }}
        {{- fail "[gcp.gke.definitions.cdnCachePolicy] queryStringBlacklist: item must not be empty" }}
      {{- end }}
      {{- $queryStringBlacklist = mustAppend $queryStringBlacklist $_itemTrimmed }}
    {{- end }}
  {{- end }}

  {{- /* queryStringWhitelist (string array, 可选): 包含在缓存键中的查询参数名称列表。 */ -}}
  {{- $queryStringWhitelist := list }}
  {{- $_queryStringWhitelistRaw := include "base.get" (list . "queryStringWhitelist") }}
  {{- $_queryStringWhitelistParsed := $_queryStringWhitelistRaw | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_queryStringWhitelistParsed) "true" }}
    {{- $_queryStringWhitelistScalar := include "base.scalar" $_queryStringWhitelistRaw | fromYaml }}
    {{- if not (and (eq $_queryStringWhitelistScalar.kind "string") (eq (trim $_queryStringWhitelistScalar.value) "")) }}
      {{- fail "[gcp.gke.definitions.cdnCachePolicy] queryStringWhitelist: must be string array" }}
    {{- end }}
  {{- else }}
    {{- range $_item := $_queryStringWhitelistParsed }}
      {{- if not (kindIs "string" $_item) }}
        {{- fail "[gcp.gke.definitions.cdnCachePolicy] queryStringWhitelist: each item must be string" }}
      {{- end }}
      {{- $_itemTrimmed := trim $_item }}
      {{- if eq $_itemTrimmed "" }}
        {{- fail "[gcp.gke.definitions.cdnCachePolicy] queryStringWhitelist: item must not be empty" }}
      {{- end }}
      {{- $queryStringWhitelist = mustAppend $queryStringWhitelist $_itemTrimmed }}
    {{- end }}
  {{- end }}

  {{- if and $queryStringBlacklist $queryStringWhitelist }}
    {{- fail "[gcp.gke.definitions.cdnCachePolicy] queryStringBlacklist: must not be set together with queryStringWhitelist" }}
  {{- end }}
  {{- if $queryStringBlacklist }}
    {{- include "base.field" (list "queryStringBlacklist" $queryStringBlacklist "base.slice") }}
  {{- end }}
  {{- if $queryStringWhitelist }}
    {{- include "base.field" (list "queryStringWhitelist" $queryStringWhitelist "base.slice") }}
  {{- end }}
{{- end }}
