{{- /*
  渲染 Kubernetes DaemonSetSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - minReadySeconds (integer, 可选): 接受整数或无符号十进制整数字符串，缺失或 null 时不输出，显式空字符串与仅空白字符串中断；显式 0 与正值输出，上限 2147483647。
    - revisionHistoryLimit (integer, 可选): 接受整数或无符号十进制整数字符串，缺失或 null 时不输出，显式空字符串与仅空白字符串中断；允许显式 0，上限 2147483647。
    - selector (LabelSelector, 必填): 清洗字段并以用户标签左优合并基础标签后委托 definitions.labelSelector 渲染。
    - template (PodTemplateSpec, 必填): 透传原始上下文并委托 core.podTemplateSpec 渲染。
    - updateStrategy (DaemonSetUpdateStrategy, 可选): map 原样委托 definitions.daemonSetUpdateStrategy 渲染；字符串简写按 type、maxSurge、maxUnavailable 三段捕获，归一化时折叠引号后下传，由该模板完成 type 归一化与滚动参数渲染。

  边界:
    - 只输出 DaemonSetSpec 当前层字段，不包含 spec 父键；其余 DaemonSetSpec 字段静默忽略。
    - 两个整数字段均不内置默认值，缺失或 null 时不输出，由 Kubernetes API 自身默认值生效；显式空字符串与仅空白字符串中断；负数、越界与其他类型由 base.int 与 base.int.range 中断。
    - selector 缺失或为 null 时中断；恢复为 map 后只保留 matchLabels、matchExpressions 及其同名别名字段。
    - updateStrategy 的 type 归一化、枚举校验与 OnDelete 下的 rollingUpdate 抑制由 definitions.daemonSetUpdateStrategy 负责；本模板只做形态分派、字符串简写语法校验、捕获值引号折叠与字段写入。
    - updateStrategy 子模板返回空输出时省略该字段，不中断。
    - 子模板返回无效 YAML 或空结果时中断，非 map 结果由 base.map 中断。

  入参: 上下文 map，可包含上述 DaemonSetSpec 字段以及基础标签和 PodTemplateSpec 所需上下文。

  返回值: 可嵌入 DaemonSet 的 spec 下的 DaemonSetSpec YAML 字段片段。

  示例:
    {{- include "apps.daemonSetSpec" (dict "selector" (dict) "name" "demo") }}
*/ -}}
{{- define "apps.daemonSetSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* minReadySeconds（integer）: 缺失或 null 时不输出，由 API 默认值生效；显式空字符串与仅空白字符串中断；显式 0 与正整数渲染，上限 2147483647。 */ -}}
  {{- $_minReadySecondsRaw := include "base.get" (list . "minReadySeconds" (dict "allowEmpty" false)) }}
  {{- if $_minReadySecondsRaw }}
    {{- $_minReadySecondsText := include "base.scalar.int" (list $_minReadySecondsRaw true) }}
    {{- include "base.field" (list "minReadySeconds" (int (include "base.int.range" (list (int (include "base.int" $_minReadySecondsText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* revisionHistoryLimit（integer）: 缺失或 null 时不输出，由 API 默认值生效；显式空字符串与仅空白字符串中断；允许显式 0 并渲染 0，上限 2147483647。 */ -}}
  {{- $_revisionHistoryLimitRaw := include "base.get" (list . "revisionHistoryLimit" (dict "allowEmpty" false)) }}
  {{- if $_revisionHistoryLimitRaw }}
    {{- $_revisionHistoryLimitText := include "base.scalar.int" (list $_revisionHistoryLimitRaw true) }}
    {{- include "base.field" (list "revisionHistoryLimit" (int (include "base.int.range" (list (int (include "base.int" $_revisionHistoryLimitText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* selector（LabelSelector）: 必填，清洗字段并以用户标签左优合并基础标签后委托渲染。 */ -}}
  {{- $_selectorRaw := include "base.get" (list . "selector" (dict "required" true)) }}
  {{- if not $_selectorRaw }}
    {{- fail "[apps.daemonSetSpec] selector: required field is missing or null" }}
  {{- end }}
  {{- $_selectorParsed := $_selectorRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_selectorParsed) "true" }}
    {{- fail "[apps.daemonSetSpec] selector: must be map type" }}
  {{- end }}
  {{- $_selector := pick $_selectorParsed "matchExpressions" "matchLabels" "matchExpressionsAlias" "matchLabelsAlias" }}
  {{- $_baseLabels := include "base.labels" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_baseLabels) "true" }}
    {{- fail "[apps.daemonSetSpec] selector: base.labels returned invalid YAML" }}
  {{- end }}

  {{- $selector := mustMergeOverwrite (dict "matchLabels" (mustDeepCopy $_baseLabels)) (mustDeepCopy $_selector) }}
  {{- $selectorOutput := include "definitions.labelSelector" $selector | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $selectorOutput) "true" }}
    {{- fail "[apps.daemonSetSpec] selector: definitions.labelSelector returned invalid YAML" }}
  {{- end }}
  {{- if empty $selectorOutput }}
    {{- fail "[apps.daemonSetSpec] selector: definitions.labelSelector returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "selector" $selectorOutput "base.map") }}

  {{- /* template（PodTemplateSpec）: 必填，透传原始上下文并委托渲染。 */ -}}
  {{- $template := include "core.podTemplateSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $template) "true" }}
    {{- fail "[apps.daemonSetSpec] template: core.podTemplateSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $template }}
    {{- fail "[apps.daemonSetSpec] template: core.podTemplateSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "template" $template "base.map") }}

  {{- /* updateStrategy（DaemonSetUpdateStrategy）: 可选，map 原样委托；字符串简写捕获后折叠引号再委托 definitions.daemonSetUpdateStrategy 渲染。 */ -}}
  {{- $_updateStrategyRaw := include "base.get" (list . "updateStrategy") }}
  {{- if $_updateStrategyRaw }}
    {{- $_updateStrategyParsed := $_updateStrategyRaw | fromYaml }}
    {{- $updateStrategy := $_updateStrategyParsed }}

    {{- if eq (include "base.isFromYamlError" $_updateStrategyParsed) "true" }}
      {{- $_updateStrategyText := include "base.string.normalize" $_updateStrategyRaw | trim }}
      {{- $pattern := $_const.APPS.DAEMON_SET.UPDATE_STRATEGY }}
      {{- if not (mustRegexMatch $pattern $_updateStrategyText) }}
        {{- fail (printf "[apps.daemonSetSpec] updateStrategy: does not match %s, got '%s'" $pattern $_updateStrategyText) }}
      {{- end }}
      {{- $updateStrategy = dict
            "type" (trimAll "\"'" (mustRegexReplaceAll $pattern $_updateStrategyText "$1"))
            "rollingUpdate" (dict
              "maxSurge" (trimAll "\"'" (mustRegexReplaceAll $pattern $_updateStrategyText "$2"))
              "maxUnavailable" (trimAll "\"'" (mustRegexReplaceAll $pattern $_updateStrategyText "$3"))) }}
    {{- end }}

    {{- $updateStrategyOutput := include "definitions.daemonSetUpdateStrategy" $updateStrategy | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $updateStrategyOutput) "true" }}
      {{- fail "[apps.daemonSetSpec] updateStrategy: definitions.daemonSetUpdateStrategy returned invalid YAML" }}
    {{- end }}
    {{- if $updateStrategyOutput }}
      {{- include "base.field" (list "updateStrategy" $updateStrategyOutput "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
