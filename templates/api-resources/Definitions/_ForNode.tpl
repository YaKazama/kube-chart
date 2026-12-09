{{- /*
  渲染 Kubernetes ForNode 字段片段。

  行为:
    - name (string, 可选): 经 base.get 与 base.string.normalize 解码并 trim；为空时不输出；非空时按 Kubernetes Node 命名规则校验后以带引号标量输出。

  边界:
    - 只输出 name，不包含 ForNode 父键。
    - 入参必须为原生 map。
    - name 不是 string 时由 base.string.normalize 中断；非空但不符合 RFC 1123 子域名时由 base.rfc 中断。

  入参: 上下文 map，由父级传入单个 ForNode 项，可包含 name。

  返回值: ForNode YAML 字段片段；name 为空时为空内容。

  示例:
    {{- include "definitions.forNode" (dict "name" "node-a") }}
*/ -}}
{{- define "definitions.forNode" -}}
  {{- /* name（string, 可选）: 空值跳过；非空时按 Node 命名规则校验后渲染。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if $name }}
    {{- include "base.field" (list "name" (include "base.rfc" (list $name "1123sub")) "quote") }}
  {{- end }}
{{- end }}
