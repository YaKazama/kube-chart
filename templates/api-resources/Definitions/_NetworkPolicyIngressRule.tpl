{{- /*
  渲染 Kubernetes NetworkPolicyIngressRule 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - from  (NetworkPolicyPeer array, 可选): 逐元素委托 definitions.networkPolicyPeer，经解析错误保护、去空与去重后以列表输出。
    - ports (NetworkPolicyPort array, 可选): 逐元素委托 definitions.networkPolicyPort，经解析错误保护、去空与去重后以列表输出。

  边界:
    - 只输出 from 与 ports，不包含 ingress 规则父键。
    - from 与 ports 同时缺失时中断，避免把「允许全部入向」静默变为「拒绝全部入向」。
    - from 或 ports 非 array、元素非 map、子模板返回非法 YAML 或空输出时中断。
    - 除 from、ports 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - from  (NetworkPolicyPeer array, 可选) 来源对端
    - ports (NetworkPolicyPort array, 可选) 目的端口

  返回值: 可嵌入 ingress 元素的 NetworkPolicyIngressRule YAML 字段片段。

  示例:
    {{- include "definitions.networkPolicyIngressRule" (dict "from" (list (dict "podSelector" (dict))) "ports" (list (dict "port" 80))) }}
*/ -}}
{{- define "definitions.networkPolicyIngressRule" -}}
  {{- $_fromParsed := include "base.get" (list . "from") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_fromParsed) "true" }}
    {{- fail "[definitions.networkPolicyIngressRule] from: must be array type" }}
  {{- end }}
  {{- $_portsParsed := include "base.get" (list . "ports") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_portsParsed) "true" }}
    {{- fail "[definitions.networkPolicyIngressRule] ports: must be array type" }}
  {{- end }}

  {{- if and (not $_fromParsed) (not $_portsParsed) }}
    {{- fail "[definitions.networkPolicyIngressRule] from: at least one of from or ports is required" }}
  {{- end }}

  {{- /* from（NetworkPolicyPeer array, 可选）: 逐元素委托 definitions.networkPolicyPeer，空输出跳过，最后去重并按列表输出。 */ -}}
  {{- $from := list }}
  {{- range $_item := $_fromParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[definitions.networkPolicyIngressRule] from: each item must be object type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "definitions.networkPolicyPeer" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.networkPolicyIngressRule] from: definitions.networkPolicyPeer returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $from = mustAppend $from $_rendered }}
    {{- end }}
  {{- end }}
  {{- $from = mustUniq $from }}
  {{- if $from }}
    {{- include "base.field" (list "from" $from "base.slice") }}
  {{- end }}

  {{- /* ports（NetworkPolicyPort array, 可选）: 逐元素委托 definitions.networkPolicyPort，空输出跳过，最后去重并按列表输出。 */ -}}
  {{- $ports := list }}
  {{- range $_item := $_portsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail (printf "[definitions.networkPolicyIngressRule] ports: each item must be object type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "definitions.networkPolicyPort" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.networkPolicyIngressRule] ports: definitions.networkPolicyPort returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $ports = mustAppend $ports $_rendered }}
    {{- end }}
  {{- end }}
  {{- $ports = mustUniq $ports }}
  {{- if $ports }}
    {{- include "base.field" (list "ports" $ports "base.slice") }}
  {{- end }}
{{- end }}
