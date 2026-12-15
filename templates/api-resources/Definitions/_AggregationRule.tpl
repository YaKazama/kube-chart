{{- /*
  渲染 Kubernetes AggregationRule 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - clusterRoleSelectors (LabelSelector array, 可选): 逐元素校验为 map；空 map 直接保留为 {}，非空 map 委托 definitions.labelSelector 渲染；结果去重后非空时以列表输出。

  边界:
    - 只输出 clusterRoleSelectors，不包含 aggregationRule 父键、status 或其他字段。
    - clusterRoleSelectors 不是 array 或元素不是 map 时中断并指出 clusterRoleSelectors；子模板返回非法 YAML 时中断。
    - 空选择器 {} 匹配所有对象，必须保留，不按空结果丢弃。
    - 非空选择器的校验与失败信息沿用 definitions.labelSelector（matchLabels 必填非空）。
    - 去重后为空时返回空内容。
    - base.get 默认开启别名识别，因此同级 clusterRoleSelectorsAlias 隐式生效；除 clusterRoleSelectors 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - clusterRoleSelectors (LabelSelector array, 可选) 选择要聚合的 ClusterRole

  返回值: 可嵌入 aggregationRule 下的 AggregationRule YAML 字段片段；无有效选择器时为空内容。

  示例:
    {{- include "definitions.aggregationRule" (dict "clusterRoleSelectors" (list (dict "matchLabels" (dict "app" "web")))) }}
*/ -}}
{{- define "definitions.aggregationRule" -}}
  {{- /* clusterRoleSelectors（LabelSelector array, 可选）: 解析为 array，逐元素校验 map 后委托渲染，空 map 保留，结果去重后按列表输出。 */ -}}
  {{- $_selectorsParsed := include "base.get" (list . "clusterRoleSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_selectorsParsed) "true" }}
    {{- fail "[definitions.aggregationRule] clusterRoleSelectors: must be array type" }}
  {{- end }}
  {{- $selectors := list }}
  {{- range $_item := $_selectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[definitions.aggregationRule] clusterRoleSelectors: each item must be object type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_selector := dict }}
    {{- if $_item }}
      {{- $_selector = include "definitions.labelSelector" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_selector) "true" }}
        {{- fail "[definitions.aggregationRule] clusterRoleSelectors: definitions.labelSelector returned invalid YAML" }}
      {{- end }}
    {{- end }}
    {{- $selectors = mustAppend $selectors $_selector }}
  {{- end }}
  {{- $selectors = mustUniq $selectors }}
  {{- if $selectors }}
    {{- include "base.field" (list "clusterRoleSelectors" $selectors "base.slice") }}
  {{- end }}
{{- end }}
