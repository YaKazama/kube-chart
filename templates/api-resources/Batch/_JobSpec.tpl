{{- /*
  渲染 Kubernetes batch/v1 JobSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - activeDeadlineSeconds (integer, 可选): 正整数 int64，缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - backoffLimit (integer, 可选): 非负 int32，显式 0 输出；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - backoffLimitPerIndex (integer, 可选): 非负 int32，显式 0 输出；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - completionMode (string, 可选): 大小写不敏感归一化为 NonIndexed 或 Indexed；缺失时不输出。
    - completions (integer, 可选): 非负 int32，显式 0 输出；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - managedBy (string, 可选): 官方 domain-prefixed path，最长 63 字符；缺失时不输出。
    - manualSelector (boolean, 可选): 仅接受 true/false，缺失时不输出。
    - maxFailedIndexes (integer, 可选): 非负 int32，显式 0 输出；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - parallelism (integer, 可选): 非负 int32，显式 0 输出；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - podFailurePolicy (PodFailurePolicy, 可选): 原生 map 委托 definitions.podFailurePolicy 渲染；恢复为空 map 或子模板空输出时省略，非 map 中断。
    - podReplacementPolicy (string, 可选): 大小写不敏感归一化为 Failed 或 TerminatingOrFailed；缺失时不输出。
    - selector (LabelSelector, 可选): 原生 map 委托 definitions.labelSelector 渲染；恢复为空 map 或子模板空输出时省略，非 map 中断。
    - successPolicy (SuccessPolicy, 可选): 原生 map 委托 definitions.successPolicy 渲染；委托前注入本层 completions 作为索引上界；恢复为空 map 或子模板空输出时省略，非 map 中断。
    - suspend (boolean, 可选): 仅接受 true/false，缺失时不输出。
    - template (PodTemplateSpec, 必填): 透传当前上下文委托 core.podTemplateSpec 渲染；空输出时中断。
    - ttlSecondsAfterFinished (integer, 可选): 非负 int32，显式 0 输出；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。

  边界:
    - 以调用方传入的上下文为根，通过 base.get 直接解析 JobSpec 字段，不要求嵌套 spec 键；不输出 spec 父键、status 或控制字段。
    - 所有必填缺失与字段非法均中断；可选字段缺失或 null 不输出，由 Kubernetes API 默认值生效；显式空字符串与仅空白字符串中断。
    - 枚举先归一化再交 base.field 校验；布尔与整数的 YAML 文本先按 base.get 语义恢复。
    - 子模板自身失败原样向上传播；本模板自身失败消息使用 [batch.jobSpec] 前缀。

  入参: 当前上下文，JobSpec 字段由 base.get 直接解析，不要求嵌套 spec 键。

  返回值: 可嵌入 spec 下的 JobSpec YAML 字段片段。

  示例:
    {{- include "batch.jobSpec" . }}
*/ -}}
{{- define "batch.jobSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* activeDeadlineSeconds（integer）: 正整数 int64，缺失或 null 时不输出；显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_activeDeadlineSecondsRaw := include "base.get" (list . "activeDeadlineSeconds" (dict "allowEmpty" false)) }}
  {{- if $_activeDeadlineSecondsRaw }}
    {{- $_activeDeadlineSecondsText := include "base.scalar.int" (list $_activeDeadlineSecondsRaw true) }}
    {{- include "base.field" (list "activeDeadlineSeconds" (int (include "base.int.range" (list (int (include "base.int" $_activeDeadlineSecondsText)) 1))) "base.int") }}
  {{- end }}

  {{- /* backoffLimit（integer）: 非负 int32，显式 0 输出；缺失或 null 不输出，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_backoffLimitRaw := include "base.get" (list . "backoffLimit" (dict "allowEmpty" false)) }}
  {{- if $_backoffLimitRaw }}
    {{- $_backoffLimitText := include "base.scalar.int" (list $_backoffLimitRaw true) }}
    {{- include "base.field" (list "backoffLimit" (int (include "base.int.range" (list (int (include "base.int" $_backoffLimitText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* backoffLimitPerIndex（integer）: 非负 int32，显式 0 输出；缺失或 null 不输出，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_backoffLimitPerIndexRaw := include "base.get" (list . "backoffLimitPerIndex" (dict "allowEmpty" false)) }}
  {{- if $_backoffLimitPerIndexRaw }}
    {{- $_backoffLimitPerIndexText := include "base.scalar.int" (list $_backoffLimitPerIndexRaw true) }}
    {{- include "base.field" (list "backoffLimitPerIndex" (int (include "base.int.range" (list (int (include "base.int" $_backoffLimitPerIndexText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* completionMode（string）: 大小写不敏感归一化为 NonIndexed 或 Indexed；缺失时不输出。 */ -}}
  {{- $completionMode := include "base.string.normalize" (include "base.get" (list . "completionMode")) | trim }}
  {{- $completionModeAllows := list "NonIndexed" "Indexed" }}
  {{- if $completionMode }}
    {{- $completionMode = include "base.string.enum" (list $completionMode $completionModeAllows) }}
    {{- include "base.field" (list "completionMode" $completionMode "" $completionModeAllows) }}
  {{- end }}

  {{- /* completions（integer）: 非负 int32，显式 0 输出；缺失或 null 不输出，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_completionsRaw := include "base.get" (list . "completions" (dict "allowEmpty" false)) }}
  {{- if $_completionsRaw }}
    {{- $_completionsText := include "base.scalar.int" (list $_completionsRaw true) }}
    {{- include "base.field" (list "completions" (int (include "base.int.range" (list (int (include "base.int" $_completionsText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* managedBy（string）: 官方 domain-prefixed path，最长 63 字符；缺失时不输出。 */ -}}
  {{- $managedBy := include "base.string.normalize" (include "base.get" (list . "managedBy")) | trim }}
  {{- if $managedBy }}
    {{- if gt (len $managedBy) 63 }}
      {{- fail (printf "[batch.jobSpec] managedBy: must not exceed 63 characters, got '%d'" (len $managedBy)) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.BATCH.JOB.MANAGED_BY $managedBy) }}
      {{- fail (printf "[batch.jobSpec] managedBy: must be a domain-prefixed path, got '%s'" $managedBy) }}
    {{- end }}
    {{- include "base.field" (list "managedBy" $managedBy "quote") }}
  {{- end }}

  {{- /* manualSelector（boolean）: 仅接受 true/false，缺失时不输出。 */ -}}
  {{- $_manualSelectorRaw := include "base.get" (list . "manualSelector") | trim }}
  {{- if $_manualSelectorRaw }}
    {{- if not (or (eq $_manualSelectorRaw "true") (eq $_manualSelectorRaw "false")) }}
      {{- fail "[batch.jobSpec] manualSelector: must be a native boolean" }}
    {{- end }}
    {{- include "base.field" (list "manualSelector" (eq $_manualSelectorRaw "true") "base.bool") }}
  {{- end }}

  {{- /* maxFailedIndexes（integer）: 非负 int32，显式 0 输出；缺失或 null 不输出，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_maxFailedIndexesRaw := include "base.get" (list . "maxFailedIndexes" (dict "allowEmpty" false)) }}
  {{- if $_maxFailedIndexesRaw }}
    {{- $_maxFailedIndexesText := include "base.scalar.int" (list $_maxFailedIndexesRaw true) }}
    {{- include "base.field" (list "maxFailedIndexes" (int (include "base.int.range" (list (int (include "base.int" $_maxFailedIndexesText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* parallelism（integer）: 非负 int32，显式 0 输出；缺失或 null 不输出，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_parallelismRaw := include "base.get" (list . "parallelism" (dict "allowEmpty" false)) }}
  {{- if $_parallelismRaw }}
    {{- $_parallelismText := include "base.scalar.int" (list $_parallelismRaw true) }}
    {{- include "base.field" (list "parallelism" (int (include "base.int.range" (list (int (include "base.int" $_parallelismText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* podFailurePolicy（PodFailurePolicy）: 原生 map 委托 definitions.podFailurePolicy 渲染；恢复为空 map 时省略，非 map 中断，子模板空输出省略。 */ -}}
  {{- $podFailurePolicy := include "base.get" (list . "podFailurePolicy") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $podFailurePolicy) "true" }}
    {{- fail "[batch.jobSpec] podFailurePolicy: must be map type" }}
  {{- end }}
  {{- if $podFailurePolicy }}
    {{- $_podFailurePolicyRendered := include "definitions.podFailurePolicy" $podFailurePolicy | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_podFailurePolicyRendered) "true" }}
      {{- fail "[batch.jobSpec] podFailurePolicy: definitions.podFailurePolicy returned invalid YAML" }}
    {{- end }}
    {{- if $_podFailurePolicyRendered }}
      {{- include "base.field" (list "podFailurePolicy" $_podFailurePolicyRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* podReplacementPolicy（string）: 大小写不敏感归一化为 Failed 或 TerminatingOrFailed；缺失时不输出。 */ -}}
  {{- $podReplacementPolicy := include "base.string.normalize" (include "base.get" (list . "podReplacementPolicy")) | trim }}
  {{- $podReplacementPolicyAllows := list "Failed" "TerminatingOrFailed" }}
  {{- if $podReplacementPolicy }}
    {{- $podReplacementPolicy = include "base.string.enum" (list $podReplacementPolicy $podReplacementPolicyAllows) }}
    {{- include "base.field" (list "podReplacementPolicy" $podReplacementPolicy "" $podReplacementPolicyAllows) }}
  {{- end }}

  {{- /* selector（LabelSelector）: 原生 map 委托 definitions.labelSelector 渲染；恢复为空 map 时省略，非 map 中断，子模板空输出省略。 */ -}}
  {{- $selector := include "base.get" (list . "selector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $selector) "true" }}
    {{- fail "[batch.jobSpec] selector: must be map type" }}
  {{- end }}
  {{- if $selector }}
    {{- $_selectorRendered := include "definitions.labelSelector" $selector | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_selectorRendered) "true" }}
      {{- fail "[batch.jobSpec] selector: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if $_selectorRendered }}
      {{- include "base.field" (list "selector" $_selectorRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* successPolicy（SuccessPolicy）: 原生 map 委托 definitions.successPolicy 渲染；非空分支内注入 completions（缺失按 1）供规则计算索引上界，恢复为空 map 时省略，非 map 中断，子模板空输出省略。 */ -}}
  {{- $successPolicy := include "base.get" (list . "successPolicy") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $successPolicy) "true" }}
    {{- fail "[batch.jobSpec] successPolicy: must be map type" }}
  {{- end }}
  {{- if $successPolicy }}
    {{- $_successPolicyCompletions := 1 }}
    {{- if $_completionsRaw }}
      {{- $_successPolicyCompletions = int (include "base.int" (include "base.scalar.int" (list $_completionsRaw true))) }}
    {{- end }}
    {{- $_ := set $successPolicy "completions" $_successPolicyCompletions }}
    {{- $_successPolicyRendered := include "definitions.successPolicy" $successPolicy | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_successPolicyRendered) "true" }}
      {{- fail "[batch.jobSpec] successPolicy: definitions.successPolicy returned invalid YAML" }}
    {{- end }}
    {{- if $_successPolicyRendered }}
      {{- include "base.field" (list "successPolicy" $_successPolicyRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* suspend（boolean）: 仅接受 true/false，缺失时不输出。 */ -}}
  {{- $_suspendRaw := include "base.get" (list . "suspend") | trim }}
  {{- if $_suspendRaw }}
    {{- if not (or (eq $_suspendRaw "true") (eq $_suspendRaw "false")) }}
      {{- fail "[batch.jobSpec] suspend: must be a native boolean" }}
    {{- end }}
    {{- include "base.field" (list "suspend" (eq $_suspendRaw "true") "base.bool") }}
  {{- end }}

  {{- /* template（PodTemplateSpec）: 必填，透传当前上下文委托 core.podTemplateSpec 渲染；空输出时中断。 */ -}}
  {{- $template := include "core.podTemplateSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $template) "true" }}
    {{- fail "[batch.jobSpec] template: core.podTemplateSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $template }}
    {{- fail "[batch.jobSpec] template: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "template" $template "base.map") }}

  {{- /* ttlSecondsAfterFinished（integer）: 非负 int32，显式 0 输出；缺失或 null 不输出，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_ttlSecondsAfterFinishedRaw := include "base.get" (list . "ttlSecondsAfterFinished" (dict "allowEmpty" false)) }}
  {{- if $_ttlSecondsAfterFinishedRaw }}
    {{- $_ttlSecondsAfterFinishedText := include "base.scalar.int" (list $_ttlSecondsAfterFinishedRaw true) }}
    {{- include "base.field" (list "ttlSecondsAfterFinished" (int (include "base.int.range" (list (int (include "base.int" $_ttlSecondsAfterFinishedText)) 0 2147483647))) "base.int") }}
  {{- end }}
{{- end }}
