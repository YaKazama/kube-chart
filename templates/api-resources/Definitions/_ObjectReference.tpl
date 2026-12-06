{{- /*
  渲染 Kubernetes ObjectReference 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - apiVersion (string, 可选): 非空时按 YAML 标量语义解码并以带引号标量输出。
    - fieldPath (string, 可选): 非空时按 YAML 标量语义解码并以带引号标量输出。
    - kind (string, 可选): 非空时按 YAML 标量语义解码并以带引号标量输出。
    - name (string, 可选): 非空时按 YAML 标量语义解码并以带引号标量输出。
    - namespace (string, 可选): 非空时按 YAML 标量语义解码并以带引号标量输出。
    - resourceVersion (string, 可选): 非空时按 YAML 标量语义解码并以带引号标量输出。
    - uid (string, 可选): 非空时按 YAML 标量语义解码并以带引号标量输出。

  边界:
    - 只输出上述七个字段，不包含父级键。
    - 所有字段可选；缺失、null、空白或空字符串时不输出。
    - base.get 默认开启别名识别，因此同级 apiVersionAlias 等隐式生效。
    - 只做 string 类型归一化，不校验 name、namespace、kind、apiVersion 等格式。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - apiVersion      (string, 可选) 被引用对象的 API 版本
    - fieldPath       (string, 可选) 被引用对象内的字段路径
    - kind            (string, 可选) 被引用对象的类型
    - name            (string, 可选) 被引用对象的名称
    - namespace       (string, 可选) 被引用对象所在的命名空间
    - resourceVersion (string, 可选) 被引用对象的 resourceVersion
    - uid             (string, 可选) 被引用对象的 UID

  返回值: 可嵌入 targetRef 等位置的 ObjectReference YAML 字段片段；全部为空时为空字符串。

  示例:
    {{- include "definitions.objectReference" (dict "name" "web" "namespace" "default" "kind" "Service" "apiVersion" "v1") }}
*/ -}}
{{- define "definitions.objectReference" -}}
  {{- /* apiVersion（string, 可选）: 非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $apiVersion := include "base.string.normalize" (include "base.get" (list . "apiVersion")) | trim }}
  {{- if $apiVersion }}
    {{- include "base.field" (list "apiVersion" $apiVersion "quote") }}
  {{- end }}

  {{- /* fieldPath（string, 可选）: 非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $fieldPath := include "base.string.normalize" (include "base.get" (list . "fieldPath")) | trim }}
  {{- if $fieldPath }}
    {{- include "base.field" (list "fieldPath" $fieldPath "quote") }}
  {{- end }}

  {{- /* kind（string, 可选）: 非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind")) | trim }}
  {{- if $kind }}
    {{- include "base.field" (list "kind" $kind "quote") }}
  {{- end }}

  {{- /* name（string, 可选）: 非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name")) | trim }}
  {{- if $name }}
    {{- include "base.field" (list "name" $name "quote") }}
  {{- end }}

  {{- /* namespace（string, 可选）: 非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $namespace := include "base.string.normalize" (include "base.get" (list . "namespace")) | trim }}
  {{- if $namespace }}
    {{- include "base.field" (list "namespace" $namespace "quote") }}
  {{- end }}

  {{- /* resourceVersion（string, 可选）: 非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $resourceVersion := include "base.string.normalize" (include "base.get" (list . "resourceVersion")) | trim }}
  {{- if $resourceVersion }}
    {{- include "base.field" (list "resourceVersion" $resourceVersion "quote") }}
  {{- end }}

  {{- /* uid（string, 可选）: 非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $uid := include "base.string.normalize" (include "base.get" (list . "uid")) | trim }}
  {{- if $uid }}
    {{- include "base.field" (list "uid" $uid "quote") }}
  {{- end }}
{{- end }}
