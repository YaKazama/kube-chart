{{- /*
  渲染腾讯云 TKE ProxyProtocol 字段片段。

  行为 (按 API 字段顺序):
    - enable (boolean, 可选): 显式 true/false 输出；缺失、null、空字符串或空白时省略。

  边界:
    - 只输出 enable，不包含 proxyProtocol 父键；未提供 enable 时返回空内容。
    - 除 enable 及其同级别名以外的入参字段静默忽略。

  入参: ProxyProtocol 对象 map，可包含 enable。

  返回值: 可嵌入 L4Listener.proxyProtocol 的 YAML 字段片段；非法输入中断渲染。

  示例:
    {{- include "tencent.tke.definitions.proxyProtocol" (dict "enable" false) }}
*/ -}}
{{- define "tencent.tke.definitions.proxyProtocol" -}}
  {{- /* enable（boolean，可选）: 是否开启 ProxyProtocol；显式 true/false 输出。 */ -}}
  {{- $enable := include "base.scalar.bool" (include "base.get" (list . "enable") | trim) }}
  {{- if $enable }}
    {{- include "base.field" (list "enable" $enable "base.bool") }}
  {{- end }}
{{- end }}
