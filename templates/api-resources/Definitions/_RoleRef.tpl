{{- /*
  渲染 Kubernetes RoleRef 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - apiGroup (string, 可选): 解码并 trim，非空时以带引号标量输出；空时跳过，不补默认值，不校验格式。
    - kind (string, 必填): 解码并 trim，空时中断；非空时以带引号标量输出。
    - name (string, 必填): 解码并 trim，空时中断；非空时以带引号标量输出。

  边界:
    - 只输出 apiGroup、kind、name，不包含 roleRef 父键、status 或其他字段。
    - 字段值必须为 string 标量；非 string 由 base.string.normalize 中断。
    - kind、name 缺失、为 null、为空或仅空白时中断；base.get 必填模式先拒绝缺失、null 与空字符串。
    - 不校验 apiGroup 格式、kind 枚举或 name 格式。
    - base.get 默认开启别名识别，因此同级 apiGroupAlias、kindAlias、nameAlias 隐式生效；除三个字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - apiGroup (string, 可选) 被引用资源所属 API 组
    - kind     (string, 必填) 被引用资源类型
    - name     (string, 必填) 被引用资源名称

  返回值: 可嵌入 roleRef 下的 RoleRef YAML 字段片段，恒含 kind 与 name；非法入参中断渲染。

  示例:
    {{- include "definitions.roleRef" (dict "apiGroup" "rbac.authorization.k8s.io" "kind" "ClusterRole" "name" "admin") }}
*/ -}}
{{- define "definitions.roleRef" -}}
  {{- /* apiGroup（string, 可选）: 解码并 trim，空时跳过；非空时原样以带引号标量输出，不补默认值也不校验格式。 */ -}}
  {{- $apiGroup := include "base.string.normalize" (include "base.get" (list . "apiGroup")) | trim }}
  {{- if $apiGroup }}
    {{- include "base.field" (list "apiGroup" $apiGroup "quote") }}
  {{- end }}

  {{- /* kind（string, 必填）: 解码并 trim 后判空，非空时以带引号标量输出。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind" (dict "required" true))) | trim }}
  {{- if not $kind }}
    {{- fail "[definitions.roleRef] kind: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "kind" $kind "quote") }}

  {{- /* name（string, 必填）: 解码并 trim 后判空，非空时以带引号标量输出。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[definitions.roleRef] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name "quote") }}
{{- end }}
