{{- /*
  渲染 Kubernetes EmptyDirVolumeSource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - medium    (string, 可选): YAML 标量解码后 trim；大小写不敏感匹配 Memory，空值跳过，其他值中断。
    - sizeLimit (Quantity, 可选): 按 YAML 标量语义归一化并 trim；空值跳过，非空按内存规则 `<integer><单位>` 校验后输出。

  边界:
    - 只输出当前层字段，不输出 emptyDir 父键、apiVersion 或 kind；无有效内容时为空内容。
    - 入参视为已归一化，只校验不重复清洗；除 medium、sizeLimit 及其同级别名以外的键静默忽略。
    - 本模板不产生独立失败消息；委托 base.* 时保留其自身前缀。

  入参: 上下文 map，可包含以下字段:
    - medium    (string, 可选)   emptyDir 介质，取值为 Memory
    - sizeLimit (Quantity, 可选) 大小上限

  返回值: 可嵌入 Volume.emptyDir 位置的 EmptyDirVolumeSource YAML 字段片段；无有效内容时为空内容。

  示例:
    {{- include "definitions.emptyDirVolumeSource" (dict) }}
      // (空内容)
    {{- include "definitions.emptyDirVolumeSource" (dict "medium" "Memory" "sizeLimit" "1Gi") }}
      // medium: Memory
      // sizeLimit: 1Gi
*/ -}}
{{- define "definitions.emptyDirVolumeSource" -}}

  {{- /* medium（string, 可选）: YAML 标量解码后 trim；大小写不敏感匹配 Memory，空值跳过，其他值中断。 */ -}}
  {{- $medium := include "base.string.normalize" (include "base.get" (list . "medium")) | trim }}
  {{- if $medium }}
    {{- $allows := list "Memory" }}
    {{- $medium = include "base.string.enum" (list $medium $allows) }}
    {{- include "base.field" (list "medium" $medium "base.string" $allows) }}
  {{- end }}

  {{- /* sizeLimit（Quantity, 可选）: 按 YAML 标量语义归一化并 trim；空值跳过，非空按内存规则经 base.quantity.memory 校验并归一化后输出。 */ -}}
  {{- $sizeLimit := (include "base.scalar" (include "base.get" (list . "sizeLimit") | trim) | fromYaml).value | trim }}
  {{- if $sizeLimit }}
    {{- include "base.field" (list "sizeLimit" $sizeLimit "base.quantity.memory") }}
  {{- end }}
{{- end }}
