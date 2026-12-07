{{- /*
  渲染 Kubernetes NodeSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - podCIDR       (string, 可选): 非空时以带引号标量输出。
    - podCIDRs      (string array, 可选): 逐元素校验 string，再经 base.slice.cleanup 按逗号拆分、去空并去重后输出。
    - providerID    (string, 可选): 非空时以带引号标量输出。
    - taints        (Taint array, 可选): 逐项委托 definitions.taint 渲染，空结果丢弃并按完整结构去重后输出。
    - unschedulable (boolean, 可选): 显式提供时输出，false 同样生效。

  边界:
    - 只输出当前层字段，不输出 spec 父键、apiVersion、kind、metadata 或 status。
    - configSource、externalID 与其他未列出的字段静默忽略。
    - 所有字段不生效时输出空内容，不中断渲染。
    - podCIDRs 非数组、元素非 string 或去重后超过 2 个元素、taints 非数组或元素非对象、definitions.taint 返回非法 YAML 时中断渲染。
    - definitions.taint 仅作为名称依赖，本模板不创建该子模板。

  入参: 父级 include 透传的上下文 map，可包含 NodeSpec 字段以及 Files、Values、Context。

  返回值: 可嵌入 spec 下的 NodeSpec YAML 字段片段。

  示例:
    {{- include "core.nodeSpec" . }}
*/ -}}
{{- define "core.nodeSpec" -}}
  {{- /* podCIDR（string, 可选）: 按 YAML 标量解码并 trim，非空时输出。 */ -}}
  {{- $podCIDR := include "base.string.normalize" (include "base.get" (list . "podCIDR")) | trim }}
  {{- if $podCIDR }}
    {{- include "base.field" (list "podCIDR" $podCIDR "quote") }}
  {{- end }}

  {{- /* podCIDRs（string array, 可选）: 恢复为 array 后逐元素执行 string 门禁，再委托 base.slice.cleanup 按逗号拆分、去空并去重；去重后超过 2 个元素时中断。 */ -}}
  {{- $_podCIDRsRaw := include "base.get" (list . "podCIDRs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_podCIDRsRaw) "true" }}
    {{- fail "[core.nodeSpec] podCIDRs: must be array type" }}
  {{- end }}
  {{- range $_cidr := $_podCIDRsRaw }}
    {{- if not (kindIs "string" $_cidr) }}
      {{- fail (printf "[core.nodeSpec] podCIDRs: elements must be strings, got '%v' (%s)" $_cidr (kindOf $_cidr)) }}
    {{- end }}
  {{- end }}
  {{- $_const := include "base.env" "" | fromYaml }}
  {{- $podCIDRs := include "base.slice.cleanup" (list $_podCIDRsRaw $_const.SPLIT.COMMA) | fromYamlArray }}
  {{- if gt (len $podCIDRs) 2 }}
    {{- fail "[core.nodeSpec] podCIDRs: must contain at most 2 entries" }}
  {{- end }}
  {{- if $podCIDRs }}
    {{- include "base.field" (list "podCIDRs" $podCIDRs "base.slice") }}
  {{- end }}

  {{- /* providerID（string, 可选）: 按 YAML 标量解码并 trim，非空时输出。 */ -}}
  {{- $providerID := include "base.string.normalize" (include "base.get" (list . "providerID")) | trim }}
  {{- if $providerID }}
    {{- include "base.field" (list "providerID" $providerID "quote") }}
  {{- end }}

  {{- /* taints（Taint array, 可选）: 逐项以自身为上下文委托，丢弃空结果并按完整结构去重。 */ -}}
  {{- $_taintsRaw := include "base.get" (list . "taints") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_taintsRaw) "true" }}
    {{- fail "[core.nodeSpec] taints: must be array type" }}
  {{- end }}
  {{- $taints := list }}
  {{- range $_entry := $_taintsRaw }}
    {{- if not (kindIs "map" $_entry) }}
      {{- fail "[core.nodeSpec] taints: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.taint" $_entry | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[core.nodeSpec] taints: invalid YAML output from definitions.taint" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $taints = mustAppend $taints $_rendered }}
    {{- end }}
  {{- end }}
  {{- $taints = mustUniq $taints }}
  {{- if $taints }}
    {{- include "base.field" (list "taints" $taints "base.slice") }}
  {{- end }}

  {{- /* unschedulable（boolean, 可选）: 按 YAML 标量归一化，显式 false 同样输出。 */ -}}
  {{- $_unschedulable := include "base.scalar.bool" (include "base.get" (list . "unschedulable") | trim) }}
  {{- if $_unschedulable }}
    {{- include "base.field" (list "unschedulable" $_unschedulable "base.bool") }}
  {{- end }}
{{- end }}
