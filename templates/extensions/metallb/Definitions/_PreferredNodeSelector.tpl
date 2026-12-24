{{- /*
  渲染 MetalLB PreferredNodeSelector 字段片段。

  行为 (按 MetalLB API 文档字段顺序):
    - preference (LabelSelector, 必填): 缺失、null 或空对象中断；非 map 中断；委托 definitions.labelSelector 渲染。
    - weight (integer, 必填): 缺失或 null 中断；必须位于闭区间 1-100，越界由 base.int.range 中断。

  边界:
    - 只输出当前层字段，未声明键静默忽略。
    - preference 的 matchLabels 非空要求与标签键语法由 definitions.labelSelector 承担。
    - weight 不接受小数，接受整数或十进制整数字符串。

  入参: PreferredNodeSelector 项 map，包含 preference 与 weight。

  返回值: 可嵌入 preferredNodeSelectors 元素的 YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "metallb.definitions.preferredNodeSelector" (dict "preference" (dict "matchLabels" (dict "tier" "worker")) "weight" 100) }}
*/ -}}
{{- define "metallb.definitions.preferredNodeSelector" -}}
  {{- /* preference（LabelSelector, 必填）: 缺失、null 或空对象中断，委托 definitions.labelSelector 渲染。 */ -}}
  {{- $_preferenceRaw := include "base.get" (list . "preference" (dict "required" true)) }}
  {{- $_preferenceParsed := $_preferenceRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_preferenceParsed) "true" }}
    {{- fail "[metallb.definitions.preferredNodeSelector] preference: must be map type" }}
  {{- end }}
  {{- if not (kindIs "map" $_preferenceParsed) }}
    {{- fail "[metallb.definitions.preferredNodeSelector] preference: must be map type" }}
  {{- end }}
  {{- $preference := include "definitions.labelSelector" $_preferenceParsed | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $preference) "true" }}
    {{- fail "[metallb.definitions.preferredNodeSelector] preference: definitions.labelSelector returned invalid YAML" }}
  {{- end }}
  {{- if empty $preference }}
    {{- fail "[metallb.definitions.preferredNodeSelector] preference: definitions.labelSelector returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "preference" $preference "base.map") }}

  {{- /* weight（integer, 必填）: 缺失或 null 中断，闭区间 1-100。 */ -}}
  {{- $_weightRaw := include "base.get" (list . "weight" (dict "required" true)) }}
  {{- $_weightText := include "base.scalar.int" (list $_weightRaw true) }}
  {{- $weight := int (include "base.int.range" (list (int (include "base.signedInt" $_weightText)) 1 100)) }}
  {{- include "base.field" (list "weight" $weight "base.int") }}
{{- end }}
