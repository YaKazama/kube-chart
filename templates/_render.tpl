{{- /*
  按目标模板名称调用命名模板；调用方传入值时先将其原样注入 `.Context`，值省略或为 nil 时保持上下文不变。

  行为:
    - 入参为 list [目标模板名称, 上下文, 值]；目标模板名称必须为非空 string，上下文必须为 map，值可省略且不做类型限制。
    - 值存在且非 nil 时原样写入上下文的 `.Context`，包括 `false`、`0`、空字符串和空集合；值省略或为 nil 时跳过写入，保留原有键。
    - 随后以同一上下文调用目标命名模板。

  边界: 只负责参数校验与 .Context 注入；不拷贝上下文（同模板内重复使用时由调用方避免依赖残留状态），不解析路径、不做取值恢复，不修改目标模板行为；非法入参时中断渲染。

  入参: list [目标模板名称 string, 上下文 map, 值]；值可省略。

  返回值: 目标命名模板的渲染结果。

  示例:
    {{- include "chart.render" (list "apps.deployment" . .Values.Deployment) }}
*/ -}}
{{- define "chart.render" -}}
  {{- /* Step 1: 参数校验 */ -}}
  {{- if not (kindIs "slice" .) }}
    {{- fail (printf "[chart.render] parameter: must be slice type, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- $len := len . }}
  {{- if or (lt $len 2) (gt $len 3) }}
    {{- fail (printf "[chart.render] parameter: expected 2 or 3 elements (template, context, value), got '%d'" $len) }}
  {{- end }}

  {{- $template := index . 0 }}
  {{- if not (kindIs "string" $template) }}
    {{- fail (printf "[chart.render] parameter 0 (template): must be string type, got '%s'" (kindOf $template)) }}
  {{- end }}
  {{- if eq $template "" }}
    {{- fail "[chart.render] parameter 0 (template): must not be empty" }}
  {{- end }}
  {{- $ctx := index . 1 }}
  {{- if not (kindIs "map" $ctx) }}
    {{- fail (printf "[chart.render] parameter 1 (context): must be map type, got '%s'" (kindOf $ctx)) }}
  {{- end }}

  {{- /* Step 2: 值非 nil 时注入 .Context（false/0/空串等假值也注入），省略或 nil 时跳过写入 */ -}}
  {{- if ge $len 3 }}
    {{- $value := index . 2 }}
    {{- if not (kindIs "invalid" $value) }}
      {{- $_ := set $ctx "Context" $value }}
    {{- end }}
  {{- end }}

  {{- /* Step 3: 调用目标模板 */ -}}
  {{- include $template $ctx }}
{{- end }}
