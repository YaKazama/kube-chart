{{- /*
  渲染 Kubernetes ResourceFieldSelector 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - containerName (string, 可选): 非空时以带引号标量输出。
    - divisor (Quantity, 可选): 按 YAML 标量语义归一化并 trim；非空时按 resource 类型选择 CPU、内存或存储规则，cpu 只接受非负整数或 <integer>m，memory 与 ephemeral-storage 只接受 <integer><单位>，其中 ephemeral-storage 使用存储类别。
    - resource (string, 必填): 按 EnvVarSource 支持的资源名校验后以带引号标量输出。
    - 输入支持字段 map 或 `<resource> [containerName] [divisor]` 字符串简写；字符串为空时返回空内容。

  边界:
    - 只输出 containerName、divisor 与 resource，不包含 resourceFieldRef 父键。
    - 字符串简写按空白或逗号切分并去空；超出 divisor 的段忽略。
    - 除上述三个字段以外的入参字段静默忽略。
    - resource 的允许形态由 base.env 的 K8S.RESOURCE_FIELD 收口；divisor 由 base.quantity 按 resource 选择 cpu、memory 或 storage 类别校验，并以 base.rawString 输出。
    - cpu 不接受小数核值、指数、符号与 m 以外的单位；memory 与 ephemeral-storage 必须带 binarySI 或 decimalSI 单位。
    - divisor 缺省或为空白时不输出，不补官方默认值 1。
    - 不校验 containerName 对应的容器是否存在，不处理 EnvFiles 特性门禁。

  入参: 字段 map 或 `<resource> [containerName] [divisor]` 字符串简写:
    - containerName (string, 可选)   容器名，在卷场景下必填
    - divisor       (Quantity, 可选) 输出的量值单位，缺省等价于 1
    - resource      (string, 必填)   所选资源，如 limits.cpu

  返回值: 可嵌入 resourceFieldRef 位置的 YAML 字段片段。

  示例:
    {{- include "definitions.resourceFieldSelector" (dict "resource" "limits.cpu") }}
    {{- include "definitions.resourceFieldSelector" (dict "containerName" "app" "divisor" "1m" "resource" "limits.cpu") }}
    {{- include "definitions.resourceFieldSelector" (dict "divisor" "500m" "resource" "limits.cpu") }}
*/ -}}
{{- define "definitions.resourceFieldSelector" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $ctx := . }}
  {{- if kindIs "string" . }}
    {{- $_parts := mustWithout (mustRegexSplit $const.SPLIT.SPACE_COMMA (trim .) -1) "" }}
    {{- $ctx = dict }}
    {{- if ge (len $_parts) 1 }}
      {{- $_ := set $ctx "resource" (index $_parts 0) }}
      {{- if ge (len $_parts) 2 }}
        {{- $_ := set $ctx "containerName" (index $_parts 1) }}
      {{- end }}
      {{- if ge (len $_parts) 3 }}
        {{- $_ := set $ctx "divisor" (index $_parts 2) }}
      {{- end }}
    {{- end }}
  {{- else if not (kindIs "map" .) }}
    {{- fail (printf "[definitions.resourceFieldSelector] input: must be object or string, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- if or (not (kindIs "string" .)) $ctx }}

    {{- /* containerName（string, 可选）: 非空时以带引号标量输出。 */ -}}
    {{- $containerName := include "base.string.normalize" (include "base.get" (list $ctx "containerName")) | trim }}
    {{- if $containerName }}
      {{- include "base.field" (list "containerName" $containerName "quote") }}
    {{- end }}

    {{- /* resource（string, 必填）: 解码后判空，再按 K8S.RESOURCE_FIELD 限定为官方支持的资源名；输出调用推迟到 divisor 之后以保持字段顺序。 */ -}}
    {{- $resource := include "base.string.normalize" (include "base.get" (list $ctx "resource" (dict "required" true))) | trim }}
    {{- if not $resource }}
      {{- fail "[definitions.resourceFieldSelector] resource: required field is missing or empty" }}
    {{- end }}
    {{- if not (mustRegexMatch $const.K8S.RESOURCE_FIELD $resource) }}
      {{- fail (printf "[definitions.resourceFieldSelector] resource: '%s' is not a supported resource" $resource) }}
    {{- end }}

    {{- /* divisor（Quantity, 可选）: 按 YAML 标量语义归一化并 trim 后为空时按缺省处理；非空时按 resource 类型选择 CPU、内存或存储规则，由对应能力校验并输出。 */ -}}
    {{- $divisor := (include "base.scalar" (include "base.get" (list $ctx "divisor") | trim) | fromYaml).value | trim }}
    {{- if $divisor }}
      {{- $isCpu := hasSuffix ".cpu" $resource }}
      {{- $isStorage := hasSuffix ".ephemeral-storage" $resource }}
      {{- if and (not $isCpu) (not (mustRegexMatch $const.K8S.QUANTITY_MEMORY $divisor)) }}
        {{- fail (printf "[definitions.resourceFieldSelector] divisor: '%s' must be <integer><unit> for resource '%s'" $divisor $resource) }}
      {{- end }}
      {{- $category := "memory" }}
      {{- if $isCpu }}
        {{- $category = "cpu" }}
      {{- else if $isStorage }}
        {{- $category = "storage" }}
      {{- end }}
      {{- $divisor = include "base.quantity" (list $divisor $category) }}
      {{- include "base.field" (list "divisor" $divisor "base.rawString") }}
    {{- end }}

    {{- include "base.field" (list "resource" $resource "quote") }}
  {{- end }}
{{- end }}
