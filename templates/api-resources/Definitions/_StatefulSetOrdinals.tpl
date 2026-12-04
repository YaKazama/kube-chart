{{- /*
  渲染 Kubernetes StatefulSetOrdinals 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - start (integer, 可选): 接受整数或无符号十进制整数字符串，缺失或 null 时不输出，显式空字符串与仅空白字符串中断；显式 0 输出，限制在 [0, 2147483647]。

  边界:
    - 入参是父级已归一化的 map，本模板不处理 integer 简写、0 值省略或 replicas 上限；这些语义由 apps.statefulSetSpec 负责。
    - 只输出 start，不输出 status 或其他字段。
    - 非整数类型、小数或越界值由 base.int 与 base.int.range 中断。

  入参: 上下文 map，可包含以下字段:
    - start (integer, 可选) 首个副本的序号

  返回值: 可嵌入 ordinals 下的 StatefulSetOrdinals YAML 字段片段。

  示例:
    {{- include "definitions.statefulSetOrdinals" (dict "start" 1) }}
*/ -}}
{{- define "definitions.statefulSetOrdinals" -}}

  {{- /* start（integer）: 按 YAML 标量语义归一化后按 [0, 2147483647] 校验；缺失或 null 时不输出，显式空字符串与仅空白字符串中断；显式 0 输出。 */ -}}
  {{- $_startRaw := include "base.get" (list . "start" (dict "allowEmpty" false)) | trim }}
  {{- if $_startRaw }}
    {{- $_startText := include "base.scalar.int" (list $_startRaw true) }}
    {{- include "base.field" (list "start" (int (include "base.int.range" (list (int (include "base.int" $_startText)) 0 2147483647))) "base.int") }}
  {{- end }}
{{- end }}
