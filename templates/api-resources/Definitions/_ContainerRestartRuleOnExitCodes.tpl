{{- /*
  渲染 Kubernetes ContainerRestartRuleOnExitCodes 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - operator (string, 必填): 大小写不敏感匹配 In、NotIn，归一化后以官方值带引号输出。
    - values   (integer array, 必填): 1 - 255 个整数，显式 0 保留；非整数或数量越界时中断。

  边界:
    - 只输出当前层字段，不输出 exitCodes 父键、apiVersion 或 kind。
    - 上下文按 map 契约读取 operator 与 values，不支持 string 简写，不提供默认值。
    - operatorAlias、valuesAlias 不识别；operator 缺失、为 null、为空或不是 string 时中断，非法枚举由 base.string.enum 中断给出合法范围。
    - values 缺失、为 null、不是 array 或为空数组时中断；int、int64、无小数 float64 与整数字符串归一化为整数，带小数 float64、非整数文本与其他类型中断。
    - values 元素数量超过 255 时中断。
    - 本模板主动产生的失败消息使用 [definitions.containerRestartRuleOnExitCodes] 前缀；委托 base.get、base.string.normalize、base.field、base.slice 时保留其自身前缀。

  入参: 键为 operator、values 的 map。
    - operator (string, 必填)        大小写不敏感的 In 或 NotIn
    - values   (integer array, 必填) 1 - 255 个退出码

  返回值: 可嵌入 ContainerRestartRule 的 exitCodes YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "definitions.containerRestartRuleOnExitCodes" (dict "operator" "in" "values" (list 0 137)) }}
      // operator: "In"
      // values:
      //   - 0
      //   - 137
*/ -}}
{{- define "definitions.containerRestartRuleOnExitCodes" -}}
  {{- /* operator（string, 必填）: base.get 关闭别名识别取值，base.string.normalize 按 YAML 标量解码并执行 string 类型门禁；空值中断，大小写不敏感归一化为官方值后由 base.field 校验并带引号输出。 */ -}}
  {{- $operator := include "base.string.normalize" (include "base.get" (list . "operator" "" "" false false)) }}
  {{- if eq $operator "" }}
    {{- fail "[definitions.containerRestartRuleOnExitCodes] operator: required field is missing or empty" }}
  {{- end }}
  {{- $allows := list "In" "NotIn" }}
  {{- $operator = include "base.string.enum" (list $operator $allows) }}
  {{- include "base.field" (list "operator" $operator "quote" $allows) }}

  {{- /* values（integer array, 必填）: base.get 关闭别名识别取值，fromYamlArray 恢复后先排除解析错误；空数组或元素超过 255 个时中断，元素逐项经 base.int 归一化为整数并保留显式 0，最终由 base.slice 输出。 */ -}}
  {{- $_valuesParsed := include "base.get" (list . "values" "" "" false false) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_valuesParsed) "true" }}
    {{- fail "[definitions.containerRestartRuleOnExitCodes] values: must be integer array type" }}
  {{- end }}
  {{- if or (eq (len $_valuesParsed) 0) (gt (len $_valuesParsed) 255) }}
    {{- fail (printf "[definitions.containerRestartRuleOnExitCodes] values: must contain 1-255 items, got '%d'" (len $_valuesParsed)) }}
  {{- end }}

  {{- $values := list }}
  {{- range $_value := $_valuesParsed }}
    {{- $_kind := kindOf $_value }}
    {{- if not (has $_kind (list "int" "int64" "float64" "string")) }}
      {{- fail (printf "[definitions.containerRestartRuleOnExitCodes] values: item '%v' must be an integer (kind: %s)" $_value $_kind) }}
    {{- end }}
    {{- $values = mustAppend $values (int64 (include "base.int" $_value)) }}
  {{- end }}
  {{- include "base.field" (list "values" $values "base.slice") }}
{{- end }}
