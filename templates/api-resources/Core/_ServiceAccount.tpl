{{- /*
  渲染 Kubernetes core/v1 ServiceAccount。

  行为 (按 K8s API 规范字段顺序，apiVersion/kind 置前):
    - apiVersion (string): 固定渲染为 v1。
    - kind (string): 固定渲染为 ServiceAccount。
    - automountServiceAccountToken (boolean, 可选): 按 YAML 标量语义归一化后输出，显式 false 也输出；空值跳过。
    - imagePullSecrets (LocalObjectReference array, 可选): 兼容字符串数组与原生结构数组；字符串项归一化为只含 name 的引用后逐项委托 definitions.localObjectReference，空结果丢弃并去重。
    - metadata (ObjectMeta, 必填): 委托 definitions.objectMeta 渲染；最终结果必须包含 name。

  边界:
    - 只输出当前 ServiceAccount，不输出 status、文档分隔符或其他资源。
    - 固定资源身份并将 _kind、_rkind 设置为 ServiceAccount，移除 _pkind；控制键不进入输出。
    - secrets 已弃用，不读取、不输出、不校验；输入中出现时静默忽略。
    - imagePullSecrets 非 array、元素既非 string 也非 map，或引用名称不符合其自身校验规则时中断渲染。
    - metadata 不含 name 时中断渲染；仅 generateName 不构成有效名称。
    - 本模板自身产生的失败消息使用 [core.serviceAccount] 前缀并带字段名；委托 base.* 与 definitions.* 时保留其自身前缀。

  入参: 可写 map 上下文，包含 name 以及可选 fullname、generateName、labels、annotations、namespace、automountServiceAccountToken、imagePullSecrets。

  返回值: 单个 core/v1 ServiceAccount YAML 字符串。

  示例:
    {{- include "core.serviceAccount" (dict "name" "demo" "imagePullSecrets" (list "regcred")) }}
*/ -}}
{{- define "core.serviceAccount" -}}
  {{- /* _rkind / _kind（string）: 固定资源身份；_pkind 为用户数据中的兼容键，委托 metadata 前移除。 */ -}}
  {{- $_ := set . "_rkind" "ServiceAccount" -}}
  {{- $_ := set . "_kind" "ServiceAccount" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- /* apiVersion（string）：固定使用 core/v1，置于资源最前。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "v1"

  {{- /* kind（string）：固定资源类型为 ServiceAccount，紧随 apiVersion。 */ -}}
  {{- nindent 0 "" -}}kind: "ServiceAccount"

  {{- /* automountServiceAccountToken（boolean, 可选）: 按 YAML 标量语义归一化后交 base.bool 做布尔类型门禁，显式 false 也输出。 */ -}}
  {{- $automountServiceAccountToken := include "base.scalar.bool" (include "base.get" (list . "automountServiceAccountToken") | trim) }}
  {{- if $automountServiceAccountToken }}
    {{- include "base.field" (list "automountServiceAccountToken" $automountServiceAccountToken "base.bool") }}
  {{- end }}

  {{- /* imagePullSecrets（LocalObjectReference array, 可选）: 字符串项补齐 name 后逐项委托，空结果丢弃并去重，非空时按 slice 输出。 */ -}}
  {{- $_imagePullSecretsArr := include "base.get" (list . "imagePullSecrets") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_imagePullSecretsArr) "true" }}
    {{- fail "[core.serviceAccount] imagePullSecrets: must be array type" }}
  {{- end }}
  {{- $imagePullSecrets := list }}
  {{- range $_entry := $_imagePullSecretsArr }}
    {{- $_reference := dict }}
    {{- if kindIs "map" $_entry }}
      {{- $_reference = $_entry }}
    {{- else if kindIs "string" $_entry }}
      {{- $_reference = dict "name" $_entry }}
    {{- else }}
      {{- fail "[core.serviceAccount] imagePullSecrets: each item must be string or object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.localObjectReference" $_reference | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[core.serviceAccount] imagePullSecrets: invalid YAML output from definitions.localObjectReference" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $imagePullSecrets = mustAppend $imagePullSecrets $_rendered }}
    {{- end }}
  {{- end }}
  {{- $imagePullSecrets = mustUniq $imagePullSecrets }}
  {{- if $imagePullSecrets }}
    {{- include "base.field" (list "imagePullSecrets" $imagePullSecrets "base.slice") }}
  {{- end }}

  {{- /* metadata（ObjectMeta, 必填）: 委托 definitions.objectMeta 渲染，结果必须包含 name，非空时按 map 输出。 */ -}}
  {{- $metadata := include "definitions.objectMeta" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail "[core.serviceAccount] metadata: definitions.objectMeta returned invalid YAML" }}
  {{- end }}
  {{- if not (hasKey $metadata "name") }}
    {{- fail "[core.serviceAccount] metadata: required field 'name' is missing" }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}
{{- end }}
