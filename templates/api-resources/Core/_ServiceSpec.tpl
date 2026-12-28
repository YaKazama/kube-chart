{{- /*
  渲染 Kubernetes ServiceSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - allocateLoadBalancerNodePorts (boolean, 可选): 显式提供时输出，false 同样生效。
    - clusterIP (string, 可选): IPv4/IPv6 地址或 None。
    - clusterIPs (string array, 可选): 元素为 IPv4/IPv6 地址或 None。
    - externalIPs (string array, 可选): 元素为 IPv4/IPv6 地址。
    - externalName (string, 可选): 小写 RFC-1123 主机名。
    - externalTrafficPolicy (string, 可选): 枚举 Cluster、Local。
    - healthCheckNodePort (integer, 可选): 端口范围 1-65535。
    - internalTrafficPolicy (string, 可选): 枚举 Cluster、Local。
    - ipFamilies (string array, 可选): 元素为 IPv4 或 IPv6。
    - ipFamilyPolicy (string, 可选): 枚举 SingleStack、PreferDualStack、RequireDualStack。
    - loadBalancerClass (string, 可选): 标签风格标识符。
    - loadBalancerIP (string, 可选): IPv4/IPv6 地址。
    - loadBalancerSourceRanges (string array, 可选): 元素为 IPv4/IPv6 地址或 CIDR。
    - ports (ServicePort array, 可选): 元素为 map 或 string 简写，逐项委托 definitions.servicePort。
    - publishNotReadyAddresses (boolean, 可选): 显式提供时输出，false 同样生效。
    - selector (object, 可选): string 键值对。
    - sessionAffinity (string, 可选): 枚举 ClientIP、None。
    - sessionAffinityConfig (SessionAffinityConfig, 可选): map 或整数简写，委托 definitions.sessionAffinityConfig。
    - trafficDistribution (string, 可选): 枚举 PreferClose、PreferSameZone、PreferSameNode。
    - type (string, 可选): 枚举 ClusterIP、ExternalName、LoadBalancer、NodePort。

  边界:
    - 只输出当前层字段，不输出 spec 父键、apiVersion、kind 或 status。
    - 所有字段可选；未提供或为空的字段不输出，全部字段不生效时输出空内容。
    - 未列出的入参字段静默忽略。
    - 枚举不区分大小写匹配并归一化为官方拼写，非法枚举中断并给出合法取值列表。
    - 子结构的字段范围、校验与失败由对应 Definitions 模板负责。

  入参: 上下文 map，可包含 ServiceSpec 字段以及 Files、Values、Context。

  返回值: 可嵌入 spec 下的 ServiceSpec YAML 字段片段；无有效内容时为空。

  示例:
    {{- include "core.serviceSpec" (dict "type" "NodePort" "ports" (list "80:30080")) }}
*/ -}}
{{- define "core.serviceSpec" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* allocateLoadBalancerNodePorts（boolean, 可选）: 按 YAML 标量归一化，显式 false 同样输出。 */ -}}
  {{- $_allocateLoadBalancerNodePorts := include "base.scalar.bool" (include "base.get" (list . "allocateLoadBalancerNodePorts") | trim) }}
  {{- if $_allocateLoadBalancerNodePorts }}
    {{- include "base.field" (list "allocateLoadBalancerNodePorts" $_allocateLoadBalancerNodePorts "base.bool") }}
  {{- end }}

  {{- /* clusterIP（string, 可选）: 非空时校验 IPv4/IPv6 地址或 None 后以带引号标量输出。 */ -}}
  {{- $clusterIP := include "base.string.normalize" (include "base.get" (list . "clusterIP")) | trim }}
  {{- if $clusterIP }}
    {{- if ne $clusterIP "None" }}
      {{- if not (or (mustRegexMatch $const.NET.IPV4 $clusterIP) (mustRegexMatch $const.NET.IPV6 $clusterIP)) }}
        {{- fail (printf "[core.serviceSpec] clusterIP: '%s' must be IPv4/IPv6 address or None" $clusterIP) }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "clusterIP" $clusterIP "quote") }}
  {{- end }}

  {{- /* clusterIPs（string array, 可选）: 恢复 array 后逐元素校验 IPv4/IPv6 地址或 None，非空时以列表输出。 */ -}}
  {{- $_clusterIPs := include "base.get" (list . "clusterIPs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_clusterIPs) "true" }}
    {{- fail "[core.serviceSpec] clusterIPs: must be array type" }}
  {{- end }}
  {{- $clusterIPs := list }}
  {{- range $_item := $_clusterIPs }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[core.serviceSpec] clusterIPs: each item must be string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_ip := trim $_item }}
    {{- if ne $_ip "None" }}
      {{- if not (or (mustRegexMatch $const.NET.IPV4 $_ip) (mustRegexMatch $const.NET.IPV6 $_ip)) }}
        {{- fail (printf "[core.serviceSpec] clusterIPs: '%s' must be IPv4/IPv6 address or None" $_ip) }}
      {{- end }}
    {{- end }}
    {{- $clusterIPs = mustAppend $clusterIPs $_ip }}
  {{- end }}
  {{- if $clusterIPs }}
    {{- include "base.field" (list "clusterIPs" $clusterIPs "base.slice") }}
  {{- end }}

  {{- /* externalIPs（string array, 可选）: 恢复 array 后逐元素校验 IPv4/IPv6 地址，非空时以列表输出。 */ -}}
  {{- $_externalIPs := include "base.get" (list . "externalIPs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_externalIPs) "true" }}
    {{- fail "[core.serviceSpec] externalIPs: must be array type" }}
  {{- end }}
  {{- $externalIPs := list }}
  {{- range $_item := $_externalIPs }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[core.serviceSpec] externalIPs: each item must be string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_ip := trim $_item }}
    {{- if not (or (mustRegexMatch $const.NET.IPV4 $_ip) (mustRegexMatch $const.NET.IPV6 $_ip)) }}
      {{- fail (printf "[core.serviceSpec] externalIPs: '%s' must be IPv4/IPv6 address" $_ip) }}
    {{- end }}
    {{- $externalIPs = mustAppend $externalIPs $_ip }}
  {{- end }}
  {{- if $externalIPs }}
    {{- include "base.field" (list "externalIPs" $externalIPs "base.slice") }}
  {{- end }}

  {{- /* externalName（string, 可选）: 非空时按小写 RFC-1123 主机名校验，以带引号标量输出。 */ -}}
  {{- $externalName := include "base.string.normalize" (include "base.get" (list . "externalName")) | trim }}
  {{- if $externalName }}
    {{- $externalName = include "base.rfc" (list $externalName "1123sub") }}
    {{- include "base.field" (list "externalName" $externalName "quote") }}
  {{- end }}

  {{- /* externalTrafficPolicy（string, 可选）: 大小写不敏感归一化为 Cluster、Local 后以带引号标量输出。 */ -}}
  {{- $externalTrafficPolicy := include "base.string.normalize" (include "base.get" (list . "externalTrafficPolicy")) | trim }}
  {{- if $externalTrafficPolicy }}
    {{- $_allows := list "Cluster" "Local" }}
    {{- $externalTrafficPolicy = include "base.string.enum" (list $externalTrafficPolicy $_allows) }}
    {{- include "base.field" (list "externalTrafficPolicy" $externalTrafficPolicy "base.string" $_allows) }}
  {{- end }}

  {{- /* healthCheckNodePort（integer, 可选）: 缺失或 null 时不输出；显式空字符串与仅空白字符串中断；非空时校验 1-65535 后以 integer 输出。 */ -}}
  {{- $healthCheckNodePort := (include "base.scalar" (include "base.get" (list . "healthCheckNodePort" (dict "allowEmpty" false))) | fromYaml).value | trim }}
  {{- if $healthCheckNodePort }}
    {{- include "base.field" (list "healthCheckNodePort" (include "base.port" $healthCheckNodePort) "base.int") }}
  {{- end }}

  {{- /* internalTrafficPolicy（string, 可选）: 大小写不敏感归一化为 Cluster、Local 后以带引号标量输出。 */ -}}
  {{- $internalTrafficPolicy := include "base.string.normalize" (include "base.get" (list . "internalTrafficPolicy")) | trim }}
  {{- if $internalTrafficPolicy }}
    {{- $_allows := list "Cluster" "Local" }}
    {{- $internalTrafficPolicy = include "base.string.enum" (list $internalTrafficPolicy $_allows) }}
    {{- include "base.field" (list "internalTrafficPolicy" $internalTrafficPolicy "base.string" $_allows) }}
  {{- end }}

  {{- /* ipFamilies（string array, 可选）: 恢复 array 后逐元素大小写不敏感归一化为 IPv4、IPv6，非空时以列表输出。 */ -}}
  {{- $_ipFamilies := include "base.get" (list . "ipFamilies") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_ipFamilies) "true" }}
    {{- fail "[core.serviceSpec] ipFamilies: must be array type" }}
  {{- end }}
  {{- $ipFamilies := list }}
  {{- range $_item := $_ipFamilies }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[core.serviceSpec] ipFamilies: each item must be string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $ipFamilies = mustAppend $ipFamilies (include "base.string.enum" (list (trim $_item) (list "IPv4" "IPv6"))) }}
  {{- end }}
  {{- if $ipFamilies }}
    {{- include "base.field" (list "ipFamilies" $ipFamilies "base.slice") }}
  {{- end }}

  {{- /* ipFamilyPolicy（string, 可选）: 大小写不敏感归一化为官方枚举后以带引号标量输出。 */ -}}
  {{- $ipFamilyPolicy := include "base.string.normalize" (include "base.get" (list . "ipFamilyPolicy")) | trim }}
  {{- if $ipFamilyPolicy }}
    {{- $_allows := list "SingleStack" "PreferDualStack" "RequireDualStack" }}
    {{- $ipFamilyPolicy = include "base.string.enum" (list $ipFamilyPolicy $_allows) }}
    {{- include "base.field" (list "ipFamilyPolicy" $ipFamilyPolicy "base.string" $_allows) }}
  {{- end }}

  {{- /* loadBalancerClass（string, 可选）: 非空时按标签风格标识符校验，以带引号标量输出。 */ -}}
  {{- $loadBalancerClass := include "base.string.normalize" (include "base.get" (list . "loadBalancerClass")) | trim }}
  {{- if $loadBalancerClass }}
    {{- if not (mustRegexMatch $const.K8S.APP_PROTOCOL $loadBalancerClass) }}
      {{- fail (printf "[core.serviceSpec] loadBalancerClass: '%s' does not match Kubernetes label syntax" $loadBalancerClass) }}
    {{- end }}
    {{- include "base.field" (list "loadBalancerClass" $loadBalancerClass "quote") }}
  {{- end }}

  {{- /* loadBalancerIP（string, 可选）: 非空时校验 IPv4/IPv6 地址，以带引号标量输出。 */ -}}
  {{- $loadBalancerIP := include "base.string.normalize" (include "base.get" (list . "loadBalancerIP")) | trim }}
  {{- if $loadBalancerIP }}
    {{- if not (or (mustRegexMatch $const.NET.IPV4 $loadBalancerIP) (mustRegexMatch $const.NET.IPV6 $loadBalancerIP)) }}
      {{- fail (printf "[core.serviceSpec] loadBalancerIP: '%s' must be IPv4/IPv6 address" $loadBalancerIP) }}
    {{- end }}
    {{- include "base.field" (list "loadBalancerIP" $loadBalancerIP "quote") }}
  {{- end }}

  {{- /* loadBalancerSourceRanges（string array, 可选）: 恢复 array 后逐元素校验 IPv4/IPv6 地址或 CIDR，非空时以列表输出。 */ -}}
  {{- $_loadBalancerSourceRanges := include "base.get" (list . "loadBalancerSourceRanges") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_loadBalancerSourceRanges) "true" }}
    {{- fail "[core.serviceSpec] loadBalancerSourceRanges: must be array type" }}
  {{- end }}
  {{- $loadBalancerSourceRanges := list }}
  {{- range $_item := $_loadBalancerSourceRanges }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[core.serviceSpec] loadBalancerSourceRanges: each item must be string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_range := trim $_item }}
    {{- if contains "/" $_range }}
      {{- $_range = include "base.net.cidr" $_range }}
    {{- else if not (or (mustRegexMatch $const.NET.IPV4 $_range) (mustRegexMatch $const.NET.IPV6 $_range)) }}
      {{- fail (printf "[core.serviceSpec] loadBalancerSourceRanges: '%s' must be IPv4/IPv6 address or CIDR" $_range) }}
    {{- end }}
    {{- $loadBalancerSourceRanges = mustAppend $loadBalancerSourceRanges $_range }}
  {{- end }}
  {{- if $loadBalancerSourceRanges }}
    {{- include "base.field" (list "loadBalancerSourceRanges" $loadBalancerSourceRanges "base.slice") }}
  {{- end }}

  {{- /* ports（ServicePort array, 可选）: 元素为 map 或 string 简写，逐项委托 definitions.servicePort，空结果丢弃并按输入顺序输出。 */ -}}
  {{- $_portsParsed := include "base.get" (list . "ports") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_portsParsed) "true" }}
    {{- fail "[core.serviceSpec] ports: must be array type" }}
  {{- end }}
  {{- $ports := list }}
  {{- range $_item := $_portsParsed }}
    {{- if and (not (kindIs "map" $_item)) (not (kindIs "string" $_item)) }}
      {{- fail (printf "[core.serviceSpec] ports: each item must be object or string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "definitions.servicePort" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[core.serviceSpec] ports: invalid YAML output from definitions.servicePort" }}
    {{- end }}
    {{- if $_rendered }}
      {{- $ports = mustAppend $ports $_rendered }}
    {{- end }}
  {{- end }}
  {{- if $ports }}
    {{- include "base.field" (list "ports" $ports "base.slice") }}
  {{- end }}

  {{- /* publishNotReadyAddresses（boolean, 可选）: 按 YAML 标量归一化，显式 false 同样输出。 */ -}}
  {{- $_publishNotReadyAddresses := include "base.scalar.bool" (include "base.get" (list . "publishNotReadyAddresses") | trim) }}
  {{- if $_publishNotReadyAddresses }}
    {{- include "base.field" (list "publishNotReadyAddresses" $_publishNotReadyAddresses "base.bool") }}
  {{- end }}

  {{- /* selector（object, 可选）: 恢复 map 后校验值为 string，非空时以 map 输出。 */ -}}
  {{- $_selector := include "base.get" (list . "selector") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_selector) "true" }}
    {{- fail "[core.serviceSpec] selector: must be map type" }}
  {{- end }}
  {{- $selector := dict }}
  {{- range $_key, $_value := $_selector }}
    {{- if not (kindIs "string" $_value) }}
      {{- fail (printf "[core.serviceSpec] selector['%s']: must be string type, got '%s'" $_key (kindOf $_value)) }}
    {{- end }}
    {{- $_ := set $selector $_key $_value }}
  {{- end }}
  {{- if $selector }}
    {{- include "base.field" (list "selector" $selector "base.map") }}
  {{- end }}

  {{- /* sessionAffinity（string, 可选）: 大小写不敏感归一化为 ClientIP、None 后以带引号标量输出。 */ -}}
  {{- $sessionAffinity := include "base.string.normalize" (include "base.get" (list . "sessionAffinity")) | trim }}
  {{- if $sessionAffinity }}
    {{- $_allows := list "ClientIP" "None" }}
    {{- $sessionAffinity = include "base.string.enum" (list $sessionAffinity $_allows) }}
    {{- include "base.field" (list "sessionAffinity" $sessionAffinity "base.string" $_allows) }}
  {{- end }}

  {{- /* sessionAffinityConfig（SessionAffinityConfig, 可选）: map 分支原样委托；其余输入按整数简写归一化后委托 definitions.sessionAffinityConfig。 */ -}}
  {{- $_sessionAffinityConfigRaw := include "base.get" (list . "sessionAffinityConfig") | trim }}
  {{- if $_sessionAffinityConfigRaw }}
    {{- $_sessionAffinityConfigParsed := $_sessionAffinityConfigRaw | fromYaml }}
    {{- $_sessionAffinityConfigIsErr := eq (include "base.isFromYamlError" $_sessionAffinityConfigParsed) "true" }}
    {{- $sessionAffinityConfig := "" }}
    {{- if and (not $_sessionAffinityConfigIsErr) (kindIs "map" $_sessionAffinityConfigParsed) }}
      {{- $sessionAffinityConfig = $_sessionAffinityConfigParsed }}
    {{- else }}
      {{- $_scalar := include "base.scalar" $_sessionAffinityConfigRaw | fromYaml }}
      {{- if not (has $_scalar.kind (list "int" "float64" "string")) }}
        {{- fail (printf "[core.serviceSpec] sessionAffinityConfig: must be map or integer type, got '%s'" $_scalar.kind) }}
      {{- end }}
      {{- $sessionAffinityConfig = trim $_scalar.value }}
    {{- end }}
    {{- $_rendered := include "definitions.sessionAffinityConfig" $sessionAffinityConfig | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[core.serviceSpec] sessionAffinityConfig: invalid YAML output from definitions.sessionAffinityConfig" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "sessionAffinityConfig" $_rendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* trafficDistribution（string, 可选）: 大小写不敏感归一化为官方枚举后以带引号标量输出。 */ -}}
  {{- $trafficDistribution := include "base.string.normalize" (include "base.get" (list . "trafficDistribution")) | trim }}
  {{- if $trafficDistribution }}
    {{- $_allows := list "PreferClose" "PreferSameZone" "PreferSameNode" }}
    {{- $trafficDistribution = include "base.string.enum" (list $trafficDistribution $_allows) }}
    {{- include "base.field" (list "trafficDistribution" $trafficDistribution "base.string" $_allows) }}
  {{- end }}

  {{- /* type（string, 可选）: 大小写不敏感归一化为官方枚举后以带引号标量输出。 */ -}}
  {{- $type := include "base.string.normalize" (include "base.get" (list . "type")) | trim }}
  {{- if $type }}
    {{- $_allows := list "ClusterIP" "ExternalName" "LoadBalancer" "NodePort" }}
    {{- $type = include "base.string.enum" (list $type $_allows) }}
    {{- include "base.field" (list "type" $type "base.string" $_allows) }}
  {{- end }}
{{- end }}
