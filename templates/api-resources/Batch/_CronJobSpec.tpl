{{- /*
  渲染 Kubernetes batch/v1 CronJobSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - concurrencyPolicy (string, 可选): 大小写不敏感归一化为 Allow、Forbid 或 Replace；缺失时不输出。
    - failedJobsHistoryLimit (integer, 可选): 非负 int32，显式 0 输出；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - jobTemplate (JobTemplateSpec, 必填): 透传当前上下文委托 definitions.jobTemplateSpec 渲染；空输出时中断。
    - schedule (string, 必填): 7 个时间宏或 5 字段 Linux crontab，经正则校验；非法时中断。
    - startingDeadlineSeconds (integer, 可选): 非负 int64，显式 0 输出；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - successfulJobsHistoryLimit (integer, 可选): 非负 int32，显式 0 输出；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - suspend (boolean, 可选): 仅接受原生 boolean；缺失时不输出。
    - timeZone (string, 可选): 非空字符串按带引号标量输出。

  边界:
    - 以调用方传入的上下文为根，通过 base.get 解析 CronJobSpec 字段；不输出 spec 父键、status 或控制字段。
    - 所有必填缺失与字段非法均中断；可选字段缺失或 null 不输出，由 Kubernetes API 默认值生效；显式空字符串与仅空白字符串中断。
    - 布尔与数值字段的 YAML 文本先按 base.get 语义恢复；枚举先归一化再交 base.field 校验。
    - 本模板自身失败消息使用 [batch.cronJobSpec] 前缀；委托子模板时保留其自身前缀。

  入参: 当前上下文，CronJobSpec 字段由 base.get 解析。

  返回值: 可嵌入 spec 下的 CronJobSpec YAML 字段片段。

  示例:
    {{- include "batch.cronJobSpec" (dict "schedule" "@daily" "jobTemplate" (dict "backoffLimit" 1)) }}
*/ -}}
{{- define "batch.cronJobSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* concurrencyPolicy（string, 可选）: 大小写不敏感归一化后按官方枚举校验渲染。 */ -}}
  {{- $concurrencyPolicy := include "base.string.normalize" (include "base.get" (list . "concurrencyPolicy")) | trim }}
  {{- $concurrencyPolicyAllows := list "Allow" "Forbid" "Replace" }}
  {{- if $concurrencyPolicy }}
    {{- $concurrencyPolicy = include "base.string.enum" (list $concurrencyPolicy $concurrencyPolicyAllows) }}
    {{- include "base.field" (list "concurrencyPolicy" $concurrencyPolicy "" $concurrencyPolicyAllows) }}
  {{- end }}

  {{- /* failedJobsHistoryLimit（integer, 可选）: 非负 int32，显式 0 输出；缺失或 null 不输出，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_failedJobsHistoryLimitRaw := include "base.get" (list . "failedJobsHistoryLimit" (dict "allowEmpty" false)) }}
  {{- if $_failedJobsHistoryLimitRaw }}
    {{- $_failedJobsHistoryLimitText := include "base.scalar.int" (list $_failedJobsHistoryLimitRaw true) }}
    {{- include "base.field" (list "failedJobsHistoryLimit" (int (include "base.int.range" (list (int (include "base.int" $_failedJobsHistoryLimitText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* jobTemplate（JobTemplateSpec, 必填）: 透传当前上下文委托 definitions.jobTemplateSpec 渲染；空输出时中断。 */ -}}
  {{- $jobTemplate := include "definitions.jobTemplateSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $jobTemplate) "true" }}
    {{- fail "[batch.cronJobSpec] jobTemplate: definitions.jobTemplateSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $jobTemplate }}
    {{- fail "[batch.cronJobSpec] jobTemplate: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "jobTemplate" $jobTemplate "base.map") }}

  {{- /* schedule（string, 必填）: 7 个时间宏或 5 字段 Linux crontab，正则校验失败时中断。 */ -}}
  {{- $schedule := include "base.string.normalize" (include "base.get" (list . "schedule" (dict "required" true))) | trim }}
  {{- if not $schedule }}
    {{- fail "[batch.cronJobSpec] schedule: required field is missing or empty" }}
  {{- end }}
  {{- if not (mustRegexMatch $_const.BATCH.CRON_JOB.SCHEDULE $schedule) }}
    {{- fail (printf "[batch.cronJobSpec] schedule: does not match crontab format, got '%s'" $schedule) }}
  {{- end }}
  {{- include "base.field" (list "schedule" $schedule "quote") }}

  {{- /* startingDeadlineSeconds（integer, 可选）: 非负 int64，显式 0 输出；缺失或 null 不输出，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_startingDeadlineSecondsRaw := include "base.get" (list . "startingDeadlineSeconds" (dict "allowEmpty" false)) }}
  {{- if $_startingDeadlineSecondsRaw }}
    {{- $_startingDeadlineSecondsText := include "base.scalar.int" (list $_startingDeadlineSecondsRaw true) }}
    {{- include "base.field" (list "startingDeadlineSeconds" (int (include "base.int.range" (list (int (include "base.int" $_startingDeadlineSecondsText)) 0))) "base.int") }}
  {{- end }}

  {{- /* successfulJobsHistoryLimit（integer, 可选）: 非负 int32，显式 0 输出；缺失或 null 不输出，显式空字符串与仅空白字符串中断。 */ -}}
  {{- $_successfulJobsHistoryLimitRaw := include "base.get" (list . "successfulJobsHistoryLimit" (dict "allowEmpty" false)) }}
  {{- if $_successfulJobsHistoryLimitRaw }}
    {{- $_successfulJobsHistoryLimitText := include "base.scalar.int" (list $_successfulJobsHistoryLimitRaw true) }}
    {{- include "base.field" (list "successfulJobsHistoryLimit" (int (include "base.int.range" (list (int (include "base.int" $_successfulJobsHistoryLimitText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* suspend（boolean, 可选）: 仅接受原生 boolean，缺失时不输出。 */ -}}
  {{- $_suspendRaw := include "base.get" (list . "suspend") | trim }}
  {{- if $_suspendRaw }}
    {{- if not (or (eq $_suspendRaw "true") (eq $_suspendRaw "false")) }}
      {{- fail "[batch.cronJobSpec] suspend: must be a native boolean" }}
    {{- end }}
    {{- include "base.field" (list "suspend" (eq $_suspendRaw "true") "base.bool") }}
  {{- end }}

  {{- /* timeZone（string, 可选）: 非空时按带引号标量输出。 */ -}}
  {{- $timeZone := include "base.string.normalize" (include "base.get" (list . "timeZone")) | trim }}
  {{- if $timeZone }}
    {{- include "base.field" (list "timeZone" $timeZone "quote") }}
  {{- end }}
{{- end }}
