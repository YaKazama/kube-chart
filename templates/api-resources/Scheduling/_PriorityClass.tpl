{{- /*
  渲染 Kubernetes scheduling.k8s.io/v1 PriorityClass 资源。

  行为 (按 K8s API 规范字段顺序，apiVersion/kind 置前):
    - apiVersion (string, 必填): 固定渲染为 scheduling.k8s.io/v1。
    - kind (string, 必填): 固定渲染为 PriorityClass。
    - description (string, 可选): 按 YAML 标量语义解码并 trim；缺失、null 或空白时不输出，非 string 标量中断。
    - globalDefault (boolean, 可选): 按 YAML 标量语义解码并交 base.bool 校验；显式 false 也输出。
    - metadata (ObjectMeta, 必填): 以当前上下文委托 definitions.objectMeta 渲染；PriorityClass 为 cluster-scoped，namespace 由该模板按资源身份省略。
    - preemptionPolicy (string, 可选): 大小写不敏感归一化为 Never 或 PreemptLowerPriority，缺失、null 或空白时不输出。
    - value (integer, 必填): 经 base.signedInt 归一化后校验 [-2147483648, 1000000000] 闭区间；缺失、null、显式空值时中断。

  边界:
    - 固定资源身份并将 _kind 与 _rkind 原地设置为 PriorityClass；移除 _pkind，确保 metadata 使用 PriorityClass 身份；不输出 status、文档分隔符或其他资源。
    - metadata 的字段内容由下层模板收口；当前模板校验其解析错误、必填空输出与 name 存在性，最终 map 类型由 base.map 校验。
    - 本层透传上下文，不解析嵌套键、不合并上下文。
    - 非目标不补写 API 默认值；未定义输入键静默忽略。

  入参: 可写 map 上下文，包含 definitions.objectMeta 所需字段以及可选的 description、globalDefault、preemptionPolicy 与必填的 value。

  返回值: 包含 apiVersion、kind 与生效字段的 PriorityClass YAML 字符串。

  示例:
    {{- include "scheduling.priorityClass" (dict "name" "demo" "value" 1000) }}
*/ -}}
{{- define "scheduling.priorityClass" -}}
  {{- $_ := set . "_rkind" "PriorityClass" -}}
  {{- $_ := set . "_kind" "PriorityClass" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：标识资源使用的版本化 Kubernetes API schema。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "scheduling.k8s.io/v1"

  {{- /* kind（string）：标识该 REST 资源的类型为 PriorityClass。 */ -}}
  {{- nindent 0 "" -}}kind: "PriorityClass"

  {{- /* description（string, 可选）: 按 YAML 标量语义解码并 trim；缺失、null 或空白时不输出，非 string 标量中断。 */ -}}
  {{- $description := include "base.string.normalize" (include "base.get" (list . "description")) | trim }}
  {{- if $description }}
    {{- include "base.field" (list "description" $description "quote") }}
  {{- end }}

  {{- /* globalDefault（boolean, 可选）: 按 YAML 标量语义解码并交 base.bool 校验，显式 false 也输出。 */ -}}
  {{- $globalDefault := include "base.scalar.bool" (include "base.get" (list . "globalDefault") | trim) }}
  {{- if $globalDefault }}
    {{- include "base.field" (list "globalDefault" $globalDefault "base.bool") }}
  {{- end }}

  {{- /* metadata（ObjectMeta）：承载标准 Kubernetes 对象元数据；PriorityClass 为 cluster-scoped，不输出 namespace。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[scheduling.priorityClass] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if empty $metadata }}
    {{- fail "[scheduling.priorityClass] metadata: definitions.objectMeta returned empty output" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[scheduling.priorityClass] metadata.name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* preemptionPolicy（string, 可选）: 大小写不敏感归一化为官方值后按 Kubernetes 枚举校验；缺失、null 或空白时不输出。 */ -}}
  {{- $preemptionPolicy := include "base.string.normalize" (include "base.get" (list . "preemptionPolicy")) | trim }}
  {{- if $preemptionPolicy }}
    {{- $preemptionPolicyAllows := list "Never" "PreemptLowerPriority" }}
    {{- $preemptionPolicy = include "base.string.enum" (list $preemptionPolicy $preemptionPolicyAllows) }}
    {{- include "base.field" (list "preemptionPolicy" $preemptionPolicy "base.string" $preemptionPolicyAllows) }}
  {{- end }}

  {{- /* value（integer, 必填）: 必填取值并拒绝显式空值，经 YAML 标量解码与 base.signedInt 归一化后校验 int32 闭区间，最终按 integer 输出。 */ -}}
  {{- $_valueRaw := include "base.get" (list . "value" (dict "required" true "allowEmpty" false)) }}
  {{- $_valueScalar := include "base.scalar" $_valueRaw | fromYaml }}
  {{- $_valueText := include "base.signedInt" $_valueScalar.value }}
  {{- $value := int (include "base.int.range" (list (int $_valueText) -2147483648 1000000000)) }}
  {{- include "base.field" (list "value" $value "base.int") }}
{{- end }}
