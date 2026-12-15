{{- /*
  渲染 Kubernetes TopologySelectorTerm 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - matchLabelExpressions (TopologySelectorLabelRequirement array, 可选): 经 base.get 取值并恢复为 array，移除 null 与空对象；非空对象逐项委托 definitions.topologySelectorLabelRequirement 渲染，结果去重后非空时以列表输出。

  边界:
    - 只接受 map 上下文，不解析字符串简写；父模板负责传入已清洗的 map。
    - matchLabelExpressions 缺失、为 null、为空数组或清洗后无有效项时不输出该字段，整个 term 返回空内容。
    - matchLabelExpressions 不是 array、包含非对象且非 null 的条目，或子模板返回非法 YAML 时中断。
    - 不输出父级字段或 status；除 matchLabelExpressions 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - matchLabelExpressions (TopologySelectorLabelRequirement array, 可选) 按标签匹配的拓扑要求

  返回值: 可嵌入 TopologySelectorTerm 的 YAML 字段片段；无有效 requirement 时为空内容，非法入参中断渲染。

  示例:
    {{- include "definitions.topologySelectorTerm" (dict "matchLabelExpressions" (list (dict "key" "topology.kubernetes.io/zone" "values" (list "zone-a")))) }}
*/ -}}
{{- define "definitions.topologySelectorTerm" -}}
  {{- /* matchLabelExpressions（TopologySelectorLabelRequirement array, 可选）: 解析为 array，移除 null 与空对象；非空对象委托 definitions.topologySelectorLabelRequirement，结果去重后非空时以列表输出。 */ -}}
  {{- $_matchLabelExpressionsParsed := include "base.get" (list . "matchLabelExpressions") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_matchLabelExpressionsParsed) "true" }}
    {{- fail "[definitions.topologySelectorTerm] matchLabelExpressions: must be array type" }}
  {{- end }}
  {{- $matchLabelExpressions := list }}
  {{- range $_item := $_matchLabelExpressionsParsed }}
    {{- if kindIs "map" $_item }}
      {{- if $_item }}
        {{- $_rendered := include "definitions.topologySelectorLabelRequirement" $_item | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
          {{- fail "[definitions.topologySelectorTerm] matchLabelExpressions: definitions.topologySelectorLabelRequirement returned invalid YAML" }}
        {{- end }}
        {{- if $_rendered }}
          {{- $matchLabelExpressions = mustAppend $matchLabelExpressions $_rendered }}
        {{- end }}
      {{- end }}

    {{- else if not (kindIs "invalid" $_item) }}
      {{- fail (printf "[definitions.topologySelectorTerm] matchLabelExpressions: each item must be object or null, got '%s'" (kindOf $_item)) }}
    {{- end }}
  {{- end }}
  {{- $matchLabelExpressions = $matchLabelExpressions | mustCompact | mustUniq }}
  {{- if $matchLabelExpressions }}
    {{- include "base.field" (list "matchLabelExpressions" $matchLabelExpressions "base.slice") }}
  {{- end }}
{{- end }}
