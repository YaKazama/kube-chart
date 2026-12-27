{{- /*
  渲染 Certificate 字段片段。

  行为 (按 CRD schema 字段顺序):
    - secretName (string, 必填): 所引用 Kubernetes Secret 的名称，用于指定证书。

  边界:
    - 只输出 Certificate 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.certificate] 前缀；委托 base.* 时保留其自身前缀。

  入参: Certificate map。

  返回值: Certificate 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.certificate" (dict "secretName" "example") }}
*/ -}}
{{- define "traefik.definitions.certificate" -}}
  {{- /* secretName（string, 必填）: 所引用 Kubernetes Secret 的名称，用于指定证书。 */ -}}
  {{- $secretName := include "base.string.normalize" (include "base.get" (list . "secretName")) | trim }}
  {{- if not $secretName }}
    {{- fail "[traefik.definitions.certificate] secretName: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "secretName" $secretName) }}
{{- end }}
