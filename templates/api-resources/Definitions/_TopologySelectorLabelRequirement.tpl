{{- /*
  渲染 Kubernetes TopologySelectorLabelRequirement 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - key (string, 必填): 经 base.get 必填取值，按 YAML 标量语义解码并 trim 后判空；再委托 base.labelKey 校验标签键语法，以带引号标量输出。
    - values (string array, 必填): 经 base.get 必填取值并恢复为 array，元素必须为 string；逐个 trim 后跳过空项并去重，清理后为空时中断，非空时以数组输出。

  边界:
    - 只接受 map 上下文，不解析字符串简写；父模板负责传入已清洗的 map。
    - 不额外校验标签值语法，不输出 status 或其他字段。
    - 本模板主动产生的失败消息使用 [definitions.topologySelectorLabelRequirement] 前缀；委托 base.* 时保留其自身前缀。

  入参: 上下文 map，可包含以下字段:
    - key    (string, 必填)       拓扑标签键，可含可选前缀段
    - values (string array, 必填) 与 key 匹配的拓扑取值

  返回值: 可嵌入 TopologySelectorTerm.matchLabelExpressions 单项的 TopologySelectorLabelRequirement YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "definitions.topologySelectorLabelRequirement" (dict "key" "topology.kubernetes.io/zone" "values" (list "zone-a" "zone-b")) }}
*/ -}}
{{- define "definitions.topologySelectorLabelRequirement" -}}
  {{- /* key（string, 必填）: base.get 承担必填取值，base.string.normalize 按 YAML 标量语义解码并 trim 后判空，交由 base.labelKey 校验标签键语法，以带引号原样输出。 */ -}}
  {{- $key := include "base.string.normalize" (include "base.get" (list . "key" (dict "required" true))) | trim }}
  {{- if not $key }}
    {{- fail "[definitions.topologySelectorLabelRequirement] key: required field is missing or empty" }}
  {{- end }}
  {{- $key = include "base.labelKey" (list $key "definitions.topologySelectorLabelRequirement" "key") }}
  {{- include "base.field" (list "key" (quote $key) "base.rawString") }}

  {{- /* values（string array, 必填）: base.get 承担必填取值，fromYamlArray 恢复并检查解析错误；元素必须为 string，trim 后跳过空项并去重，清理后为空时中断，非空时以 base.slice 输出。 */ -}}
  {{- $_valuesParsed := include "base.get" (list . "values" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_valuesParsed) "true" }}
    {{- fail "[definitions.topologySelectorLabelRequirement] values: must be array type" }}
  {{- end }}
  {{- $values := list }}
  {{- range $_value := $_valuesParsed }}
    {{- if not (kindIs "string" $_value) }}
      {{- fail (printf "[definitions.topologySelectorLabelRequirement] values: each item must be string type, got '%s'" (kindOf $_value)) }}
    {{- end }}
    {{- $_trimmed := trim $_value }}
    {{- if $_trimmed }}
      {{- $values = mustAppend $values $_trimmed }}
    {{- end }}
  {{- end }}
  {{- $values = mustUniq $values }}
  {{- if not $values }}
    {{- fail "[definitions.topologySelectorLabelRequirement] values: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "values" $values "base.slice") }}
{{- end }}
