{{- /*
  渲染 RootCA 字段片段。

  行为 (按 CRD schema 字段顺序):
    - configMap (string, 可选): 引用的 ConfigMap 名称。
    - secret (string, 可选): 引用的 Secret 名称。

  边界:
    - 只输出 RootCA 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - secret 与 configMap 不可同时设置，否则中断渲染。
    - 本模板失败消息使用 [traefik.definitions.rootCA] 前缀；委托 base.* 时保留其自身前缀。

  入参: RootCA map。

  返回值: RootCA 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.rootCA" (dict "configMap" "example") }}
*/ -}}
{{- define "traefik.definitions.rootCA" -}}
  {{- /* configMap（string, 可选）: 引用的 ConfigMap 名称。 */ -}}
  {{- $configMap := include "base.string.normalize" (include "base.get" (list . "configMap")) | trim }}

  {{- /* secret（string, 可选）: 引用的 Secret 名称；与 configMap 不可同时设置。 */ -}}
  {{- $secret := include "base.string.normalize" (include "base.get" (list . "secret")) | trim }}
  {{- if and $configMap $secret }}
    {{- fail "[traefik.definitions.rootCA] secret: must not be set together with configMap" }}
  {{- end }}
  {{- if $configMap }}
    {{- include "base.field" (list "configMap" $configMap) }}
  {{- end }}
  {{- if $secret }}
    {{- include "base.field" (list "secret" $secret) }}
  {{- end }}
{{- end }}
