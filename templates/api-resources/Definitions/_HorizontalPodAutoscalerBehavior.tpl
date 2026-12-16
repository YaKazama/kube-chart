{{- /*
  渲染 Kubernetes HorizontalPodAutoscalerBehavior 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - scaleDown (HPAScalingRules, 可选): 支持 map 或 `<stabilizationWindowSeconds> <selectPolicy> [tolerance] policies (<type> <value> <periodSeconds>, ...)` 简写，委托 definitions.hpaScalingRules。
    - scaleUp (HPAScalingRules, 可选): 规则同 scaleDown。

  边界: 只输出 scaleDown 与 scaleUp；缺失、null、空 map、空字符串或仅空白字符串时省略；非 map 非 string 或简写不匹配时中断；未定义键忽略。

  入参: 上下文 map，包含可选的 scaleDown、scaleUp，值可为 map 或 string 简写。

  返回值: HorizontalPodAutoscalerBehavior 的 YAML 字段片段；无有效字段时为空。

  示例:
    {{- include "definitions.horizontalPodAutoscalerBehavior" (dict "scaleDown" "300 Min policies (Pods 4 60)") }}
*/ -}}
{{- define "definitions.horizontalPodAutoscalerBehavior" -}}
  {{- /* scaleDown（HPAScalingRules, 可选）: 归一为规则上下文后委托 definitions.hpaScalingRules 渲染。 */ -}}
  {{- $scaleDown := include "definitions.horizontalPodAutoscalerBehavior.scale" (list . "scaleDown") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $scaleDown) "true" }}
    {{- fail "[definitions.horizontalPodAutoscalerBehavior] scaleDown: definitions.horizontalPodAutoscalerBehavior.scale returned invalid YAML" }}
  {{- end }}
  {{- if $scaleDown }}
    {{- $_rendered := include "definitions.hpaScalingRules" $scaleDown | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.horizontalPodAutoscalerBehavior] scaleDown: definitions.hpaScalingRules returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "scaleDown" $_rendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* scaleUp（HPAScalingRules, 可选）: 归一为规则上下文后委托 definitions.hpaScalingRules 渲染。 */ -}}
  {{- $scaleUp := include "definitions.horizontalPodAutoscalerBehavior.scale" (list . "scaleUp") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $scaleUp) "true" }}
    {{- fail "[definitions.horizontalPodAutoscalerBehavior] scaleUp: definitions.horizontalPodAutoscalerBehavior.scale returned invalid YAML" }}
  {{- end }}
  {{- if $scaleUp }}
    {{- $_rendered := include "definitions.hpaScalingRules" $scaleUp | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.horizontalPodAutoscalerBehavior] scaleUp: definitions.hpaScalingRules returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "scaleUp" $_rendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}

{{- /*
  归一化 HorizontalPodAutoscalerBehavior 的单个扩缩容规则字段为 HPAScalingRules 上下文。

  行为: 字段缺失、null、空 map、空字符串或仅空白字符串时输出空内容；有效 map 原样返回；string 简写解析为规则上下文 map 后返回；非 map 非 string 或简写不匹配、括号内无有效策略时中断。

  入参: list [上下文 map, 字段名]，字段名为 scaleDown 或 scaleUp。

  边界: 只做取值、类型分派与简写解析，不渲染字段、不校验规则字段语义；未定义键忽略。

  返回值: 可 fromYaml 解析的 HPAScalingRules 上下文 YAML map 文本；无有效内容时为空。

  示例:
    {{- include "definitions.horizontalPodAutoscalerBehavior.scale" (list (dict "scaleDown" "300 Min policies (Pods 4 60)") "scaleDown") }}
*/ -}}
{{- define "definitions.horizontalPodAutoscalerBehavior.scale" -}}
  {{- $ctx := index . 0 }}
  {{- $field := index . 1 }}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- $_raw := include "base.get" (list $ctx $field) | trim }}
  {{- if $_raw }}
    {{- $rules := dict }}
    {{- $_parsed := $_raw | fromYaml }}
    {{- if ne (include "base.isFromYamlError" $_parsed) "true" }}
      {{- $rules = $_parsed }}

    {{- else }}
      {{- $_array := $_raw | fromYamlArray }}
      {{- if ne (include "base.isFromYamlArrayError" $_array) "true" }}
        {{- fail (printf "[definitions.horizontalPodAutoscalerBehavior] %s: must be object or string type, got 'slice'" $field) }}
      {{- end }}
      {{- $_scalar := include "base.scalar" $_raw | fromYaml }}
      {{- if ne $_scalar.kind "string" }}
        {{- fail (printf "[definitions.horizontalPodAutoscalerBehavior] %s: must be object or string type, got '%s'" $field $_scalar.kind) }}
      {{- end }}
      {{- $_text := trim $_scalar.value }}
      {{- if $_text }}
        {{- $pattern := $const.K8S.HORIZONTAL_POD_AUTOSCALER.SCALING_RULES }}
        {{- if not (mustRegexMatch $pattern $_text) }}
          {{- fail (printf "[definitions.horizontalPodAutoscalerBehavior] %s: does not match '<stabilizationWindowSeconds> <selectPolicy> [tolerance] policies (<type> <value> <periodSeconds>, ...)'" $field) }}
        {{- end }}
        {{- $_policies := list }}
        {{- range $_item := mustRegexSplit $const.SPLIT.COMMA (mustRegexReplaceAll $pattern $_text "$4" | trim) -1 }}
          {{- $_policy := trim $_item }}
          {{- if $_policy }}
            {{- $_policies = mustAppend $_policies $_policy }}
          {{- end }}
        {{- end }}
        {{- if not $_policies }}
          {{- fail (printf "[definitions.horizontalPodAutoscalerBehavior] %s: policies must contain at least one element" $field) }}
        {{- end }}
        {{- $rules = dict
              "policies" $_policies
              "selectPolicy" (trimAll "\"'" (mustRegexReplaceAll $pattern $_text "$2"))
              "stabilizationWindowSeconds" (trimAll "\"'" (mustRegexReplaceAll $pattern $_text "$1"))
              "tolerance" (trimAll "\"'" (mustRegexReplaceAll $pattern $_text "$3")) }}
      {{- end }}
    {{- end }}
    {{- if $rules }}
      {{- toYamlPretty $rules }}
    {{- end }}
  {{- end }}
{{- end }}
