{{- /*
  渲染 ResponseForwarding 字段片段。

  行为 (按 CRD schema 字段顺序):
    - flushInterval (string, 可选): 复制响应体时向客户端刷新的间隔（毫秒）；负值表示每次写入后立即刷新。当 ReverseProxy 识别为流式响应时忽略 该配置，直接立即刷新。

  边界:
    - 只输出 ResponseForwarding 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.responseForwarding] 前缀；委托 base.* 时保留其自身前缀。

  入参: ResponseForwarding map。

  返回值: ResponseForwarding 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.responseForwarding" (dict "flushInterval" "example") }}
*/ -}}
{{- define "traefik.definitions.responseForwarding" -}}
  {{- /* flushInterval（string, 可选）: 复制响应体时向客户端刷新的间隔（毫秒）；负值表示每次写入后立即刷新。当 ReverseProxy 识别为流式响应时忽略 该配置，直接立即刷新。 */ -}}
  {{- $flushInterval := include "base.string.normalize" (include "base.get" (list . "flushInterval")) | trim }}
  {{- if $flushInterval }}
    {{- include "base.field" (list "flushInterval" $flushInterval) }}
  {{- end }}
{{- end }}
