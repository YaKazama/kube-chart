{{- /*
  渲染 DefaultCertificate 字段片段。

  行为 (按 CRD schema 字段顺序):
    - secretName (string, 必填): 所引用 Kubernetes Secret 的名称，用于指定证书。

  边界:
    - 只输出 DefaultCertificate 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.defaultCertificate] 前缀；委托 base.* 时保留其自身前缀。

  入参: DefaultCertificate map。

  返回值: DefaultCertificate 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.defaultCertificate" (dict "secretName" "example") }}
*/ -}}
{{- define "traefik.definitions.defaultCertificate" -}}
  {{- /* secretName（string, 必填）: 所引用 Kubernetes Secret 的名称，用于指定证书。 */ -}}
  {{- $secretName := include "base.string.normalize" (include "base.get" (list . "secretName")) | trim }}
  {{- if not $secretName }}
    {{- fail "[traefik.definitions.defaultCertificate] secretName: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "secretName" $secretName) }}
{{- end }}
