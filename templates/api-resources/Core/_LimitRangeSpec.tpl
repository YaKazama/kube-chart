{{- /*
  渲染 Kubernetes LimitRangeSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - limits (LimitRangeItem array, 必填): 必填读取后逐项要求 map，按输入顺序委托 definitions.limitRangeItem 渲染；渲染结果去重并丢弃空项，最终无有效项时中断。

  边界:
    - 只输出 limits，不输出 spec 父键、apiVersion 或 kind。
    - limits 缺失、为空数组或非数组时中断；元素不是 map 时中断并报告索引。
    - 去重按渲染后的整体 map 比较并保留首次出现顺序；大小写不同但归一化后相同的 type 视为重复。
    - 元素内部字段范围与校验由 definitions.limitRangeItem 负责。
    - 不输出 status。

  入参: 原生 map 上下文，恒含以下字段:
    - limits (LimitRangeItem array, 必填) 限制项列表

  返回值: 可嵌入 spec 下的 LimitRangeSpec YAML 字段片段。

  示例:
    {{- include "core.limitRangeSpec" (dict "limits" (list (dict "type" "Container"))) }}
*/ -}}
{{- define "core.limitRangeSpec" -}}
  {{- /* limits（LimitRangeItem array, 必填）: 必填读取并恢复数组，逐项校验 map 后委托 definitions.limitRangeItem，按输入顺序累积后去重并丢弃空项。 */ -}}
  {{- $_limits := include "base.get" (list . "limits" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_limits) "true" }}
    {{- fail "[core.limitRangeSpec] limits: must be array type" }}
  {{- end }}

  {{- $rendered := list }}
  {{- range $_index, $_item := $_limits }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[core.limitRangeSpec] limits[%d]: must be map type" $_index) }}
    {{- end }}
    {{- $_itemRendered := include "definitions.limitRangeItem" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_itemRendered) "true" }}
      {{- fail (printf "[core.limitRangeSpec] limits[%d]: definitions.limitRangeItem returned invalid YAML" $_index) }}
    {{- end }}
    {{- $rendered = mustAppend $rendered $_itemRendered }}
  {{- end }}

  {{- $rendered = $rendered | mustUniq | mustCompact }}
  {{- if not $rendered }}
    {{- fail "[core.limitRangeSpec] limits: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "limits" $rendered "base.slice") }}
{{- end }}
