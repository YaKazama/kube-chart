{{- /*
  渲染 Kubernetes DeploymentSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - minReadySeconds (integer, 可选): 接受整数或无符号十进制整数字符串，缺失或 null 时不输出，显式空字符串与仅空白字符串中断；显式 0 与正值输出，上限 2147483647。
    - paused (boolean, 可选): 缺失时使用 false，只接受原生 boolean。
    - progressDeadlineSeconds (integer, 可选): 接受整数、整数值浮点或无符号十进制整数字符串；缺失或 null 不输出，显式空字符串与仅空白字符串中断；0 不输出，正值输出，上限 2147483647。
    - replicas (integer, 可选): 接受整数、整数值浮点或无符号十进制整数字符串；缺失或 null 不输出，显式空字符串与仅空白字符串中断；允许显式 0，上限 2147483647。
    - revisionHistoryLimit (integer, 可选): 接受整数、整数值浮点或无符号十进制整数字符串；缺失或 null 不输出，显式空字符串与仅空白字符串中断；0 不输出，正值输出，上限 2147483647。
    - selector (LabelSelector, 必填): 合并基础标签后委托 definitions.labelSelector 渲染。
    - strategy (DeploymentStrategy, 可选): map 原样委托 apps.deploymentStrategy 渲染；字符串简写按 type、maxSurge、maxUnavailable 三段捕获，归一化时折叠引号后下传，由该模板完成 type 归一化与滚动参数渲染。
    - template (PodTemplateSpec, 必填): 透传原始上下文并委托 core.podTemplateSpec 渲染。

  边界:
    - 只输出 DeploymentSpec 当前层字段，不包含 spec 父键；不解析 LabelSelector、DeploymentStrategy 与 PodTemplateSpec 的内部结构。
    - strategy 的 type 归一化、type 枚举校验与 Recreate 下的 rollingUpdate 抑制由 apps.deploymentStrategy 负责；本模板只做形态分派、字符串简写语法校验、捕获值引号折叠与字段写入。
    - strategy 子模板返回空输出时省略 strategy 字段，不中断。
    - 四个整数字段均不内置默认值，缺失或 null 时不输出，由 Kubernetes API 自身默认值生效；显式空字符串与仅空白字符串中断；全部接受无符号十进制整数字符串，小数浮点与其他类型由 base.int 中断。

  入参: 上下文 map，可包含上述 DeploymentSpec 字段以及基础标签和 PodTemplateSpec 所需上下文。

  返回值: 可嵌入 Deployment 的 spec 下的 DeploymentSpec YAML 字段片段。

  示例:
    {{- include "apps.deploymentSpec" (dict "selector" (dict)) }}
*/ -}}
{{- define "apps.deploymentSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* minReadySeconds（integer）: 缺失或 null 时不输出，由 API 默认值生效；显式空字符串与仅空白字符串中断；显式 0 与正整数渲染，上限 2147483647。 */ -}}
  {{- $_minReadySecondsRaw := include "base.get" (list . "minReadySeconds" (dict "allowEmpty" false)) }}
  {{- if $_minReadySecondsRaw }}
    {{- $_minReadySecondsText := include "base.scalar.int" (list $_minReadySecondsRaw true) }}
    {{- include "base.field" (list "minReadySeconds" (int (include "base.int.range" (list (int (include "base.int" $_minReadySecondsText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* paused（boolean）: 缺失时使用 false，只接受原生 boolean。 */ -}}
  {{- $_pausedRaw := include "base.get" (list . "paused") | trim }}
  {{- if not $_pausedRaw }}
    {{- $_pausedRaw = "false" }}
  {{- end }}
  {{- if not (or (eq $_pausedRaw "true") (eq $_pausedRaw "false")) }}
    {{- fail "[apps.deploymentSpec] paused: must be a native boolean" }}
  {{- end }}
  {{- include "base.field" (list "paused" (eq $_pausedRaw "true") "base.bool") }}

  {{- /* progressDeadlineSeconds（integer）: 缺失或 null 时不输出，由 API 默认值生效；显式空字符串与仅空白字符串中断；仅正整数渲染，显式 0 视为 0 值不输出，上限 2147483647。 */ -}}
  {{- $_progressDeadlineSecondsRaw := include "base.get" (list . "progressDeadlineSeconds" (dict "allowEmpty" false)) }}
  {{- if $_progressDeadlineSecondsRaw }}
    {{- $_progressDeadlineSecondsText := include "base.scalar.int" (list $_progressDeadlineSecondsRaw true) }}
    {{- $_progressDeadlineSecondsValue := int (include "base.int.range" (list (int (include "base.int" $_progressDeadlineSecondsText)) 0 2147483647)) }}
    {{- if gt $_progressDeadlineSecondsValue 0 }}
      {{- include "base.field" (list "progressDeadlineSeconds" $_progressDeadlineSecondsValue "base.int") }}
    {{- end }}
  {{- end }}

  {{- /* replicas（integer）: 缺失或 null 时不输出，由 API 默认值生效；显式空字符串与仅空白字符串中断；接受整数、整数值浮点与无符号十进制整数字符串，允许显式 0 并渲染 0，上限 2147483647。 */ -}}
  {{- $_replicasRaw := include "base.get" (list . "replicas" (dict "allowEmpty" false)) }}
  {{- if $_replicasRaw }}
    {{- $_replicasText := include "base.scalar.int" (list $_replicasRaw true) }}
    {{- include "base.field" (list "replicas" (int (include "base.int.range" (list (int (include "base.int" $_replicasText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* revisionHistoryLimit（integer）: 缺失或 null 时不输出，由 API 默认值生效；显式空字符串与仅空白字符串中断；仅正整数渲染，显式 0 视为 0 值不输出，上限 2147483647。 */ -}}
  {{- $_revisionHistoryLimitRaw := include "base.get" (list . "revisionHistoryLimit" (dict "allowEmpty" false)) }}
  {{- if $_revisionHistoryLimitRaw }}
    {{- $_revisionHistoryLimitText := include "base.scalar.int" (list $_revisionHistoryLimitRaw true) }}
    {{- $_revisionHistoryLimitValue := int (include "base.int.range" (list (int (include "base.int" $_revisionHistoryLimitText)) 0 2147483647)) }}
    {{- if gt $_revisionHistoryLimitValue 0 }}
      {{- include "base.field" (list "revisionHistoryLimit" $_revisionHistoryLimitValue "base.int") }}
    {{- end }}
  {{- end }}

  {{- /* selector（LabelSelector）: 必填，清洗字段并以用户标签左优合并基础标签后委托渲染。 */ -}}
  {{- $_selectorRaw := include "base.get" (list . "selector" (dict "required" true)) }}
  {{- if not $_selectorRaw }}
    {{- fail "[apps.deploymentSpec] selector: required field is missing or null" }}
  {{- end }}
  {{- $_selectorParsed := $_selectorRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_selectorParsed) "true" }}
    {{- fail "[apps.deploymentSpec] selector: must be map type" }}
  {{- end }}
  {{- $_selector := pick $_selectorParsed "matchExpressions" "matchLabels" "matchExpressionsAlias" "matchLabelsAlias" }}
  {{- $_baseLabels := include "base.labels" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_baseLabels) "true" }}
    {{- fail "[apps.deploymentSpec] selector: base.labels returned invalid YAML" }}
  {{- end }}

  {{- $selector := mustMerge $_selector (dict "matchLabels" $_baseLabels) }}
  {{- $selectorOutput := include "definitions.labelSelector" $selector | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $selectorOutput) "true" }}
    {{- fail "[apps.deploymentSpec] selector: definitions.labelSelector returned invalid YAML" }}
  {{- end }}
  {{- if empty $selectorOutput }}
    {{- fail "[apps.deploymentSpec] selector: definitions.labelSelector returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "selector" $selectorOutput "base.map") }}

  {{- /* strategy（DeploymentStrategy）: 可选，map 原样委托；字符串简写捕获后折叠引号再委托 apps.deploymentStrategy 渲染。 */ -}}
  {{- $_strategyRaw := include "base.get" (list . "strategy") }}
  {{- if $_strategyRaw }}
    {{- $strategy := $_strategyRaw | fromYaml }}

    {{- if eq (include "base.isFromYamlError" $strategy) "true" }}
      {{- $_strategyString := include "base.string.normalize" $_strategyRaw | trim }}
      {{- $pattern := $_const.APPS.DEPLOYMENT.STRATEGY }}
      {{- if not (mustRegexMatch $pattern $_strategyString) }}
        {{- fail (printf "[apps.deploymentSpec] strategy: does not match %s, got '%s'" $pattern $_strategyString) }}
      {{- end }}
      {{- $strategy = dict
            "type" (trimAll "\"'" (mustRegexReplaceAll $pattern $_strategyString "$1"))
            "rollingUpdate" (dict
              "maxSurge" (trimAll "\"'" (mustRegexReplaceAll $pattern $_strategyString "$2"))
              "maxUnavailable" (trimAll "\"'" (mustRegexReplaceAll $pattern $_strategyString "$3"))) }}
    {{- end }}

    {{- $strategyOutput := include "apps.deploymentStrategy" $strategy | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $strategyOutput) "true" }}
      {{- fail "[apps.deploymentSpec] strategy: apps.deploymentStrategy returned invalid YAML" }}
    {{- end }}
    {{- if $strategyOutput }}
      {{- include "base.field" (list "strategy" $strategyOutput "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* template（PodTemplateSpec）: 必填，透传原始上下文并委托渲染。 */ -}}
  {{- $template := include "core.podTemplateSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $template) "true" }}
    {{- fail "[apps.deploymentSpec] template: core.podTemplateSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $template }}
    {{- fail "[apps.deploymentSpec] template: core.podTemplateSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "template" $template "base.map") }}
{{- end }}
