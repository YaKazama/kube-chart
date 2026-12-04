{{- /*
  渲染 Kubernetes SuccessPolicy 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - rules (SuccessPolicyRule array, 必填): 1 - 20 个规则；按输入顺序逐项委托 definitions.successPolicyRule，结果必须为可解析 map；委托前把 completions 注入每个规则元素。

  边界:
    - 只输出 rules，不输出 successPolicy 父键、apiVersion 或 kind。
    - 入参是父级已归一化的 map，本模板不解析字符串简写；同级 rulesAlias 由 base.get 默认识别。
    - rules 缺失、为 null、为空数组、不是 array 或数量不在 1 - 20 时中断；元素不是 map 时中断。
    - 每个元素以自身为上下文委托，不包装、不拆分；委托结果为无效 YAML 时中断，不跳过该元素。
    - completions 用于向规则传递索引上界；同级 completionsAlias 由 base.get 默认识别，缺失时不注入，由子模板按 1 处理。
    - 本模板不判断委托结果的内容是否为空，该保证由 definitions.successPolicyRule 的契约承担。
    - 本模板主动产生的失败消息使用 [definitions.successPolicy] 前缀并携带 rules 或 rules[<index>] 路径；definitions.successPolicyRule 的失败消息保持其自身前缀。
    - 除 rules、completions 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，必须包含以下字段:
    - completions (integer, 可选)         索引上界，透传给每个规则元素
    - rules       (SuccessPolicyRule array, 必填) 按顺序求值的成功规则，最多 20 个

  返回值: 可嵌入 successPolicy 下的 SuccessPolicy YAML 字段片段，恒含 rules；非法入参中断渲染。

  示例:
    {{- include "definitions.successPolicy" (dict "rules" (list (dict "succeededCount" 1))) }}
*/ -}}
{{- define "definitions.successPolicy" -}}
  {{- /* rules（SuccessPolicyRule array, 必填）: base.get 以必填模式取值并默认识别同级别名，fromYamlArray 恢复后先排除解析错误；数量不在 1-20 时中断，completions 归一化一次后逐项注入规则副本，再委托 definitions.successPolicyRule 并只做解析保护，最终由 base.slice 输出。 */ -}}
  {{- $_rules := include "base.get" (list . "rules" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_rules) "true" }}
    {{- fail "[definitions.successPolicy] rules: must be array type" }}
  {{- end }}
  {{- $count := len $_rules }}
  {{- if or (lt $count 1) (gt $count 20) }}
    {{- fail (printf "[definitions.successPolicy] rules: must contain 1-20 items, got '%d'" $count) }}
  {{- end }}

  {{- $rules := list }}
  {{- $completions := include "base.get" (list . "completions") | trim }}
  {{- if $completions }}
    {{- $completions = int (include "base.int" $completions) }}
  {{- end }}
  {{- range $index, $_rule := $_rules }}
    {{- if not (kindIs "map" $_rule) }}
      {{- fail (printf "[definitions.successPolicy] rules[%d]: must be map type, got '%s'" $index (kindOf $_rule)) }}
    {{- end }}
    {{- $_ruleCtx := mustDeepCopy $_rule }}
    {{- if $completions }}
      {{- $_ := set $_ruleCtx "completions" $completions }}
    {{- end }}
    {{- $_rendered := include "definitions.successPolicyRule" $_ruleCtx | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[definitions.successPolicy] rules[%d]: definitions.successPolicyRule returned invalid YAML" $index) }}
    {{- end }}
    {{- $rules = mustAppend $rules $_rendered }}
  {{- end }}

  {{- include "base.field" (list "rules" $rules "base.slice") }}
{{- end }}
