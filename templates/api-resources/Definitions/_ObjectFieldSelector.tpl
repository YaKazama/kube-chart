{{- /*
  渲染 Kubernetes ObjectFieldSelector 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 可选): 按 YAML 标量语义解码后以带引号标量输出；缺省时不输出该字段，不补官方默认值 v1。
    - fieldPath (string, 必填): 解码后判空，再按官方支持的路径集校验，通过后以带引号标量输出。
    - 输入支持字段 map 或 `<fieldPath> [apiVersion]` 字符串简写；字符串为空时返回空内容。

  边界:
    - 只输出 apiVersion 与 fieldPath，不包含 fieldRef 父键。
    - 字符串简写按空白或逗号切分并去空；超出 apiVersion 的段忽略。
    - 除上述两个字段以外的入参字段静默忽略。
    - fieldPath 的支持路径集由 base.env 的 K8S.FIELD_REF 常量收口，为 EnvVarSource 与 DownwardAPIVolumeFile 两处官方路径集的并集；不在集合内即中断。
    - 不校验 metadata.labels/annotations 括号内的键是否符合 Kubernetes 标签语法。
    - 不按调用方区分路径集：EnvVarSource 专属路径在 DownwardAPIVolumeFile 场景下会被 API Server 拒绝。
    - 不校验 apiVersion 的合法取值。

  入参: 字段 map 或 `<fieldPath> [apiVersion]` 字符串简写:
    - apiVersion (string, 可选) fieldPath 所属的 schema 版本
    - fieldPath  (string, 必填) 所选字段的路径

  返回值: 可嵌入 fieldRef 位置的 YAML 字段片段。

  示例:
    {{- include "definitions.objectFieldSelector" (dict "fieldPath" "metadata.name") }}
    {{- include "definitions.objectFieldSelector" (dict "apiVersion" "v1" "fieldPath" "spec.nodeName") }}
*/ -}}
{{- define "definitions.objectFieldSelector" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $ctx := . }}
  {{- if kindIs "string" . }}
    {{- $_parts := mustWithout (mustRegexSplit $const.SPLIT.SPACE_COMMA (trim .) -1) "" }}
    {{- $ctx = dict }}
    {{- if ge (len $_parts) 1 }}
      {{- $_ := set $ctx "fieldPath" (index $_parts 0) }}
      {{- if ge (len $_parts) 2 }}
        {{- $_ := set $ctx "apiVersion" (index $_parts 1) }}
      {{- end }}
    {{- end }}
  {{- else if not (kindIs "map" .) }}
    {{- fail (printf "[definitions.objectFieldSelector] input: must be object or string, got '%s'" (kindOf .)) }}
  {{- end }}
  {{- if or (not (kindIs "string" .)) $ctx }}

    {{- /* apiVersion（string, 可选）: 非空时以带引号标量输出；缺省时跳过，不补官方默认值 v1。 */ -}}
    {{- $apiVersion := include "base.string.normalize" (include "base.get" (list $ctx "apiVersion")) | trim }}
    {{- if $apiVersion }}
      {{- include "base.field" (list "apiVersion" $apiVersion "quote") }}
    {{- end }}

    {{- /* fieldPath（string, 必填）: 解码后判空，再按 K8S.FIELD_REF 限定为官方支持的路径并集。 */ -}}
    {{- $fieldPath := include "base.string.normalize" (include "base.get" (list $ctx "fieldPath" (dict "required" true))) | trim }}
    {{- if not $fieldPath }}
      {{- fail "[definitions.objectFieldSelector] fieldPath: required field is missing or empty" }}
    {{- end }}
    {{- if not (mustRegexMatch $const.K8S.FIELD_REF $fieldPath) }}
      {{- fail (printf "[definitions.objectFieldSelector] fieldPath: '%s' is not a supported field path" $fieldPath) }}
    {{- end }}
    {{- include "base.field" (list "fieldPath" $fieldPath "quote") }}
  {{- end }}
{{- end }}
