{{- /*
  渲染 BGPInterfaceOptions 字段片段。

  行为:
    - name (string, 必填): 网络接口名。

  边界:
    - 只输出 interface 字段片段，不输出外层结构；未知字段忽略。
    - name 缺失或为空时中断渲染；本模板失败消息使用 [cilium.definitions.bgpInterfaceOptions] 前缀；委托 base.* 时保留其自身前缀。

  入参: BGPInterfaceOptions map。

  返回值: BGPInterfaceOptions 的 YAML 字段片段。

  示例:
    {{- include "cilium.definitions.bgpInterfaceOptions" (dict "name" "eth0") }}
*/ -}}
{{- define "cilium.definitions.bgpInterfaceOptions" -}}
  {{- /* name（string, 必填）: 网络接口名。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[cilium.definitions.bgpInterfaceOptions] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name) }}
{{- end }}
