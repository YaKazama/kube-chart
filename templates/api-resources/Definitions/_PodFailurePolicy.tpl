{{- /*
  渲染 Kubernetes PodFailurePolicy 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - rules (PodFailurePolicyRule array, 必填): 1 - 20 个规则；按输入顺序逐项委托 definitions.podFailurePolicyRule，结果必须为非空 map。

  边界:
    - 只输出 rules，不输出 status、apiVersion 或 kind。
    - 入参是父级已归一化的 map，本模板不解析字符串简写；同级 rulesAlias 由 base.get 默认识别。
    - rules 缺失、为 null、为空数组、不是 array 或元素超过 20 个时中断；元素不是 map 时中断。
    - 每个元素以自身为上下文委托，不包装、不拆分；委托结果为空内容或无效 YAML 时中断，不跳过该元素。
    - 本模板主动产生的失败消息使用 [definitions.podFailurePolicy] 前缀并携带 rules 或 rules[<index>] 路径；definitions.podFailurePolicyRule 的失败消息保持其自身前缀。
    - 除 rules 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，必须包含以下字段:
    - rules (PodFailurePolicyRule array, 必填) 按顺序求值的失败处理规则，最多 20 个

  返回值: 可嵌入 podFailurePolicy 下的 PodFailurePolicy YAML 字段片段，恒含 rules；非法入参中断渲染。

  示例:
    {{- include "definitions.podFailurePolicy" (dict "rules" (list (dict "action" "FailJob"))) }}
*/ -}}
{{- define "definitions.podFailurePolicy" -}}
  {{- /* rules（PodFailurePolicyRule array, 必填）: base.get 以必填模式取值并默认识别同级别名，fromYamlArray 恢复后先排除解析错误；元素超过 20 个时中断，逐项按 map 委托 definitions.podFailurePolicyRule 并要求非空结果，最终由 base.slice 输出。 */ -}}
  {{- $_rules := include "base.get" (list . "rules" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_rules) "true" }}
    {{- fail "[definitions.podFailurePolicy] rules: must be array type" }}
  {{- end }}
  {{- if gt (len $_rules) 20 }}
    {{- fail (printf "[definitions.podFailurePolicy] rules: must contain 1-20 items, got '%d'" (len $_rules)) }}
  {{- end }}

  {{- $rules := list }}
  {{- range $index, $_rule := $_rules }}
    {{- if not (kindIs "map" $_rule) }}
      {{- fail (printf "[definitions.podFailurePolicy] rules[%d]: must be map type, got '%s'" $index (kindOf $_rule)) }}
    {{- end }}
    {{- $_rendered := include "definitions.podFailurePolicyRule" $_rule | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[definitions.podFailurePolicy] rules[%d]: definitions.podFailurePolicyRule returned invalid YAML" $index) }}
    {{- end }}
    {{- if not $_rendered }}
      {{- fail (printf "[definitions.podFailurePolicy] rules[%d]: definitions.podFailurePolicyRule returned empty output" $index) }}
    {{- end }}
    {{- $rules = mustAppend $rules $_rendered }}
  {{- end }}

  {{- include "base.field" (list "rules" $rules "base.slice") }}
{{- end }}
