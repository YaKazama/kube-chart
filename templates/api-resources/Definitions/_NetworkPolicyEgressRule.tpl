{{- /*
  渲染 Kubernetes NetworkPolicyEgressRule 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - ports (NetworkPolicyPort array, 可选): 逐元素委托 definitions.networkPolicyPort，经解析错误保护、去空与去重后以列表输出。
    - to (NetworkPolicyPeer array, 可选): 逐元素委托 definitions.networkPolicyPeer，经解析错误保护、去空与去重后以列表输出。

  边界:
    - 只输出 ports 与 to，不包含 egress 规则父键。
    - ports 与 to 同时缺失时中断，避免把「允许全部出向」静默变为「拒绝全部出向」。
    - ports 或 to 非 array、元素非 map、子模板返回非法 YAML 或空输出时中断。
    - 除 ports、to 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - ports (NetworkPolicyPort array, 可选) 目的端口
    - to    (NetworkPolicyPeer array, 可选) 目的对端

  返回值: 可嵌入 egress 元素的 NetworkPolicyEgressRule YAML 字段片段。

  示例:
    {{- include "definitions.networkPolicyEgressRule" (dict "to" (list (dict "ipBlock" (dict "cidr" "10.0.0.0/8")))) }}
*/ -}}
{{- define "definitions.networkPolicyEgressRule" -}}
  {{- $_portsParsed := include "base.get" (list . "ports") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_portsParsed) "true" }}
    {{- fail "[definitions.networkPolicyEgressRule] ports: must be array type" }}
  {{- end }}
  {{- $_toParsed := include "base.get" (list . "to") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_toParsed) "true" }}
    {{- fail "[definitions.networkPolicyEgressRule] to: must be array type" }}
  {{- end }}

  {{- if and (not $_portsParsed) (not $_toParsed) }}
    {{- fail "[definitions.networkPolicyEgressRule] ports: at least one of ports or to is required" }}
  {{- end }}

  {{- /* ports（NetworkPolicyPort array, 可选）: 逐元素委托 definitions.networkPolicyPort，空输出跳过，最后去重并按列表输出。 */ -}}
  {{- $ports := list }}
  {{- range $_item := $_portsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[definitions.networkPolicyEgressRule] ports: each item must be object type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "definitions.networkPolicyPort" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.networkPolicyEgressRule] ports: definitions.networkPolicyPort returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $ports = mustAppend $ports $_rendered }}
    {{- end }}
  {{- end }}
  {{- $ports = mustUniq $ports }}
  {{- if $ports }}
    {{- include "base.field" (list "ports" $ports "base.slice") }}
  {{- end }}

  {{- /* to（NetworkPolicyPeer array, 可选）: 逐元素委托 definitions.networkPolicyPeer，空输出跳过，最后去重并按列表输出。 */ -}}
  {{- $to := list }}
  {{- range $_item := $_toParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[definitions.networkPolicyEgressRule] to: each item must be object type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "definitions.networkPolicyPeer" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.networkPolicyEgressRule] to: definitions.networkPolicyPeer returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $to = mustAppend $to $_rendered }}
    {{- end }}
  {{- end }}
  {{- $to = mustUniq $to }}
  {{- if $to }}
    {{- include "base.field" (list "to" $to "base.slice") }}
  {{- end }}
{{- end }}
