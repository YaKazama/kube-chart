{{- /*
  渲染 Kubernetes ServiceReference 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - name (string, 必填): 按 YAML 标量语义解码并 trim，缺失或为空时中断；非空时按 RFC1035 校验后以带引号标量输出。
    - namespace (string, 可选): 缺失或为空时不输出；非空时以标量委托 base.namespace 归一化并按 RFC1123 校验，以带引号标量输出。
    - port (integer, 可选): 缺失或 null 时不输出，显式空字符串与仅空白字符串中断；非空时经 base.port 校验 1 至 65535，并以 base.int 输出。

  边界:
    - 只输出 ServiceReference 当前层字段，不包含 service 父键。
    - 入参为父级已归一化的 map；本模板不解析字符串简写。
    - name 不符合 RFC1035 时由 base.rfc 中断，失败消息保留其自身前缀。
    - namespace 不符合 RFC1123 时由 base.namespace 中断，失败消息保留其自身前缀；以标量传入且缺失或为空时不输出，不触发 map 分支的 default 回退。
    - 除 name、namespace、port 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - name      (string, 必填)  被引用 Service 的名称
    - namespace (string, 可选)  被引用 Service 的命名空间
    - port      (integer, 可选) 被引用 Service 的端口

  返回值: 可嵌入 spec.service 下的 ServiceReference YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "old.serviceReference" (dict "name" "metrics-server" "namespace" "kube-system" "port" 443) }}
*/ -}}
{{- define "old.serviceReference" -}}
  {{- /* name（string, 必填）: 按 YAML 标量语义解码并 trim，缺失或为空时中断；非空时按 RFC1035 校验后以带引号标量输出。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[old.serviceReference] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" (include "base.rfc" (list $name "1035")) "quote") }}

  {{- /* namespace（string, 可选）: 缺失或为空时不输出；非空时以标量委托 base.namespace 归一化并按 RFC1123 校验。 */ -}}
  {{- $namespace := include "base.string.normalize" (include "base.get" (list . "namespace")) | trim }}
  {{- if $namespace }}
    {{- include "base.field" (list "namespace" (include "base.namespace" $namespace) "quote") }}
  {{- end }}

  {{- /* port（integer, 可选）: 缺失或 null 时不输出，显式空字符串与仅空白字符串中断；非空时按 YAML 标量语义归一化后经 base.port 校验并渲染。 */ -}}
  {{- $_portRaw := include "base.get" (list . "port" (dict "allowEmpty" false)) | trim }}
  {{- if $_portRaw }}
    {{- $port := include "base.port" ((include "base.scalar" $_portRaw | fromYaml).value | trim) }}
    {{- include "base.field" (list "port" $port "base.int") }}
  {{- end }}
{{- end }}
