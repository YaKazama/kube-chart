{{- /*
  渲染 Kubernetes ParentReference 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - group (string, 可选): 非空时按 YAML 标量语义解码并以带引号标量输出。
    - name (string, 必填): 缺失、为空或仅由空白组成时中断；非空时复用 base.rfc 的 RFC1035 校验并以带引号标量输出。
    - namespace (string, 可选): 非空时复用 base.rfc 的 RFC1123 校验并以带引号标量输出。
    - resource (string, 必填): 缺失、为空或仅由空白组成时中断；非空时按 YAML 标量语义解码并以带引号标量输出。

  边界:
    - 只输出上述四个字段，不包含父级键。
    - 字段值必须为 string 标量；数字、布尔、对象、数组等非字符串取值由 base.string.normalize 中断。
    - base.get 默认开启别名识别，因此同级 groupAlias 等隐式生效。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - group     (string, 可选) 被引用对象所属 API 组
    - name      (string, 必填) 被引用对象名称
    - namespace (string, 可选) 被引用对象所在命名空间
    - resource  (string, 必填) 被引用对象的资源名

  返回值: 可嵌入 parentRef 等位置的 ParentReference YAML 字段片段；成功时至少包含 name 与 resource。

  示例:
    {{- include "definitions.parentReference" (dict "group" "apps" "resource" "statefulsets" "namespace" "default" "name" "db") }}
*/ -}}
{{- define "definitions.parentReference" -}}
  {{- /* group（string, 可选）: 非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $group := include "base.string.normalize" (include "base.get" (list . "group")) | trim }}
  {{- if $group }}
    {{- include "base.field" (list "group" $group "quote") }}
  {{- end }}

  {{- /* name（string, 必填）: 缺失或为空时中断；非空时按 RFC1035 校验并以带引号标量输出。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[definitions.parentReference] name: required field is missing or empty" }}
  {{- end }}
  {{- $name = include "base.rfc" (list $name "1035") }}
  {{- include "base.field" (list "name" $name "quote") }}

  {{- /* namespace（string, 可选）: 非空时按 RFC1123 校验并以带引号标量输出。 */ -}}
  {{- $namespace := include "base.string.normalize" (include "base.get" (list . "namespace")) | trim }}
  {{- if $namespace }}
    {{- $namespace = include "base.rfc" (list $namespace "1123") }}
    {{- include "base.field" (list "namespace" $namespace "quote") }}
  {{- end }}

  {{- /* resource（string, 必填）: 缺失或为空时中断；非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $resource := include "base.string.normalize" (include "base.get" (list . "resource" (dict "required" true))) | trim }}
  {{- if not $resource }}
    {{- fail "[definitions.parentReference] resource: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "resource" $resource "quote") }}
{{- end }}
