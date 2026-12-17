{{- /*
  渲染 Kubernetes IngressClassParametersReference 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - apiGroup (string, 可选): 按 YAML 标量语义解码并 trim；缺省、null、显式空串或空白时跳过，不补默认值；含 * 时中断，且不校验 API 组格式。
    - kind (string, 必填): 解码并 trim 后为空时中断；非空时以带引号标量输出。
    - name (string, 必填): 解码并 trim 后为空时中断；非空时以带引号标量输出。
    - scope (string, 可选): 大小写不敏感接受 cluster / namespace，归一化为 Cluster / Namespace 后以带引号标量输出；缺失或为 null 时不输出，其他取值中断。
    - namespace (string, 可选): scope 为 Namespace 时必填，scope 为 Cluster 或未设置时必须不设置；非空时以带引号标量输出。

  边界:
    - 只输出 apiGroup、kind、name、namespace、scope，不包含 parameters 父键。
    - 字段值必须为 string 标量；数字、布尔、对象、数组等非字符串取值由 base.string.normalize 中断。
    - apiGroup 的显式空字符串或纯空白按未设置省略输出；仅 kind、name 强制非空，scope 与 namespace 由 allowEmpty=false 拒绝显式空字符串；缺失或 null 视为未设置。
    - apiGroup 含 * 的值（含独立 *）由本模板中断并指出 apiGroup。
    - base.get 默认开启别名识别，因此同级 apiGroupAlias 等隐式生效。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - apiGroup  (string, 可选) 被引用资源所属 API 组，缺省表示 core
    - kind      (string, 必填) 被引用资源的类型
    - name      (string, 必填) 被引用资源的名称
    - namespace (string, 可选) 被引用资源所在命名空间，仅 scope 为 Namespace 时允许
    - scope     (string, 可选) Cluster 或 Namespace，缺省表示 Cluster

  返回值: 可嵌入 parameters 位置的 IngressClassParametersReference YAML 字段片段；成功时至少包含 kind 与 name。

  示例:
    {{- include "definitions.ingressClassParametersReference" (dict "kind" "MyKind" "name" "myparams") }}
    {{- include "definitions.ingressClassParametersReference" (dict "apiGroup" "example.com" "kind" "MyKind" "name" "myparams" "scope" "Namespace" "namespace" "default") }}
*/ -}}
{{- define "definitions.ingressClassParametersReference" -}}
  {{- /* apiGroup（string, 可选）: 解码后为空时跳过，不补默认值；含 * 时中断；非空时原样以带引号标量输出，不校验格式。 */ -}}
  {{- $apiGroup := include "base.string.normalize" (include "base.get" (list . "apiGroup")) | trim }}
  {{- if contains "*" $apiGroup }}
    {{- fail (printf "[definitions.ingressClassParametersReference] apiGroup: '%s' must not contain '*'" $apiGroup) }}
  {{- end }}
  {{- if $apiGroup }}
    {{- include "base.field" (list "apiGroup" $apiGroup "quote") }}
  {{- end }}

  {{- /* kind（string, 必填）: 解码并 trim 后为空时中断，非空时以带引号标量输出。 */ -}}
  {{- $kind := include "base.string.normalize" (include "base.get" (list . "kind" (dict "allowEmpty" false "required" true))) | trim }}
  {{- if not $kind }}
    {{- fail "[definitions.ingressClassParametersReference] kind: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "kind" $kind "quote") }}

  {{- /* name（string, 必填）: 解码并 trim 后为空时中断，非空时以带引号标量输出。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "allowEmpty" false "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[definitions.ingressClassParametersReference] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" $name "quote") }}

  {{- /* scope（string, 可选）: 先取值并归一化为 Cluster 或 Namespace，供 namespace 互斥校验与最终渲染使用。 */ -}}
  {{- $scopeAllows := list "Cluster" "Namespace" }}
  {{- $scope := include "base.string.normalize" (include "base.get" (list . "scope" (dict "allowEmpty" false))) | trim }}
  {{- if $scope }}
    {{- $scope = include "base.string.enum" (list $scope $scopeAllows) }}
  {{- end }}

  {{- /* namespace（string, 可选）: scope 为 Namespace 时必填，scope 为 Cluster 或未设置时必须不设置；非空时以带引号标量输出。 */ -}}
  {{- $namespace := include "base.string.normalize" (include "base.get" (list . "namespace" (dict "allowEmpty" false))) | trim }}
  {{- if eq $scope "Namespace" }}
    {{- if not $namespace }}
      {{- fail "[definitions.ingressClassParametersReference] namespace: required when scope is Namespace" }}
    {{- end }}
  {{- else if $namespace }}
    {{- fail "[definitions.ingressClassParametersReference] namespace: must not be set when scope is Cluster or unset" }}
  {{- end }}
  {{- if $namespace }}
    {{- include "base.field" (list "namespace" $namespace "quote") }}
  {{- end }}

  {{- /* scope（string, 可选）: 归一化后的官方拼写按枚举校验后以带引号标量输出。 */ -}}
  {{- if $scope }}
    {{- include "base.field" (list "scope" $scope "base.string" $scopeAllows) }}
  {{- end }}
{{- end }}
