{{- /*
  渲染 Kubernetes NetworkPolicySpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - egress  (NetworkPolicyEgressRule array, 可选): 逐元素归一化后委托 definitions.networkPolicyEgressRule，规则级去重后以列表输出。
    - ingress (NetworkPolicyIngressRule array, 可选): 逐元素归一化后委托 definitions.networkPolicyIngressRule，规则级去重后以列表输出。
    - podSelector (LabelSelector, 可选): 缺失、null 或空 map 时不输出，由 API 默认为空选择器；非空 map 委托 definitions.labelSelector。
    - policyTypes (string array, 可选): 拆分、去重、大小写不敏感归一化后按 Ingress、Egress 固定顺序输出；含非法值时中断。

  边界:
    - 只输出 egress、ingress、podSelector、policyTypes，不包含 spec 父键与 status。
    - 四字段全部缺失或为空时返回空内容。
    - egress 与 ingress 的数组元素可为抽象行字符串或原生对象；其他类型中断。
    - 抽象行必须含恰好一个 ->，两侧皆空的元素被丢弃；抽象行只表达 ipBlock，不表达 selector。
    - 除四个字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - egress      (NetworkPolicyEgressRule array|string array, 可选)  出向规则
    - ingress     (NetworkPolicyIngressRule array|string array, 可选) 入向规则
    - podSelector (LabelSelector, 可选)                              选中的 Pod；缺失或空 map 默认为全选
    - policyTypes (string array, 可选)                               Ingress、Egress

  返回值: 可嵌入 NetworkPolicy 的 spec 下的 NetworkPolicySpec YAML 字段片段。

  示例:
    {{- include "networking.networkPolicySpec" (dict "podSelector" (dict) "egress" (list "10.0.0.0/8 -> 80/TCP"))) }}
    {{- include "networking.networkPolicySpec" (dict) }}   // 空内容
*/ -}}
{{- define "networking.networkPolicySpec" -}}
  {{- /* egress（NetworkPolicyEgressRule array, 可选）: 归一化并委托 definitions.networkPolicyEgressRule，空列表时不输出。 */ -}}
  {{- $egress := include "networking.networkPolicySpec.rules" (dict "_context" . "field" "egress" "peer" "to" "define" "definitions.networkPolicyEgressRule") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $egress) "true" }}
    {{- fail "[networking.networkPolicySpec] egress: networking.networkPolicySpec.rules returned invalid YAML" }}
  {{- end }}
  {{- if $egress }}
    {{- include "base.field" (list "egress" $egress "base.slice") }}
  {{- end }}

  {{- /* ingress（NetworkPolicyIngressRule array, 可选）: 归一化并委托 definitions.networkPolicyIngressRule，空列表时不输出。 */ -}}
  {{- $ingress := include "networking.networkPolicySpec.rules" (dict "_context" . "field" "ingress" "peer" "from" "define" "definitions.networkPolicyIngressRule") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $ingress) "true" }}
    {{- fail "[networking.networkPolicySpec] ingress: networking.networkPolicySpec.rules returned invalid YAML" }}
  {{- end }}
  {{- if $ingress }}
    {{- include "base.field" (list "ingress" $ingress "base.slice") }}
  {{- end }}

  {{- /* podSelector（LabelSelector, 可选）: 缺失、null 或空 map 时不输出，由 API 默认为空选择器；非空 map 委托 definitions.labelSelector，其输出再检查解析错误与空内容；非 map 时中断。 */ -}}
  {{- $podSelector := include "base.get" (list . "podSelector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $podSelector) "true" }}
    {{- fail "[networking.networkPolicySpec] podSelector: must be map type" }}
  {{- end }}
  {{- if $podSelector }}
    {{- $podSelector = include "definitions.labelSelector" $podSelector | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $podSelector) "true" }}
      {{- fail "[networking.networkPolicySpec] podSelector: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if not $podSelector }}
      {{- fail "[networking.networkPolicySpec] podSelector: definitions.labelSelector returned empty output" }}
    {{- end }}
    {{- include "base.field" (list "podSelector" $podSelector "base.map") }}
  {{- end }}

  {{- /* policyTypes（string array, 可选）: 拆分去空后逐项大小写不敏感归一化为 Ingress / Egress，去重后按 Ingress、Egress 固定顺序输出；含非法值时中断。 */ -}}
  {{- $_policyTypesParsed := include "base.get" (list . "policyTypes") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_policyTypesParsed) "true" }}
    {{- fail "[networking.networkPolicySpec] policyTypes: must be array type" }}
  {{- end }}
  {{- $policyTypes := list }}
  {{- range $_item := include "base.slice.cleanup" (list $_policyTypesParsed (include "base.env" "" | fromYaml).SPLIT.SPACE_COMMA) | fromYamlArray }}
    {{- $_token := lower (toString $_item) }}
    {{- if eq $_token "ingress" }}
      {{- $policyTypes = mustAppend $policyTypes "Ingress" }}
    {{- else if eq $_token "egress" }}
      {{- $policyTypes = mustAppend $policyTypes "Egress" }}
    {{- else }}
      {{- fail (printf "[networking.networkPolicySpec] policyTypes: value '%v' not in allowed list '[Ingress Egress]'" $_item) }}
    {{- end }}
  {{- end }}
  {{- $policyTypes = mustUniq $policyTypes }}
  {{- if $policyTypes }}
    {{- $ordered := list }}
    {{- range $_allow := list "Ingress" "Egress" }}
      {{- if has $_allow $policyTypes }}
        {{- $ordered = mustAppend $ordered $_allow }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "policyTypes" $ordered "base.slice") }}
  {{- end }}
{{- end }}


{{- /*
  归一化并渲染单个 NetworkPolicy 规则数组字段。

  行为:
    - 按 _context 读取 field 指定的数组；元素为字符串时按抽象行解析，为 map 时直接作为原生规则。
    - 抽象行以 -> 拆分并要求恰好 2 段；左侧按逗号或空白拆分，首项为 cidr、其余为 except；右侧同样拆分后逐项按 K8S.NETWORK_POLICY.PORT 解析为端口对象。
    - 两侧解析结果皆空的抽象行被丢弃；归一化结果与原生规则同形后逐条委托 define 指定的规则模板。
    - 规则按归一化结果去重，空结果不输出。

  边界:
    - 只处理单字段数组，不做跨字段批量处理。
    - 元素既不是字符串也不是 map、抽象行缺 ->、端口字面量不匹配、子模板返回非法 YAML 时中断。
    - 不校验端口范围、协议枚举与 CIDR 形态；这些由被委托的规则模板收口。

  入参: dict，键为 _context（父上下文）、field（egress 或 ingress）、peer（to 或 from）、define（规则模板名）。

  返回值: 归一化后的规则 YAML 列表；无规则时为空字符串。

  示例:
    {{- include "networking.networkPolicySpec.rules" (dict "_context" . "field" "egress" "peer" "to" "define" "definitions.networkPolicyEgressRule") }}
*/ -}}
{{- define "networking.networkPolicySpec.rules" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $field := .field }}
  {{- $peer := .peer }}
  {{- $define := .define }}

  {{- $_parsed := include "base.get" (list ._context $field) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_parsed) "true" }}
    {{- fail (printf "[networking.networkPolicySpec] %s: must be array type" $field) }}
  {{- end }}

  {{- $rules := list }}
  {{- range $_item := $_parsed }}
    {{- $rule := dict }}

    {{- if kindIs "string" $_item }}
      {{- $_segments := splitList "->" $_item }}
      {{- if ne (len $_segments) 2 }}
        {{- fail (printf "[networking.networkPolicySpec] %s: abstract rule must contain exactly one '->', got '%s'" $field $_item) }}
      {{- end }}
      {{- $peerTokens := include "base.slice.cleanup" (list (index $_segments 0) $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
      {{- $portTokens := include "base.slice.cleanup" (list (index $_segments 1) $const.SPLIT.SPACE_COMMA) | fromYamlArray }}

      {{- /* 两侧皆空: 抽象简写视为无约束，整条丢弃。 */ -}}
      {{- if and (not $peerTokens) (not $portTokens) }}
        {{- continue }}
      {{- end }}

      {{- /* 左侧: 首项为 cidr，其余项为 except，整体构成单个 ipBlock peer。 */ -}}
      {{- if $peerTokens }}
        {{- $ipBlock := dict "cidr" (index $peerTokens 0) }}
        {{- $_except := mustRest $peerTokens }}
        {{- if $_except }}
          {{- $_ := set $ipBlock "except" $_except }}
        {{- end }}
        {{- $_ := set $rule $peer (list (dict "ipBlock" $ipBlock)) }}
      {{- end }}

      {{- /* 右侧: 逐项按端口字面量捕获 port、endPort 与 protocol。 */ -}}
      {{- $ports := list }}
      {{- range $_token := $portTokens }}
        {{- if not (mustRegexMatch $const.K8S.NETWORK_POLICY.PORT $_token) }}
          {{- fail (printf "[networking.networkPolicySpec] %s: port '%s' must match '[port-endPort][/protocol]'" $field $_token) }}
        {{- end }}
        {{- $entry := dict "port" (int (mustRegexReplaceAll $const.K8S.NETWORK_POLICY.PORT $_token "$1")) }}
        {{- $_endPort := mustRegexReplaceAll $const.K8S.NETWORK_POLICY.PORT $_token "$2" }}
        {{- $_protocol := mustRegexReplaceAll $const.K8S.NETWORK_POLICY.PORT $_token "$3" }}
        {{- if $_endPort }}
          {{- $_ := set $entry "endPort" (int $_endPort) }}
        {{- end }}
        {{- if $_protocol }}
          {{- $_ := set $entry "protocol" $_protocol }}
        {{- end }}
        {{- $ports = mustAppend $ports $entry }}
      {{- end }}
      {{- if $ports }}
        {{- $_ := set $rule "ports" $ports }}
      {{- end }}

    {{- else if kindIs "map" $_item }}
      {{- $rule = $_item }}

    {{- else }}
      {{- fail (printf "[networking.networkPolicySpec] %s: each item must be string or object type, got '%s'" $field (kindOf $_item)) }}
    {{- end }}

    {{- $_rendered := include $define $rule | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[networking.networkPolicySpec] %s: %s returned invalid YAML" $field $define) }}
    {{- end }}
    {{- if $_rendered }}
      {{- $rules = mustAppend $rules $_rendered }}
    {{- end }}
  {{- end }}

  {{- $rules = mustUniq $rules }}
  {{- if $rules }}
    {{- toYamlPretty $rules }}
  {{- end }}
{{- end }}
