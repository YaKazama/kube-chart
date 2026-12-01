{{- /*
  渲染 Kubernetes StatefulSetPersistentVolumeClaimRetentionPolicy 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - whenDeleted (string, 可选): 大小写不敏感匹配 Retain、Delete，归一化为官方值后输出；缺失或为空时不输出。
    - whenScaled (string, 可选): 大小写不敏感匹配 Retain、Delete，归一化为官方值后输出；缺失或为空时不输出。

  边界:
    - 入参是父级已传递的策略 map，本模板不解析字符串简写、不校验入参形态，也不为 *Alias 增加专有处理。
    - 两个字段均未提供时返回空输出，由调用方省略 persistentVolumeClaimRetentionPolicy 字段。
    - 非字符串取值、字面字符串 null 与超出枚举的取值中断。
    - 只输出 whenDeleted 与 whenScaled，不输出 status 或其他字段。

  入参: 上下文 map，可包含以下字段:
    - whenDeleted (string, 可选) StatefulSet 删除时的 PVC 处理策略
    - whenScaled  (string, 可选) StatefulSet 缩容时的 PVC 处理策略

  返回值: 可嵌入 persistentVolumeClaimRetentionPolicy 下的字段片段。

  示例:
    {{- include "definitions.statefulSetPersistentVolumeClaimRetentionPolicy" (dict "whenDeleted" "Retain") }}
*/ -}}
{{- define "definitions.statefulSetPersistentVolumeClaimRetentionPolicy" -}}
  {{- $allows := list "Retain" "Delete" }}

  {{- /* whenDeleted（string）: 按 YAML 标量语义解码并大小写不敏感归一化为官方值；缺失或为空时不输出。 */ -}}
  {{- $whenDeleted := include "base.string.normalize" (include "base.get" (list . "whenDeleted")) | trim }}
  {{- if $whenDeleted }}
    {{- $whenDeleted = include "base.string.enum" (list $whenDeleted $allows) }}
    {{- include "base.field" (list "whenDeleted" $whenDeleted "" $allows) }}
  {{- end }}

  {{- /* whenScaled（string）: 按 YAML 标量语义解码并大小写不敏感归一化为官方值；缺失或为空时不输出。 */ -}}
  {{- $whenScaled := include "base.string.normalize" (include "base.get" (list . "whenScaled")) | trim }}
  {{- if $whenScaled }}
    {{- $whenScaled = include "base.string.enum" (list $whenScaled $allows) }}
    {{- include "base.field" (list "whenScaled" $whenScaled "" $allows) }}
  {{- end }}
{{- end }}
