{{- /*
  渲染 ClientAuth 字段片段。

  行为 (按 CRD schema 字段顺序):
    - clientAuthType (string, 可选): 要应用的客户端认证类型。
    - secretNames (string array, 可选): 保存证书详情的 Kubernetes Secret 名称列表。

  边界:
    - 只输出 ClientAuth 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.clientAuth] 前缀；委托 base.* 时保留其自身前缀。

  入参: ClientAuth map。

  返回值: ClientAuth 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.clientAuth" (dict "clientAuthType" "NoClientCert") }}
*/ -}}
{{- define "traefik.definitions.clientAuth" -}}
  {{- /* clientAuthType（string, 可选）: 要应用的客户端认证类型。 */ -}}
  {{- $clientAuthTypeAllows := list "NoClientCert" "RequestClientCert" "RequireAnyClientCert" "VerifyClientCertIfGiven" "RequireAndVerifyClientCert" }}
  {{- $clientAuthType := include "base.string.normalize" (include "base.get" (list . "clientAuthType")) | trim }}
  {{- if $clientAuthType }}
    {{- $clientAuthType = include "base.string.enum" (list $clientAuthType $clientAuthTypeAllows) }}
    {{- include "base.field" (list "clientAuthType" $clientAuthType "" $clientAuthTypeAllows) }}
  {{- end }}

  {{- /* secretNames（string array, 可选）: 保存证书详情的 Kubernetes Secret 名称列表。 */ -}}
  {{- $_secretNamesParsed := include "base.get" (list . "secretNames") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_secretNamesParsed) "true" }}
    {{- fail "[traefik.definitions.clientAuth] secretNames: must be array type" }}
  {{- end }}
  {{- $secretNames := list }}
  {{- range $index, $_item := $_secretNamesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[traefik.definitions.clientAuth] secretNames[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $secretNames = mustAppend $secretNames (trim $_item) }}
  {{- end }}
  {{- if $secretNames }}
    {{- include "base.field" (list "secretNames" $secretNames "base.slice") }}
  {{- end }}
{{- end }}
