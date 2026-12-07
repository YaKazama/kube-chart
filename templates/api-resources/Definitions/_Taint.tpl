{{- /*
  渲染 Kubernetes Taint 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - effect    (string, 必填): 按 YAML 标量解码并 trim，非空时按 NoExecute、NoSchedule、PreferNoSchedule 枚举归一化并以带引号标量输出。
    - key       (string, 必填): 按 YAML 标量解码并 trim，非空时以带引号标量输出。
    - timeAdded (Time, 可选): 按 YAML 标量解码并 trim，非空时委托 base.time 校验并以带引号标量输出；缺失或为空时省略。
    - value     (string, 可选): 按 YAML 标量解码并 trim，非空时以带引号标量输出。

  边界:
    - 只输出当前层字段，不输出 taints 父键、apiVersion 或 kind；effect 与 key 必填，模板恒有输出。
    - effect、key、value 不是 string 时由 base.string.normalize 中断，不做类型归一化；value trim 后为空时省略，effect 与 key trim 后为空时中断。
    - key 与 value 不校验 Kubernetes qualified-name 或标签值语法。
    - effect 输入大小写不敏感，统一归一化为官方值后由 base.field 按大小写敏感校验并输出；未命中时由 base.string.enum 中断并给出合法范围。
    - timeAdded 经 base.scalar 解码后交给 base.time，接受整数秒、整数文本、Go duration 与 RFC3339 形态；RFC3339 仅校验数值范围，不校验日历合法性。
    - timeAdded 不符合 base.time 合法形态时中断并保留其失败消息。
    - base.get 默认开启别名识别，因此各字段同级 <字段>Alias 隐式生效。
    - 除四个字段及其同级别名以外的入参字段静默忽略；不输出 status。

  入参: 上下文 map，可包含以下字段（effect 与 key 必填）:
    - effect    (string, 必填) 污点效果
    - key       (string, 必填) 污点键
    - timeAdded (Time, 可选)   污点添加时间
    - value     (string, 可选) 污点值

  返回值: 可嵌入 taints 元素下的 Taint YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "definitions.taint" (dict "effect" "NoSchedule" "key" "dedicated" "value" "gpu") }}
      // effect: "NoSchedule"
      // key: "dedicated"
      // value: "gpu"
*/ -}}
{{- define "definitions.taint" -}}
  {{- $effectAllows := list "NoExecute" "NoSchedule" "PreferNoSchedule" }}

  {{- /* effect（string, 必填）: 解码并 trim 后按官方枚举归一化，以带引号标量输出。 */ -}}
  {{- $effect := include "base.string.normalize" (include "base.get" (list . "effect" (dict "required" true))) | trim }}
  {{- if not $effect }}
    {{- fail "[definitions.taint] effect: required field is missing or empty" }}
  {{- end }}
  {{- $effect = include "base.string.enum" (list $effect $effectAllows) }}
  {{- include "base.field" (list "effect" $effect "quote" $effectAllows) }}

  {{- /* key（string, 必填）: 解码并 trim 后以带引号标量输出。 */ -}}
  {{- $key := include "base.string.normalize" (include "base.get" (list . "key" (dict "required" true))) | trim }}
  {{- if not $key }}
    {{- fail "[definitions.taint] key: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "key" $key "quote") }}

  {{- /* timeAdded（Time, 可选）: 经 base.scalar 解码后委托 base.time 校验，非空时以带引号标量输出。 */ -}}
  {{- $_timeAddedRaw := include "base.get" (list . "timeAdded") | trim }}
  {{- if $_timeAddedRaw }}
    {{- $timeAdded := (include "base.scalar" $_timeAddedRaw | fromYaml).value | trim }}
    {{- if $timeAdded }}
      {{- include "base.field" (list "timeAdded" (include "base.time" $timeAdded) "quote") }}
    {{- end }}
  {{- end }}

  {{- /* value（string, 可选）: 解码并 trim 后非空时以带引号标量输出。 */ -}}
  {{- $value := include "base.string.normalize" (include "base.get" (list . "value")) | trim }}
  {{- if $value }}
    {{- include "base.field" (list "value" $value "quote") }}
  {{- end }}
{{- end }}
