{{- /*
  渲染 Kubernetes PodFailurePolicyOnExitCodesRequirement 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - containerName (string, 可选): 非空时按 RFC1123 label 校验并以带引号标量输出；缺失、null 或空白时省略该字段。
    - operator      (string, 必填): 大小写不敏感匹配 In、NotIn，归一化后以官方值带引号输出。
    - values        (integer array, 必填): 1 - 255 个正整数，归一化后严格递增；operator 归一化为 In 时禁止 0。

  边界:
    - 只输出当前层字段，不输出 onExitCodes 父键、apiVersion 或 kind。
    - 上下文按 map 契约读取 containerName、operator 与 values，不支持 string 简写，不提供默认值。
    - 同级 containerNameAlias、operatorAlias、valuesAlias 由 base.get 默认识别；除三个字段及其同级别名以外的入参字段静默忽略。
    - containerName 不是 string 时由 base.string.normalize 中断，非空但不符合 RFC1123 label 或超过 63 字符时由 base.rfc 中断。
    - operator 缺失、为 null、为空或不是 string 时中断，非法枚举由 base.string.enum 中断给出合法范围。
    - values 缺失、为 null 或不是 array 时中断；空数组由 base.get 的必填校验中断；元素数量越界由 base.int.range 中断。
    - values 元素由 base.int.positive 接受 int、int64、无小数 float64 与纯十进制整数字符串，小数、负数、带符号写法与其他类型中断。
    - 零值约束与严格递增在元素归一化之后判定，因此 "1" 与 1 视为重复；顺序不满足时由 base.slice.ascending 中断。
    - 本模板主动产生的失败消息使用 [definitions.podFailurePolicyOnExitCodesRequirement] 前缀；委托 base.get、base.string.normalize、base.rfc、base.string.enum、base.int.range、base.int.positive、base.slice.excludes、base.slice.ascending、base.field、base.slice 时保留其自身前缀。

  入参: 键为 containerName、operator、values 的 map。
    - containerName (string, 可选)        RFC1123 label，最长 63 字符
    - operator      (string, 必填)        大小写不敏感的 In 或 NotIn
    - values        (integer array, 必填) 1 - 255 个退出码，严格递增

  返回值: 可嵌入 PodFailurePolicyRule 的 onExitCodes YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "definitions.podFailurePolicyOnExitCodesRequirement" (dict "containerName" "worker-1" "operator" "in" "values" (list 1 137)) }}
      // containerName: "worker-1"
      // operator: "In"
      // values:
      //   - 1
      //   - 137
*/ -}}
{{- define "definitions.podFailurePolicyOnExitCodesRequirement" -}}
  {{- /* containerName（string, 可选）: base.get 默认识别同级别名，base.string.normalize 按 YAML 标量解码并 trim；空值省略，非空经 RFC1123 label 校验后带引号输出。 */ -}}
  {{- $containerName := include "base.string.normalize" (include "base.get" (list . "containerName")) | trim }}
  {{- if ne $containerName "" }}
    {{- include "base.field" (list "containerName" (include "base.rfc" (list $containerName "1123")) "quote") }}
  {{- end }}

  {{- /* operator（string, 必填）: base.get 以必填模式取值，base.string.normalize 解码并 trim；空值中断，大小写不敏感归一化为官方值后由 base.field 校验并带引号输出。 */ -}}
  {{- $allows := list "In" "NotIn" }}
  {{- $operator := include "base.string.normalize" (include "base.get" (list . "operator" (dict "required" true))) | trim }}
  {{- if eq $operator "" }}
    {{- fail "[definitions.podFailurePolicyOnExitCodesRequirement] operator: required field is missing or empty" }}
  {{- end }}
  {{- $operator = include "base.string.enum" (list $operator $allows) }}
  {{- include "base.field" (list "operator" $operator "quote" $allows) }}

  {{- /* values（integer array, 必填）: base.get 以必填模式取值并默认识别同级别名，fromYamlArray 恢复后先排除解析错误；数量由 base.int.range 校验 1 - 255，元素逐项经 base.int.positive 归一化为整数。 */ -}}
  {{- $_valuesParsed := include "base.get" (list . "values" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_valuesParsed) "true" }}
    {{- fail "[definitions.podFailurePolicyOnExitCodesRequirement] values: must be integer array type" }}
  {{- end }}
  {{- $_ := include "base.int.range" (list (len $_valuesParsed) 1 255) }}

  {{- $values := list }}
  {{- range $_value := $_valuesParsed }}
    {{- $values = mustAppend $values (int (include "base.int.positive" $_value)) }}
  {{- end }}

  {{- /* 零值约束: 仅在归一化后的 operator 为 In 时拒绝 0，NotIn 允许 0；判定使用归一化值而非原始文本。 */ -}}
  {{- if eq $operator "In" }}
    {{- $_ := include "base.slice.excludes" (list $values (list 0)) }}
  {{- end }}
  {{- $_ := include "base.slice.ascending" (list $values true) }}

  {{- include "base.field" (list "values" $values "base.slice") }}
{{- end }}
