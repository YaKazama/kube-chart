{{- /*
  渲染 ContentType 字段片段。

  行为 (按 CRD schema 字段顺序):
    - autoDetect (boolean, 可选): 后端未设置 `Content-Type` 时，是否根据响应内容自动推导。已弃用：Content-Type 中间件仅用于开启内容类型检 测，请移除该选项。

  边界:
    - 只输出 ContentType 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.contentType] 前缀；委托 base.* 时保留其自身前缀。

  入参: ContentType map。

  返回值: ContentType 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.contentType" (dict "autoDetect" true) }}
*/ -}}
{{- define "traefik.definitions.contentType" -}}
  {{- /* autoDetect（boolean, 可选）: 后端未设置 `Content-Type` 时，是否根据响应内容自动推导。已弃用：Content-Type 中间件仅用于开启内容类型检 测，请移除该选项。 */ -}}
  {{- $autoDetect := include "base.scalar.bool" (include "base.get" (list . "autoDetect") | trim) }}
  {{- if $autoDetect }}
    {{- include "base.field" (list "autoDetect" $autoDetect "base.bool") }}
  {{- end }}
{{- end }}
