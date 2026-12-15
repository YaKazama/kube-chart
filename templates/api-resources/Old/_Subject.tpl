{{- /*
  渲染 Kubernetes Subject 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - apiGroup (string, 可选): 解码并 trim，非空时以带引号标量输出；不自动补默认值。
    - kind (string, 必填): 解码并 trim，大小写不敏感归一化为 User、Group 或 ServiceAccount 后以带引号标量输出。
    - name (string, 必填): 解码并 trim，非空时以带引号标量输出。
    - namespace (string, 可选): 解码并 trim；kind 为 ServiceAccount 时必填且以带引号标量输出，kind 为 User 或 Group 时必须为空。

  边界:
    - 只输出 apiGroup、kind、name、namespace，不包含父级键、status 或其他字段。
    - 字段值必须为 string 标量；非 string 由 base.string.normalize 中断。
    - kind、name 缺失、为 null、为空或仅空白时中断；kind 不在枚举内时由 base.string.enum 给出合法范围。
    - kind 为 ServiceAccount 时 namespace 缺失、为 null、为空或仅空白中断，且 apiGroup 非空时中断。
    - kind 为 User 或 Group 时 namespace 非空中断；非空 apiGroup 合法并输出。
    - 不自动补默认 apiGroup，不校验 name、namespace 与 apiGroup 的格式。
    - base.get 默认开启别名识别，因此同级 apiGroupAlias、kindAlias、nameAlias、namespaceAlias 隐式生效；除四个字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - apiGroup  (string, 可选) 被引用主体的 API 组
    - kind      (string, 必填) 被引用主体类型：User、Group 或 ServiceAccount
    - name      (string, 必填) 被引用主体名称
    - namespace (string, 可选) 被引用主体所在命名空间，仅 ServiceAccount 必填

  返回值: 可嵌入 subjects 元素的 Subject YAML 字段片段，恒含 kind 与 name；非法入参中断渲染。

  示例:
    {{- include "old.subject" (dict "kind" "ServiceAccount" "name" "default" "namespace" "kube-system") }}
*/ -}}
{{- define "old.subject" -}}
  {{- $kindAllows := list "User" "Group" "ServiceAccount" }}

  {{- /* apiGroup（string, 可选）: 解码并 trim，非空时以带引号标量输出，不补默认值。 */ -}}
  {{- $apiGroup := include "base.string.normalize" (include "base.get" (list . "apiGroup")) | trim }}
  {{- if $apiGroup }}
    {{- include "base.field" (list "apiGroup" $apiGroup "quote") }}
  {{- end }}

  {{- /* kind（string, 必填）: 解码并 trim 后判空，大小写不敏感归一化为官方枚举，再以带引号标量输出。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind" (dict "required" true))) | trim }}
  {{- if not $kind }}
    {{- fail "[old.subject] kind: required field is missing or empty" }}
  {{- end }}
  {{- $kind = include "base.string.enum" (list $kind $kindAllows) }}
  {{- include "base.field" (list "kind" $kind "quote" $kindAllows) }}

  {{- /* name（string, 必填）: 解码并 trim 后判空，非空时以带引号标量输出。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[old.subject] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name "quote") }}

  {{- /* namespace（string, 可选）: 解码并 trim；ServiceAccount 时校验必填并以带引号标量输出，User 或 Group 时非空中断。 */ -}}
  {{- $namespace := include "base.string.normalize" (include "base.get" (list . "namespace")) | trim }}
  {{- if eq $kind "ServiceAccount" }}
    {{- if not $namespace }}
      {{- fail "[old.subject] namespace: required when kind is ServiceAccount" }}
    {{- end }}
    {{- if $apiGroup }}
      {{- fail "[old.subject] apiGroup: must be empty when kind is ServiceAccount" }}
    {{- end }}
    {{- include "base.field" (list "namespace" $namespace "quote") }}

  {{- else if $namespace }}
    {{- fail "[old.subject] namespace: must be empty when kind is User or Group" }}
  {{- end }}
{{- end }}
