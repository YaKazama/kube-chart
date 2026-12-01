{{- /*
  渲染 Kubernetes ReplicaSetSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - minReadySeconds (integer, 可选): 接受整数或整数字符串，缺失、为空或显式 0 时不输出，仅正值输出，上限 2147483647。
    - replicas (integer, 可选): 接受整数或整数字符串，缺失或为空时不输出，允许显式 0 并渲染 0，上限 2147483647。
    - selector (LabelSelector, 必填): 清洗字段并以用户标签左优合并基础标签后委托 definitions.labelSelector 渲染。
    - template (PodTemplateSpec, 必填): 透传原始上下文并委托 core.podTemplateSpec 渲染。

  边界:
    - 只输出 ReplicaSetSpec 当前层字段，不包含 spec 父键；其余 ReplicaSetSpec 字段静默忽略。
    - 两个整数字段均不内置默认值，缺失或为空时不输出，由 Kubernetes API 自身默认值生效；负数、越界与其他类型由 base.int 与 base.int.range 中断。
    - minReadySeconds 显式 0 视为未设置，不输出。
    - selector 缺失或为 null 时中断；恢复为 map 后只保留 matchLabels、matchExpressions 及其同名别名字段。
    - 子模板返回无效 YAML 或空结果时中断，非 map 结果由 base.map 中断。

  入参: 上下文 map，可包含上述 ReplicaSetSpec 字段以及基础标签和 PodTemplateSpec 所需上下文。

  返回值: 可嵌入 ReplicaSet 的 spec 下的 ReplicaSetSpec YAML 字段片段。

  示例:
    {{- include "apps.replicaSetSpec" (dict "selector" (dict) "name" "demo") }}
*/ -}}
{{- define "apps.replicaSetSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* minReadySeconds（integer）: 缺失或为空时不输出，由 API 默认值生效；仅正整数渲染，显式 0 视为 0 值不输出，上限 2147483647。 */ -}}
  {{- $_minReadySecondsRaw := include "base.get" (list . "minReadySeconds") }}
  {{- if $_minReadySecondsRaw }}
    {{- $_minReadySecondsText := mustRegexReplaceAll $_const.SYS.YAML_QUOTED $_minReadySecondsRaw "$1" | trim }}
    {{- $_minReadySecondsValue := int (include "base.int.range" (list (int (include "base.int" $_minReadySecondsText)) 0 2147483647)) }}
    {{- if gt $_minReadySecondsValue 0 }}
      {{- include "base.field" (list "minReadySeconds" $_minReadySecondsValue "base.int") }}
    {{- end }}
  {{- end }}

  {{- /* replicas（integer）: 缺失或为空时不输出，由 API 默认值生效；允许显式 0 并渲染 0，上限 2147483647。 */ -}}
  {{- $_replicasRaw := include "base.get" (list . "replicas") }}
  {{- if $_replicasRaw }}
    {{- $_replicasText := mustRegexReplaceAll $_const.SYS.YAML_QUOTED $_replicasRaw "$1" | trim }}
    {{- include "base.field" (list "replicas" (int (include "base.int.range" (list (int (include "base.int" $_replicasText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* selector（LabelSelector）: 必填，清洗字段并以用户标签左优合并基础标签后委托渲染。 */ -}}
  {{- $_selectorRaw := include "base.get" (list . "selector") }}
  {{- if not $_selectorRaw }}
    {{- fail "[apps.replicaSetSpec] selector: required field is missing or null" }}
  {{- end }}
  {{- $_selectorParsed := $_selectorRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_selectorParsed) "true" }}
    {{- fail "[apps.replicaSetSpec] selector: must be map type" }}
  {{- end }}
  {{- $_selector := pick $_selectorParsed "matchExpressions" "matchLabels" "matchExpressionsAlias" "matchLabelsAlias" }}
  {{- $_baseLabels := include "base.labels" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_baseLabels) "true" }}
    {{- fail "[apps.replicaSetSpec] selector: base.labels returned invalid YAML" }}
  {{- end }}

  {{- $selector := mustMerge $_selector (dict "matchLabels" $_baseLabels) }}
  {{- $selectorOutput := include "definitions.labelSelector" $selector | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $selectorOutput) "true" }}
    {{- fail "[apps.replicaSetSpec] selector: definitions.labelSelector returned invalid YAML" }}
  {{- end }}
  {{- if empty $selectorOutput }}
    {{- fail "[apps.replicaSetSpec] selector: definitions.labelSelector returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "selector" $selectorOutput "base.map") }}

  {{- /* template（PodTemplateSpec）: 必填，透传原始上下文并委托渲染。 */ -}}
  {{- $template := include "core.podTemplateSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $template) "true" }}
    {{- fail "[apps.replicaSetSpec] template: core.podTemplateSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $template }}
    {{- fail "[apps.replicaSetSpec] template: core.podTemplateSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "template" $template "base.map") }}
{{- end }}
