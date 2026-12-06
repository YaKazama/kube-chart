{{- /*
  渲染 Kubernetes LimitRangeItem 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - default (object, 可选): 恢复为原生 map 后委托 definitions.limitRangeItem.field 渲染；空值不输出。
    - defaultRequest (object, 可选): 同 default。
    - max (object, 可选): 同 default。
    - maxLimitRequestRatio (object, 可选): 同 default。
    - min (object, 可选): 同 default。
    - type (string, 必填): 按 YAML 标量语义解码并 trim，大小写不敏感归一化为官方拼写后以枚举校验输出。

  边界:
    - 上下文为 limits 数组元素的原生 map，直接按键读取，不经过 .Values。
    - 资源字段缺失、为 null 或为空 map 时不输出；非 object 时中断并报告字段名。
    - 资源字段的资源键范围与数量校验由 definitions.limitRangeItem.field 负责。
    - type 只接受 Container、Pod、PersistentVolumeClaim 三种官方值；缺失、为空或非法时中断。
    - 只输出上述六个官方字段及其同级别名；其他入参键静默忽略。
    - 不输出 status。

  入参: 原生 map 上下文，可包含以下字段:
    - default              (object, 可选) 默认资源限制
    - defaultRequest       (object, 可选) 默认资源请求
    - max                  (object, 可选) 资源上限
    - maxLimitRequestRatio (object, 可选) 请求与限制的最大比例
    - min                  (object, 可选) 资源下限
    - type                 (string, 必填) 限制类型

  返回值: 可嵌入 limits 数组项的 LimitRangeItem YAML 字段片段。

  示例:
    {{- include "definitions.limitRangeItem" (dict "type" "Container" "default" (dict "cpu" "500m")) }}
*/ -}}
{{- define "definitions.limitRangeItem" -}}
  {{- /* default（object, 可选）: 恢复为 map；空值与 null 解析为空 map 后不输出，非 object 时中断。 */ -}}
  {{- $_default := include "base.get" (list . "default") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_default) "true" }}
    {{- fail "[definitions.limitRangeItem] default: must be map type" }}
  {{- end }}
  {{- include "definitions.limitRangeItem.field" (dict "field" "default" "value" $_default) }}

  {{- /* defaultRequest（object, 可选）: 恢复为 map；空值与 null 解析为空 map 后不输出，非 object 时中断。 */ -}}
  {{- $_defaultRequest := include "base.get" (list . "defaultRequest") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_defaultRequest) "true" }}
    {{- fail "[definitions.limitRangeItem] defaultRequest: must be map type" }}
  {{- end }}
  {{- include "definitions.limitRangeItem.field" (dict "field" "defaultRequest" "value" $_defaultRequest) }}

  {{- /* max（object, 可选）: 恢复为 map；空值与 null 解析为空 map 后不输出，非 object 时中断。 */ -}}
  {{- $_max := include "base.get" (list . "max") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_max) "true" }}
    {{- fail "[definitions.limitRangeItem] max: must be map type" }}
  {{- end }}
  {{- include "definitions.limitRangeItem.field" (dict "field" "max" "value" $_max) }}

  {{- /* maxLimitRequestRatio（object, 可选）: 恢复为 map；空值与 null 解析为空 map 后不输出，非 object 时中断。 */ -}}
  {{- $_maxLimitRequestRatio := include "base.get" (list . "maxLimitRequestRatio") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_maxLimitRequestRatio) "true" }}
    {{- fail "[definitions.limitRangeItem] maxLimitRequestRatio: must be map type" }}
  {{- end }}
  {{- include "definitions.limitRangeItem.field" (dict "field" "maxLimitRequestRatio" "value" $_maxLimitRequestRatio) }}

  {{- /* min（object, 可选）: 恢复为 map；空值与 null 解析为空 map 后不输出，非 object 时中断。 */ -}}
  {{- $_min := include "base.get" (list . "min") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_min) "true" }}
    {{- fail "[definitions.limitRangeItem] min: must be map type" }}
  {{- end }}
  {{- include "definitions.limitRangeItem.field" (dict "field" "min" "value" $_min) }}

  {{- /* type（string, 必填）: 必填读取并按 YAML 标量语义解码后 trim，大小写不敏感归一化为官方拼写，再按枚举校验输出。 */ -}}
  {{- $typeAllows := list "Container" "Pod" "PersistentVolumeClaim" }}
  {{- $type := include "base.string.normalize" (include "base.get" (list . "type" (dict "required" true))) | trim }}
  {{- $type = include "base.string.enum" (list $type $typeAllows) }}
  {{- include "base.field" (list "type" $type "base.string" $typeAllows) }}
{{- end }}


{{- /*
  渲染单个 LimitRangeItem 资源字段。

  行为:
    - 逐键按资源名分类并归一化 Quantity，累积到结果 map 后以 base.field + base.map 输出。
    - cpu 使用 cpu 类别；memory 使用 memory 类别；ephemeral-storage 与 storage 使用 storage 类别。
    - 扩展资源键按 <prefix>/<name> 识别（恰好一个斜杠且两段非空），使用 extended 类别。
    - 集合外的资源键静默忽略；全部键被忽略时不输出字段。

  边界:
    - 只输出传入的单个字段，不输出字段以外内容。
    - 数量格式、单位与零值归一化由 base.quantity 负责；本模板只按资源键选择类别。
    - 零值按归一化结果原样输出，不做剔除。

  入参: map，恒含以下字段:
    - field (string, 必填) 字段名，用于输出键名与失败路径
    - value (object, 必填) 已恢复的资源 map

  返回值: 可嵌入 LimitRangeItem 的单个字段 YAML 片段；无有效键时为空。

  示例:
    {{- include "definitions.limitRangeItem.field" (dict "field" "max" "value" (dict "cpu" "1" "memory" "1Gi")) }}
*/ -}}
{{- define "definitions.limitRangeItem.field" -}}
  {{- $field := .field }}
  {{- $resources := dict }}
  {{- range $key, $_value := .value }}
    {{- $category := "" }}
    {{- if eq $key "cpu" }}
      {{- $category = "cpu" }}
    {{- else if eq $key "memory" }}
      {{- $category = "memory" }}
    {{- else if or (eq $key "ephemeral-storage") (eq $key "storage") }}
      {{- $category = "storage" }}
    {{- else }}
      {{- $_parts := splitList "/" $key }}
      {{- if and (eq (len $_parts) 2) (ne (index $_parts 0) "") (ne (index $_parts 1) "") }}
        {{- $category = "extended" }}
      {{- end }}
    {{- end }}

    {{- if eq $category "extended" }}
      {{- $_ := set $resources $key (int (include "base.quantity" (list $_value "extended"))) }}
    {{- else if $category }}
      {{- $_ := set $resources $key (include "base.quantity" (list $_value $category)) }}
    {{- end }}
  {{- end }}

  {{- if $resources }}
    {{- include "base.field" (list $field $resources "base.map") }}
  {{- end }}
{{- end }}
