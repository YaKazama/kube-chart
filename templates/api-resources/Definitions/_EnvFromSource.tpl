{{- /*
  渲染 Kubernetes EnvFromSource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - configMapRef (ConfigMapEnvSource, 与 secretRef 互斥): 值为 map 时原样透传；为 string 时按 name、optional 位次组装；委托 definitions.configMapEnvSource。
    - prefix (string, 可选): 非空时原样输出，不校验内容。
    - secretRef (SecretEnvSource, 与 configMapRef 互斥): 值为 map 时原样透传；为 string 时按 name、optional 位次组装；委托 definitions.secretEnvSource。
    - 输入支持 EnvFromSource 字段 map 或 `<configMap|cm|secret> <name> [prefix] [optional]` 字符串简写；字符串由本模板解析为字段 map 后再渲染。

  边界:
    - 只输出当前出现的引用字段与可选 prefix，不包含 envFrom 父键或数组包装；父键与数组由调用方负责。
    - configMapRef 与 secretRef 必须恰好出现一个；两个并存时中断并列出实际字段名，都未出现时中断并指明必须提供其中一个。
    - 引用字段识别与取值经 base.get：同级 `<字段>Alias` 非空时优先于规范键，空别名回退规范键；别名与规范键共同参与互斥计数，输出键仍为规范字段名。
    - 引用值为 map 时不做校验、补全或改写；为 string 时以空白或逗号切分，首段为 name、次段为 optional，多余段忽略，无有效段时中断。
    - 引用值既不是 map 也不是 string 时中断，失败消息包含字段名。
    - 引用值为空字符串或只含空白时中断，避免输出只有 prefix 的非法 EnvFromSource 对象。
    - 字符串简写不匹配时中断；简写中的引用名与 optional 继续以 string 交给引用子模板解析。
    - prefix 缺失、为 null 或为空字符串时不输出该键；不是 string 时由 base.string.normalize 中断。

  入参: EnvFromSource 字段 map，或 `<configMap|cm|secret> <name> [prefix] [optional]` 字符串简写，可包含以下字段:
    - configMapRef (ConfigMapEnvSource, 与 secretRef 互斥)
    - prefix       (string, 可选)
    - secretRef    (SecretEnvSource, 与 configMapRef 互斥)

  返回值: 可嵌入 envFrom 数组项的 YAML 字段片段；无有效内容时为空内容。

  示例:
    {{- include "definitions.envFromSource" (dict "configMapRef" (dict "name" "cfg")) }}
    {{- include "definitions.envFromSource" (dict "secretRef" "db-creds true" "prefix" "/db") }}
    {{- include "definitions.envFromSource" "secret db-creds /db true" }}
*/ -}}
{{- define "definitions.envFromSource" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* 输入归一: 字段 map 直接使用；字符串按 envFrom 简写解析为字段 map；其余类型中断。 */ -}}
  {{- $ctx := . }}
  {{- if kindIs "string" . }}
    {{- $_text := trim . }}
    {{- if not (mustRegexMatch $const.K8S.ENV_FROM $_text) }}
      {{- fail (printf "[definitions.envFromSource] input: '%s' does not match '<configMap|cm|secret> <name> [prefix] [optional]'" $_text) }}
    {{- end }}
    {{- $_keywords := dict "cm" "configMapRef" "configmap" "configMapRef" "secret" "secretRef" }}
    {{- $_refKey := get $_keywords (lower (mustRegexReplaceAll $const.K8S.ENV_FROM $_text "$1" | trim)) }}
    {{- $_ref := dict "name" (mustRegexReplaceAll $const.K8S.ENV_FROM $_text "$2" | trim) }}
    {{- $_optional := mustRegexReplaceAll $const.K8S.ENV_FROM $_text "$4" | trim }}
    {{- if $_optional }}
      {{- $_ := set $_ref "optional" $_optional }}
    {{- end }}
    {{- $_prefix := mustRegexReplaceAll $const.K8S.ENV_FROM $_text "$3" | trim }}
    {{- $ctx = dict $_refKey $_ref }}
    {{- if $_prefix }}
      {{- $_ := set $ctx "prefix" $_prefix }}
    {{- end }}
  {{- else if not (kindIs "map" .) }}
    {{- fail (printf "[definitions.envFromSource] input: must be object or string, got '%s'" (kindOf .)) }}
  {{- end }}

  {{- /* configMapRef 与 secretRef（互斥关联字段，必须恰好出现一个）: 经 base.get 完成互斥校验，再由同一布尔量派生字段名与子模板名。 */ -}}
  {{- $values := dict }}
  {{- range $_key := list "configMapRef" "secretRef" }}
    {{- $_rawYaml := include "base.get" (list $ctx $_key) }}
    {{- if or (hasKey $ctx $_key) (ne (trim $_rawYaml) "") }}
      {{- $_ := set $values $_key $_rawYaml }}
    {{- end }}
  {{- end }}
  {{- $hasConfigMapRef := hasKey $values "configMapRef" }}
  {{- $hasSecretRef := hasKey $values "secretRef" }}
  {{- if eq $hasConfigMapRef $hasSecretRef }}
    {{- $_present := list }}
    {{- if $hasConfigMapRef }}
      {{- $_present = mustAppend $_present "configMapRef" }}
    {{- end }}
    {{- if $hasSecretRef }}
      {{- $_present = mustAppend $_present "secretRef" }}
    {{- end }}
    {{- fail (printf "[definitions.envFromSource] fields: exactly one of 'configMapRef' or 'secretRef' is required, got '%v'" (join ", " $_present)) }}
  {{- end }}
  {{- $refKey := ternary "configMapRef" "secretRef" $hasConfigMapRef }}
  {{- $refDefine := ternary "definitions.configMapEnvSource" "definitions.secretEnvSource" $hasConfigMapRef }}
  {{- $_raw := get $ctx $refKey }}
  {{- if ne (trim (get $values $refKey)) "" }}
    {{- $_wrapped := printf "v:\n%s" (indent 2 (get $values $refKey)) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_wrapped) "true" }}
      {{- fail (printf "[definitions.envFromSource] %s: base.get returned invalid YAML" $refKey) }}
    {{- end }}
    {{- $_raw = index $_wrapped "v" }}
  {{- end }}

  {{- /* 引用值归一: string 按 name、optional 位次组装，无有效段时中断；map 原样透传；其余类型中断。 */ -}}
  {{- $ref := dict }}
  {{- if kindIs "string" $_raw }}
    {{- $_parts := mustWithout (mustRegexSplit $const.SPLIT.SPACE_COMMA (trim $_raw) -1) "" }}
    {{- if eq (len $_parts) 0 }}
      {{- fail (printf "[definitions.envFromSource] %s.name: required field is missing or empty" $refKey) }}
    {{- end }}
    {{- $_ := set $ref "name" (index $_parts 0) }}
    {{- if ge (len $_parts) 2 }}
      {{- $_ := set $ref "optional" (index $_parts 1) }}
    {{- end }}

  {{- else if kindIs "map" $_raw }}
    {{- $ref = $_raw }}

  {{- else }}
    {{- fail (printf "[definitions.envFromSource] %s: must be object or string, got '%s'" $refKey (kindOf $_raw)) }}
  {{- end }}

  {{- /* 委托引用子模板: 结果非法 YAML 时中断，非空时以 base.field 与 base.map 渲染为片段。 */ -}}
  {{- $refFragment := "" }}
  {{- $_rendered := include $refDefine $ref | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
    {{- fail (printf "[definitions.envFromSource] %s: invalid YAML output from %s" $refKey $refDefine) }}
  {{- end }}
  {{- if $_rendered }}
    {{- $refFragment = include "base.field" (list $refKey $_rendered "base.map") }}
  {{- end }}

  {{- /* prefix（string, 可选）: 经 base.get 与 YAML 标量解码取值，非空时原样以带引号标量输出为片段。 */ -}}
  {{- $prefixFragment := "" }}
  {{- $_prefixRaw := include "base.get" (list $ctx "prefix") }}
  {{- if $_prefixRaw }}
    {{- $prefix := include "base.string.normalize" $_prefixRaw | trim }}
    {{- if $prefix }}
      {{- $prefixFragment = include "base.field" (list "prefix" $prefix "quote") }}
    {{- end }}
  {{- end }}

  {{- /* 按官方字段顺序输出: configMapRef 在 prefix 之前，secretRef 在 prefix 之后。 */ -}}
  {{- if $hasConfigMapRef }}
    {{- $refFragment }}{{ $prefixFragment }}
  {{- else }}
    {{- $prefixFragment }}{{ $refFragment }}
  {{- end }}
{{- end }}
