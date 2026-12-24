{{- /*
  渲染 BGPUnnumbered 字段片段。

  行为:
    - interface (string, 必填): 未编号接口名，长度必须位于 1–255。

  边界:
    - 只输出 BGPUnnumbered 字段片段，不输出外层结构；未知字段忽略。
    - interface 缺失、为空或超过 255 字符时中断渲染。
    - 本模板失败消息使用 [cilium.definitions.bgpUnnumbered] 前缀；委托 base.* 时保留其自身前缀。

  入参: BGPUnnumbered map。

  返回值: BGPUnnumbered 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.bgpUnnumbered" (dict "interface" "eth1") }}
*/ -}}
{{- define "cilium.definitions.bgpUnnumbered" -}}
  {{- /* interface（string, 必填）: 未编号接口名。 */ -}}
  {{- $interface := include "base.string.normalize" (include "base.get" (list . "interface" (dict "required" true))) | trim }}
  {{- if not $interface }}
    {{- fail "[cilium.definitions.bgpUnnumbered] interface: required field is missing or empty" }}
  {{- end }}
  {{- if gt (len $interface) 255 }}
    {{- fail (printf "[cilium.definitions.bgpUnnumbered] interface: '%s' exceeds 255 characters" $interface) }}
  {{- end }}
  {{- include "base.field" (list "interface" $interface) }}
{{- end }}
