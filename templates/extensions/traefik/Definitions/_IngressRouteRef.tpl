{{- /*
  渲染 IngressRouteRef 字段片段。

  行为 (按 CRD schema 字段顺序):
    - name (string, 必填): 资源名称（RFC 1123 子域名）。
    - namespace (string, 可选): 所引用 IngressRoute 资源所在命名空间。

  边界:
    - 只输出 IngressRouteRef 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.ingressRouteRef] 前缀；委托 base.* 时保留其自身前缀。

  入参: IngressRouteRef map。

  返回值: IngressRouteRef 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.ingressRouteRef" (dict "name" "example") }}
*/ -}}
{{- define "traefik.definitions.ingressRouteRef" -}}
  {{- /* name（string, 必填）: 资源名称（RFC 1123 子域名）。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if not $name }}
    {{- fail "[traefik.definitions.ingressRouteRef] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name) }}

  {{- /* namespace（string, 可选）: 所引用 IngressRoute 资源所在命名空间。 */ -}}
  {{- $namespace := include "base.string.normalize" (include "base.get" (list . "namespace")) | trim }}
  {{- if $namespace }}
    {{- include "base.field" (list "namespace" $namespace) }}
  {{- end }}
{{- end }}
