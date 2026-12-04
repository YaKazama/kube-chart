{{- /*
  渲染 Kubernetes PodFailurePolicyOnPodConditionsPattern 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - status (string, 可选): 键缺失时省略；键存在但值为 null、空字符串或只含空白时中断；非空时严格区分大小写，仅接受 True、False、Unknown，并以带引号标量输出。
    - type   (string, 必填): 按 YAML 标量语义解码并去除首尾空白后，以可选的 [前缀/]名称 语法校验，通过后以带引号标量输出。

  边界:
    - 只输出当前层字段，不输出 onPodConditions、rules 父键、apiVersion 或 kind；不注入 status 的 True 缺省值。
    - 上下文按 map 契约读取 status、type，不支持 string 简写，不提供默认值。
    - base.get 默认开启别名识别，因此同级 statusAlias、typeAlias 隐式生效；status 的键存在性同时检查 status 与 statusAlias。
    - base.get 把显式 null 视为未命中，status 的存在性因此不取自取值结果，而由入参键判定。
    - status 不做大小写不敏感归一化；大小写不符或不在枚举内时由 base.field 的允许值列表中断并给出合法范围。
    - type 缺失或为 null 时由 base.get 的必填校验中断，解码后只含空白时由本模板中断；语法由 base.labelKey 校验，失败消息携带本模板名与字段路径 type。
    - 除 status、type 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - status (string, 可选) Pod condition 状态，仅接受 True、False、Unknown
    - type   (string, 必填) Pod condition 类型，格式为可选的 [前缀/]名称

  返回值: 可嵌入 onPodConditions 数组元素的 PodFailurePolicyOnPodConditionsPattern YAML 字段片段；status 缺失时只含 type；非法入参中断渲染。

  示例:
    {{- include "definitions.podFailurePolicyOnPodConditionsPattern" (dict "type" "DisruptionTarget") }}
      // type: "DisruptionTarget"
    {{- include "definitions.podFailurePolicyOnPodConditionsPattern" (dict "status" "True" "type" "example.com/Ready") }}
      // status: "True"
      // type: "example.com/Ready"
*/ -}}
{{- define "definitions.podFailurePolicyOnPodConditionsPattern" -}}
  {{- /* status（string, 可选）: 先按 status、statusAlias 记录键是否提供，再经 base.get 可选取值、base.string.normalize 解码并 trim；非空时由 base.field 的允许值列表做大小写敏感终检并带引号输出，为空且键已提供时中断，键缺失时省略。 */ -}}
  {{- $allows := list "True" "False" "Unknown" }}
  {{- $statusPresent := or (hasKey . "status") (hasKey . "statusAlias") }}
  {{- $status := include "base.string.normalize" (include "base.get" (list . "status")) | trim }}
  {{- if $status }}
    {{- include "base.field" (list "status" $status "quote" $allows) }}
  {{- else if $statusPresent }}
    {{- fail "[definitions.podFailurePolicyOnPodConditionsPattern] status: must not be null or empty" }}
  {{- end }}

  {{- /* type（string, 必填）: base.get 以必填模式取值，base.string.normalize 按 YAML 标量语义解码并 trim；解码后为空时中断，非空时按 [前缀/]名称 语法交由 base.labelKey 校验，再以带引号标量输出。 */ -}}
  {{- $type := include "base.string.normalize" (include "base.get" (list . "type" (dict "required" true))) | trim }}
  {{- if not $type }}
    {{- fail "[definitions.podFailurePolicyOnPodConditionsPattern] type: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "type" (include "base.labelKey" (list $type "definitions.podFailurePolicyOnPodConditionsPattern" "type")) "quote") }}
{{- end }}
