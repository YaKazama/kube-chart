{{- /*
  渲染 Kubernetes CrossVersionObjectReference 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 可选): 非空时以带引号标量输出。
    - kind (string, 必填): 必填非空 string。
    - name (string, 必填): 必填非空 string。

  边界: 只输出 apiVersion、kind、name；apiVersion 缺失、null 或空白时省略；kind/name 缺失、空白或非 string 时中断；未定义键忽略。

  入参: 上下文 map，包含可选的 apiVersion 与必填的 kind、name。

  返回值: apiVersion、kind、name 的 YAML 字段片段。

  示例:
    {{- include "definitions.crossVersionObjectReference" (dict "apiVersion" "apps/v1" "kind" "Deployment" "name" "web") }}
*/ -}}
{{- define "definitions.crossVersionObjectReference" -}}
  {{- /* apiVersion（string, 可选）: 被引用对象的 API 版本。 */ -}}
  {{- $apiVersion := include "base.string.normalize" (include "base.get" (list . "apiVersion")) | trim }}
  {{- if $apiVersion }}
    {{- include "base.field" (list "apiVersion" $apiVersion "quote") }}
  {{- end }}

  {{- /* kind（string, 必填）: 被引用对象的类型。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind" (dict "required" true))) | trim }}
  {{- if not $kind }}
    {{- fail "[definitions.crossVersionObjectReference] kind: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "kind" $kind "quote") }}

  {{- /* name（string, 必填）: 被引用对象的名称。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[definitions.crossVersionObjectReference] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name "quote") }}
{{- end }}
