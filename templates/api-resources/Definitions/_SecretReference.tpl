{{- /*
  渲染 Kubernetes SecretReference 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - name      (string, 必填): 解码后 trim 判空，按 base.name 的默认 name 模式校验并以带引号标量输出。
    - namespace (string, 可选): 解码后 trim，空值跳过，非空时按 base.namespace 校验并以带引号标量输出。

  边界:
    - 只输出当前层字段，不输出父级键。
    - 入参是字段 map；map 只读取 name 与 namespace，未声明的键静默忽略。
    - name、namespace 只接受 string；非 string 标量由 base.string.normalize 中断。
    - name 必须符合 RFC1035 Label（最多 63 字符）；namespace 必须符合 RFC1123 DNS Label（最多 63 字符）。
    - base.get 默认开启别名识别，因此 nameAlias、namespaceAlias 隐式生效。
    - 本模板自身产生的失败消息使用 [definitions.secretReference] 前缀并带字段名；委托 base.name、base.namespace、base.* 时保留其自身前缀。

  入参: SecretReference 字段 map，可包含以下字段:
    - name      (string, 必填) Secret 名称
    - namespace (string, 可选) Secret 所在命名空间

  返回值: 可嵌入 SecretReference 位置的 YAML 字段片段。

  示例:
    {{- include "definitions.secretReference" (dict "name" "csi-secret" "namespace" "default") }}
      // name: "csi-secret"
      // namespace: "default"
*/ -}}
{{- define "definitions.secretReference" -}}
  {{- /* name（string, 必填）: 解码后 trim 判空，按 base.name 默认 name 模式校验，以带引号标量输出。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[definitions.secretReference] name: required field is missing or empty" }}
  {{- end }}
  {{- $name = include "base.name" $name }}
  {{- include "base.field" (list "name" (quote $name) "base.rawString") }}

  {{- /* namespace（string, 可选）: 解码后 trim，空值跳过，非空时按 base.namespace 校验并以带引号标量输出。 */ -}}
  {{- $namespace := include "base.string.normalize" (include "base.get" (list . "namespace")) | trim }}
  {{- if $namespace }}
    {{- $namespace = include "base.namespace" $namespace }}
    {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
  {{- end }}
{{- end }}
