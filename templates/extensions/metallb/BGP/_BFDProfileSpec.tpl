{{- /*
  渲染 MetalLB BFDProfileSpec 字段片段。

  行为 (按 MetalLB API 文档字段顺序):
    - receiveInterval (integer, 可选): 缺失或 null 时不输出，闭区间 10-60000，单位毫秒。
    - transmitInterval (integer, 可选): 缺失或 null 时不输出，闭区间 10-60000，单位毫秒。
    - detectMultiplier (integer, 可选): 缺失或 null 时不输出，闭区间 2-255。
    - echoInterval (integer, 可选): 缺失或 null 时不输出，闭区间 10-60000，单位毫秒。
    - echoMode (boolean, 可选): 缺失、null 或空白时省略，显式 false 输出。
    - passiveMode (boolean, 可选): 缺失、null 或空白时省略，显式 false 输出。
    - minimumTtl (integer, 可选): 缺失或 null 时不输出，闭区间 1-254。

  边界:
    - 只输出当前层字段，未声明键静默忽略；所有字段可选，不注入默认值。
    - 不校验多跳与 echoMode 组合语义。

  入参: BFDProfileSpec 字段 map，可包含上述字段。

  返回值: 可嵌入 BFDProfile 的 spec 下的 YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "metallb.bgp.bfdProfileSpec" (dict "receiveInterval" 300 "echoMode" false) }}
*/ -}}
{{- define "metallb.bgp.bfdProfileSpec" -}}
  {{- /* receiveInterval（integer, 可选）: 闭区间 10-60000。 */ -}}
  {{- $_receiveIntervalRaw := include "base.get" (list . "receiveInterval" (dict "allowEmpty" false)) }}
  {{- if $_receiveIntervalRaw }}
    {{- $_receiveIntervalText := include "base.scalar.int" (list $_receiveIntervalRaw true) }}
    {{- $receiveInterval := int (include "base.int.range" (list (int (include "base.signedInt" $_receiveIntervalText)) 10 60000)) }}
    {{- include "base.field" (list "receiveInterval" $receiveInterval "base.int") }}
  {{- end }}

  {{- /* transmitInterval（integer, 可选）: 闭区间 10-60000。 */ -}}
  {{- $_transmitIntervalRaw := include "base.get" (list . "transmitInterval" (dict "allowEmpty" false)) }}
  {{- if $_transmitIntervalRaw }}
    {{- $_transmitIntervalText := include "base.scalar.int" (list $_transmitIntervalRaw true) }}
    {{- $transmitInterval := int (include "base.int.range" (list (int (include "base.signedInt" $_transmitIntervalText)) 10 60000)) }}
    {{- include "base.field" (list "transmitInterval" $transmitInterval "base.int") }}
  {{- end }}

  {{- /* detectMultiplier（integer, 可选）: 闭区间 2-255。 */ -}}
  {{- $_detectMultiplierRaw := include "base.get" (list . "detectMultiplier" (dict "allowEmpty" false)) }}
  {{- if $_detectMultiplierRaw }}
    {{- $_detectMultiplierText := include "base.scalar.int" (list $_detectMultiplierRaw true) }}
    {{- $detectMultiplier := int (include "base.int.range" (list (int (include "base.signedInt" $_detectMultiplierText)) 2 255)) }}
    {{- include "base.field" (list "detectMultiplier" $detectMultiplier "base.int") }}
  {{- end }}

  {{- /* echoInterval（integer, 可选）: 闭区间 10-60000。 */ -}}
  {{- $_echoIntervalRaw := include "base.get" (list . "echoInterval" (dict "allowEmpty" false)) }}
  {{- if $_echoIntervalRaw }}
    {{- $_echoIntervalText := include "base.scalar.int" (list $_echoIntervalRaw true) }}
    {{- $echoInterval := int (include "base.int.range" (list (int (include "base.signedInt" $_echoIntervalText)) 10 60000)) }}
    {{- include "base.field" (list "echoInterval" $echoInterval "base.int") }}
  {{- end }}

  {{- /* echoMode（boolean, 可选）: 缺失、null 或空白时省略，显式 false 输出。 */ -}}
  {{- $echoMode := include "base.scalar.bool" (include "base.get" (list . "echoMode") | trim) }}
  {{- if $echoMode }}
    {{- include "base.field" (list "echoMode" $echoMode "base.bool") }}
  {{- end }}

  {{- /* passiveMode（boolean, 可选）: 缺失、null 或空白时省略，显式 false 输出。 */ -}}
  {{- $passiveMode := include "base.scalar.bool" (include "base.get" (list . "passiveMode") | trim) }}
  {{- if $passiveMode }}
    {{- include "base.field" (list "passiveMode" $passiveMode "base.bool") }}
  {{- end }}

  {{- /* minimumTtl（integer, 可选）: 闭区间 1-254。 */ -}}
  {{- $_minimumTtlRaw := include "base.get" (list . "minimumTtl" (dict "allowEmpty" false)) }}
  {{- if $_minimumTtlRaw }}
    {{- $_minimumTtlText := include "base.scalar.int" (list $_minimumTtlRaw true) }}
    {{- $minimumTtl := int (include "base.int.range" (list (int (include "base.signedInt" $_minimumTtlText)) 1 254)) }}
    {{- include "base.field" (list "minimumTtl" $minimumTtl "base.int") }}
  {{- end }}
{{- end }}
