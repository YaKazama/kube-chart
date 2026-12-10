{{- /*
  渲染 Kubernetes IPAddressSpec 字段片段。

  行为:
    - parentRef (ParentReference, 必填): 经 base.get 读取顶层 parentRef；对象形态直接委托 definitions.parentReference，字符串形态按 K8S.PARENT_REFERENCE 归一化为对象后委托；缺失、仅空白、非对象非字符串或归一化失败时中断。

  边界:
    - 只输出 parentRef 字段，不包含 spec 父键与 status。
    - 字符串简写固定四段 group/resource/namespace/name；group 与 namespace 的空段不写入归一化对象。
    - parentRef 的结构校验与字段渲染由 definitions.parentReference 收口。
    - 除 parentRef 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，parentRef 可原生 ParentReference map 或 `[group]/resource/[namespace]/name` 字符串简写。

  返回值: 可嵌入 IPAddress 的 spec 下的 IPAddressSpec YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "networking.ipAddressSpec" (dict "parentRef" "apps/statefulsets/default/db") }}
*/ -}}
{{- define "networking.ipAddressSpec" -}}
  {{- /* parentRef（ParentReference, 必填）: 对象形态直接委托；字符串简写经正则归一化后委托；其他形态中断。 */ -}}
  {{- $_parentRefRaw := include "base.get" (list . "parentRef" (dict "required" true)) }}
  {{- $parentRef := dict }}
  {{- $_parentRefParsed := $_parentRefRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_parentRefParsed) "true" }}
    {{- $_const := include "base.env" "" | fromYaml }}
    {{- $value := include "base.string.normalize" ($_parentRefRaw | trim) | trim }}
    {{- if not $value }}
      {{- fail "[networking.ipAddressSpec] parentRef: required field is missing or empty" }}
    {{- end }}
    {{- $pattern := $_const.K8S.PARENT_REFERENCE }}
    {{- if not (mustRegexMatch $pattern $value) }}
      {{- fail (printf "[networking.ipAddressSpec] parentRef: does not match %s, got '%s'" $pattern $value) }}
    {{- end }}
    {{- $_group := trim (mustRegexReplaceAll $pattern $value "$1") }}
    {{- $_resource := trim (mustRegexReplaceAll $pattern $value "$2") }}
    {{- $_namespace := trim (mustRegexReplaceAll $pattern $value "$3") }}
    {{- $_name := trim (mustRegexReplaceAll $pattern $value "$4") }}
    {{- $_ := set $parentRef "resource" $_resource }}
    {{- $_ := set $parentRef "name" $_name }}
    {{- if $_group }}
      {{- $_ := set $parentRef "group" $_group }}
    {{- end }}
    {{- if $_namespace }}
      {{- $_ := set $parentRef "namespace" $_namespace }}
    {{- end }}

  {{- else }}
    {{- $parentRef = $_parentRefParsed }}
  {{- end }}

  {{- $parentRefRendered := include "definitions.parentReference" $parentRef | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $parentRefRendered) "true" }}
    {{- fail "[networking.ipAddressSpec] parentRef: invalid YAML output from definitions.parentReference" }}
  {{- end }}
  {{- if empty $parentRefRendered }}
    {{- fail "[networking.ipAddressSpec] parentRef: definitions.parentReference returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "parentRef" $parentRefRendered "base.map") }}
{{- end }}
