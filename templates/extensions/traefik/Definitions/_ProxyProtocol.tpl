{{- /*
  渲染 ProxyProtocol 字段片段。

  行为 (按 CRD schema 字段顺序):
    - version (integer, 可选): 使用的 PROXY Protocol 版本。

  边界:
    - 只输出 ProxyProtocol 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.proxyProtocol] 前缀；委托 base.* 时保留其自身前缀。

  入参: ProxyProtocol map。

  返回值: ProxyProtocol 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.proxyProtocol" (dict "version" 1) }}
*/ -}}
{{- define "traefik.definitions.proxyProtocol" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* version（integer, 可选）: 使用的 PROXY Protocol 版本。 */ -}}
  {{- $_versionRaw := include "base.get" (list . "version" (dict "allowEmpty" false)) | trim }}
  {{- if $_versionRaw }}
    {{- $_versionScalar := include "base.scalar" $_versionRaw | fromYaml }}
    {{- $_versionText := $_versionRaw }}
    {{- if mustRegexMatch $_const.TYPES.INT $_versionRaw }}
      {{- $_versionText = $_versionRaw }}

    {{- else if eq $_versionScalar.kind "string" }}
      {{- $_versionText = trim $_versionScalar.value }}

    {{- else if or (eq $_versionScalar.kind "int") (eq $_versionScalar.kind "int64") (eq $_versionScalar.kind "float64") }}
      {{- $_versionText = $_versionScalar.value }}

    {{- else if ne $_versionScalar.kind "invalid" }}
      {{- fail (printf "[traefik.definitions.proxyProtocol] version: must be integer type, got '%s'" $_versionScalar.kind) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.TYPES.INT $_versionText) }}
      {{- fail (printf "[traefik.definitions.proxyProtocol] version: must be integer type, got '%s'" $_versionText) }}
    {{- end }}
    {{- $version := int (include "base.signedInt" $_versionText) }}
    {{- if or (lt $version 1) (gt $version 2) }}
      {{- fail (printf "[traefik.definitions.proxyProtocol] version: must be in range 1-2, got '%d'" $version) }}
    {{- end }}
    {{- $_ := include "base.int.range" (list $version 1 2) }}
    {{- include "base.field" (list "version" $version "base.int") }}
  {{- end }}
{{- end }}
