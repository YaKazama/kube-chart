{{- /*
  渲染 Kubernetes PodFailurePolicyRule 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - action (string, 必填): 大小写不敏感归一化为 Count、FailIndex、FailJob、Ignore 后以带引号标量输出。
    - onExitCodes (PodFailurePolicyOnExitCodesRequirement, 与 onPodConditions 互斥): 非空 map 时原样委托 definitions.podFailurePolicyOnExitCodesRequirement。
    - onPodConditions (PodFailurePolicyOnPodConditionsPattern array, 与 onExitCodes 互斥): 1 - 20 个 map，按输入顺序逐项委托 definitions.podFailurePolicyOnPodConditionsPattern。

  边界:
    - 只输出当前层字段，不输出 rules 父键、apiVersion 或 kind；未生效的互斥字段不输出。
    - 上下文按 map 契约读取 action、onExitCodes、onPodConditions，不支持 string 简写，不提供默认值。
    - action 缺失、为 null、为空或只含空白时中断；非 string 由 base.string.normalize 中断。
    - onExitCodes 与 onPodConditions 必须恰好出现一个：规范键存在即计入互斥，null、空 object 与空 array 同样计入；同级非空别名与规范键共同参与计数，输出键仍为官方字段名。
    - 生效的互斥字段为 null 时中断；onExitCodes 不是 map 或为空 object 时中断；onPodConditions 不是 array、空 array、超过 20 个元素或元素不是 map 时中断。
    - 子模板返回非法 YAML 时中断；子模板自身的字段校验、空内容判断与失败消息保持不变。
    - base.get 默认开启别名识别，因此 onExitCodesAlias、onPodConditionsAlias 隐式生效；除三个字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，必须包含 action 与以下字段之一（互斥）:
    - action          (string, 必填)                                       Pod 失败后的处理动作
    - onExitCodes     (PodFailurePolicyOnExitCodesRequirement, 互斥)        容器退出码要求
    - onPodConditions (PodFailurePolicyOnPodConditionsPattern array, 互斥)  1 - 20 个 Pod 状态要求

  返回值: 可嵌入 rules 数组元素的 PodFailurePolicyRule YAML 字段片段；恒含 action 与恰一个互斥字段；非法入参中断渲染。

  示例:
    {{- include "definitions.podFailurePolicyRule" (dict "action" "FailJob" "onPodConditions" (list (dict "type" "DisruptionTarget"))) }}
      // action: "FailJob"
      // onPodConditions:
      //   - ...
*/ -}}
{{- define "definitions.podFailurePolicyRule" -}}
  {{- /* action（string, 必填）: base.get 以必填模式取值并默认识别同级别名，base.string.normalize 按 YAML 标量解码并 trim；空值中断，大小写不敏感归一化为官方值后由 base.field 校验并带引号输出。 */ -}}
  {{- $allows := list "Count" "FailIndex" "FailJob" "Ignore" }}
  {{- $action := include "base.string.normalize" (include "base.get" (list . "action" (dict "required" true))) | trim }}
  {{- if not $action }}
    {{- fail "[definitions.podFailurePolicyRule] action: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "action" (include "base.string.enum" (list $action $allows)) "quote" $allows) }}

  {{- /* onExitCodes、onPodConditions（互斥关联字段，必须恰好出现一个）: 经 base.get 收集实际出现的字段，多个并存或都未出现时中断。 */ -}}
  {{- $present := list }}
  {{- $values := dict }}
  {{- range $_field := list "onExitCodes" "onPodConditions" }}
    {{- $_rawYaml := include "base.get" (list $ $_field) }}
    {{- if or (hasKey $ $_field) (ne (trim $_rawYaml) "") }}
      {{- $present = mustAppend $present $_field }}
      {{- $_ := set $values $_field $_rawYaml }}
    {{- end }}
  {{- end }}
  {{- if ne (len $present) 1 }}
    {{- if $present }}
      {{- fail (printf "[definitions.podFailurePolicyRule] fields: mutually exclusive, got '%v'" (join ", " $present)) }}
    {{- end }}
    {{- fail "[definitions.podFailurePolicyRule] fields: exactly one of 'onExitCodes' or 'onPodConditions' is required" }}
  {{- end }}

  {{- /* 生效值恢复: 序列化文本非空时按包装还原以兼容别名取值，文本为空时取原始值，两者共同用于区分 null 与空集合。 */ -}}
  {{- $field := index $present 0 }}
  {{- $value := get $ $field }}
  {{- if ne (trim (get $values $field)) "" }}
    {{- $_wrapped := printf "v:\n%s" (indent 2 (get $values $field)) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_wrapped) "true" }}
      {{- fail (printf "[definitions.podFailurePolicyRule] %s: base.get returned invalid YAML" $field) }}
    {{- end }}
    {{- $value = index $_wrapped "v" }}
  {{- end }}
  {{- if kindIs "invalid" $value }}
    {{- fail (printf "[definitions.podFailurePolicyRule] %s: required field must not be null" $field) }}
  {{- end }}

  {{- if eq $field "onExitCodes" }}
    {{- /* onExitCodes（PodFailurePolicyOnExitCodesRequirement）: 必须为非空 map，原样委托子模板，结果经解析保护后以 base.map 输出。 */ -}}
    {{- if not (kindIs "map" $value) }}
      {{- fail (printf "[definitions.podFailurePolicyRule] onExitCodes: must be object type, got '%s'" (kindOf $value)) }}
    {{- end }}
    {{- if not $value }}
      {{- fail "[definitions.podFailurePolicyRule] onExitCodes: must not be empty" }}
    {{- end }}
    {{- $_rendered := include "definitions.podFailurePolicyOnExitCodesRequirement" $value | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.podFailurePolicyRule] onExitCodes: invalid YAML output from definitions.podFailurePolicyOnExitCodesRequirement" }}
    {{- end }}
    {{- include "base.field" (list "onExitCodes" $_rendered "base.map") }}
  {{- else }}
    {{- /* onPodConditions（PodFailurePolicyOnPodConditionsPattern array）: 元素数量必须为 1 - 20，元素必须为 map，逐项委托子模板并经解析保护后以 base.slice 输出。 */ -}}
    {{- if not (kindIs "slice" $value) }}
      {{- fail (printf "[definitions.podFailurePolicyRule] onPodConditions: must be array type, got '%s'" (kindOf $value)) }}
    {{- end }}
    {{- $count := len $value }}
    {{- if or (lt $count 1) (gt $count 20) }}
      {{- fail (printf "[definitions.podFailurePolicyRule] onPodConditions: must contain 1-20 items, got '%d'" $count) }}
    {{- end }}
    {{- $patterns := list }}
    {{- range $index, $_pattern := $value }}
      {{- if not (kindIs "map" $_pattern) }}
        {{- fail (printf "[definitions.podFailurePolicyRule] onPodConditions[%d]: must be map type, got '%s'" $index (kindOf $_pattern)) }}
      {{- end }}
      {{- $_rendered := include "definitions.podFailurePolicyOnPodConditionsPattern" $_pattern | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[definitions.podFailurePolicyRule] onPodConditions[%d]: invalid YAML output from definitions.podFailurePolicyOnPodConditionsPattern" $index) }}
      {{- end }}
      {{- $patterns = mustAppend $patterns $_rendered }}
    {{- end }}
    {{- include "base.field" (list "onPodConditions" $patterns "base.slice") }}
  {{- end }}
{{- end }}
