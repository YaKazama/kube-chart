{{- /*
  渲染 MetalLB BGPPeerSpec 字段片段。

  行为 (按 MetalLB API 文档字段顺序):
    - myASN (integer, 必填): 闭区间 0-4294967295，缺失或越界中断。
    - peerASN (integer, 可选): 闭区间 0-4294967295，与 dynamicASN 互斥且恰好指定其一。
    - localASN (integer, 可选): 闭区间 1-4294967295。
    - dynamicASN (DynamicASNMode, 可选): 枚举 internal/external，大小写不敏感归一化。
    - peerAddress (string, 可选): 与 interface 互斥且恰好指定其一。
    - interface (string, 可选): 与 peerAddress 互斥且恰好指定其一。
    - sourceAddress (string, 可选): 非空时输出。
    - peerPort (integer, 可选): 闭区间 1-16384，默认 179 由 API 生效。
    - holdTime / keepaliveTime (Duration, 可选): 经 base.time 归一化后输出。
    - connectTime (Duration, 可选): 经 base.time 归一化并校验为整数秒，总秒数闭区间 1-65535。
    - routerID (string, 可选)、bfdProfile (string, 可选)、vrf (string, 可选): 非空时输出。
    - nodeSelectors (LabelSelector array, 可选): 每项委托 definitions.labelSelector。
    - password (string, 可选): 保留原值输出。
    - passwordSecret (SecretReference, 可选): 委托 definitions.secretReference。
    - enableGracefulRestart / ebgpMultiHop / disableMP / dualStackAddressFamily (boolean, 可选): 显式 false 输出。

  边界:
    - 只输出当前层字段，未声明键静默忽略；不注入默认值。
    - peerASN 与 dynamicASN 同时存在或同时缺失时中断；peerAddress 与 interface 同时存在或同时缺失时中断。
    - 不校验 IP 地址、接口名、Secret 类型与 BFD 配置语义。

  入参: BGPPeerSpec 字段 map，可包含上述字段。

  返回值: 可嵌入 BGPPeer 的 spec 下的 YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "metallb.bgp.bgpPeerSpec" (dict "myASN" 64500 "peerASN" 64501 "peerAddress" "192.168.1.1") }}
*/ -}}
{{- define "metallb.bgp.bgpPeerSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* myASN（integer, 必填）: 闭区间 0-4294967295。 */ -}}
  {{- $_myASNRaw := include "base.get" (list . "myASN" (dict "required" true)) }}
  {{- $_myASNText := include "base.scalar.int" (list $_myASNRaw true) }}
  {{- $myASN := int (include "base.int.range" (list (int (include "base.signedInt" $_myASNText)) 0 4294967295)) }}

  {{- /* peerASN（integer, 可选）: 闭区间 0-4294967295，与 dynamicASN 二选一。 */ -}}
  {{- $_peerASNRaw := include "base.get" (list . "peerASN" (dict "allowEmpty" false)) }}
  {{- $hasPeerASN := ne $_peerASNRaw "" }}
  {{- $peerASN := 0 }}
  {{- if $hasPeerASN }}
    {{- $_peerASNText := include "base.scalar.int" (list $_peerASNRaw true) }}
    {{- $peerASN = int (include "base.int.range" (list (int (include "base.signedInt" $_peerASNText)) 0 4294967295)) }}
  {{- end }}

  {{- /* localASN（integer, 可选）: 闭区间 1-4294967295。 */ -}}
  {{- $_localASNRaw := include "base.get" (list . "localASN" (dict "allowEmpty" false)) }}
  {{- $localASN := 0 }}
  {{- if $_localASNRaw }}
    {{- $_localASNText := include "base.scalar.int" (list $_localASNRaw true) }}
    {{- $localASN = int (include "base.int.range" (list (int (include "base.signedInt" $_localASNText)) 1 4294967295)) }}
  {{- end }}

  {{- /* dynamicASN（DynamicASNMode, 可选）: 枚举 internal/external，大小写不敏感归一化。 */ -}}
  {{- $dynamicASN := include "base.string.normalize" (include "base.get" (list . "dynamicASN")) | trim }}
  {{- if $dynamicASN }}
    {{- $dynamicASN = include "base.string.enum" (list $dynamicASN (list "internal" "external")) }}
  {{- end }}

  {{- if and $hasPeerASN $dynamicASN }}
    {{- fail "[metallb.bgp.bgpPeerSpec] dynamicASN: mutually exclusive with peerASN, exactly one must be specified" }}
  {{- end }}
  {{- if and (not $hasPeerASN) (not $dynamicASN) }}
    {{- fail "[metallb.bgp.bgpPeerSpec] peerASN: peerASN or dynamicASN must be specified" }}
  {{- end }}

  {{- /* peerAddress 与 interface（string, 可选）: 互斥且恰好指定其一。 */ -}}
  {{- $peerAddress := include "base.string.normalize" (include "base.get" (list . "peerAddress")) | trim }}
  {{- $interface := include "base.string.normalize" (include "base.get" (list . "interface")) | trim }}
  {{- if and $peerAddress $interface }}
    {{- fail "[metallb.bgp.bgpPeerSpec] interface: mutually exclusive with peerAddress" }}
  {{- end }}
  {{- if and (not $peerAddress) (not $interface) }}
    {{- fail "[metallb.bgp.bgpPeerSpec] peerAddress: peerAddress or interface must be specified" }}
  {{- end }}

  {{- include "base.field" (list "myASN" $myASN "base.int") }}

  {{- if $hasPeerASN }}
    {{- include "base.field" (list "peerASN" $peerASN "base.int") }}
  {{- end }}

  {{- if $_localASNRaw }}
    {{- include "base.field" (list "localASN" $localASN "base.int") }}
  {{- end }}

  {{- if $dynamicASN }}
    {{- $dynamicASNAllows := list "internal" "external" }}
    {{- include "base.field" (list "dynamicASN" $dynamicASN "quote" $dynamicASNAllows) }}
  {{- end }}

  {{- if $peerAddress }}
    {{- include "base.field" (list "peerAddress" $peerAddress "quote") }}
  {{- end }}

  {{- if $interface }}
    {{- include "base.field" (list "interface" $interface "quote") }}
  {{- end }}

  {{- /* sourceAddress（string, 可选）: 非空时输出。 */ -}}
  {{- $sourceAddress := include "base.string.normalize" (include "base.get" (list . "sourceAddress")) | trim }}
  {{- if $sourceAddress }}
    {{- include "base.field" (list "sourceAddress" $sourceAddress "quote") }}
  {{- end }}

  {{- /* peerPort（integer, 可选）: 闭区间 1-16384，默认 179 由 API 生效。 */ -}}
  {{- $_peerPortRaw := include "base.get" (list . "peerPort" (dict "allowEmpty" false)) }}
  {{- if $_peerPortRaw }}
    {{- $_peerPortText := include "base.scalar.int" (list $_peerPortRaw true) }}
    {{- $peerPort := int (include "base.int.range" (list (int (include "base.signedInt" $_peerPortText)) 1 16384)) }}
    {{- include "base.field" (list "peerPort" $peerPort "base.int") }}
  {{- end }}

  {{- /* holdTime（Duration, 可选）: 经 base.time 归一化，非空时带引号输出。 */ -}}
  {{- $_holdTimeRaw := include "base.get" (list . "holdTime") | trim }}
  {{- if $_holdTimeRaw }}
    {{- $holdTime := (include "base.scalar" $_holdTimeRaw | fromYaml).value | trim }}
    {{- if $holdTime }}
      {{- include "base.field" (list "holdTime" (include "base.time" $holdTime) "quote") }}
    {{- end }}
  {{- end }}

  {{- /* keepaliveTime（Duration, 可选）: 经 base.time 归一化，非空时带引号输出。 */ -}}
  {{- $_keepaliveTimeRaw := include "base.get" (list . "keepaliveTime") | trim }}
  {{- if $_keepaliveTimeRaw }}
    {{- $keepaliveTime := (include "base.scalar" $_keepaliveTimeRaw | fromYaml).value | trim }}
    {{- if $keepaliveTime }}
      {{- include "base.field" (list "keepaliveTime" (include "base.time" $keepaliveTime) "quote") }}
    {{- end }}
  {{- end }}

  {{- /* connectTime（Duration, 可选）: 经 base.time 归一化，必须为整数秒且总秒数位于 1-65535。 */ -}}
  {{- $_connectTimeRaw := include "base.get" (list . "connectTime") | trim }}
  {{- if $_connectTimeRaw }}
    {{- $connectTime := (include "base.scalar" $_connectTimeRaw | fromYaml).value | trim }}
    {{- if $connectTime }}
      {{- $connectTime = include "base.time" $connectTime }}
      {{- if not (mustRegexMatch $_const.METALLB.BGP.CONNECT_TIME $connectTime) }}
        {{- fail (printf "[metallb.bgp.bgpPeerSpec] connectTime: '%s' should contain a whole number of seconds" $connectTime) }}
      {{- end }}
      {{- $_connectTimeHours := mustRegexReplaceAll $_const.METALLB.BGP.CONNECT_TIME $connectTime "$1" }}
      {{- $_connectTimeMinutes := mustRegexReplaceAll $_const.METALLB.BGP.CONNECT_TIME $connectTime "$2" }}
      {{- $_connectTimeSeconds := mustRegexReplaceAll $_const.METALLB.BGP.CONNECT_TIME $connectTime "$3" }}
      {{- $_connectTimeHoursNum := 0 }}
      {{- $_connectTimeMinutesNum := 0 }}
      {{- $_connectTimeSecondsNum := 0 }}
      {{- if $_connectTimeHours }}
        {{- $_connectTimeHoursNum = int (include "base.signedInt" $_connectTimeHours) }}
      {{- end }}
      {{- if $_connectTimeMinutes }}
        {{- $_connectTimeMinutesNum = int (include "base.signedInt" $_connectTimeMinutes) }}
      {{- end }}
      {{- if $_connectTimeSeconds }}
        {{- $_connectTimeSecondsNum = int (include "base.signedInt" $_connectTimeSeconds) }}
      {{- end }}
      {{- if or (gt $_connectTimeHoursNum 18) (gt $_connectTimeMinutesNum 1092) (gt $_connectTimeSecondsNum 65535) }}
        {{- fail (printf "[metallb.bgp.bgpPeerSpec] connectTime: '%s' should be between 1 seconds to 65535" $connectTime) }}
      {{- end }}
      {{- $connectTimeTotal := int (add (mul $_connectTimeHoursNum 3600) (add (mul $_connectTimeMinutesNum 60) $_connectTimeSecondsNum)) }}
      {{- if or (lt $connectTimeTotal 1) (gt $connectTimeTotal 65535) }}
        {{- fail (printf "[metallb.bgp.bgpPeerSpec] connectTime: '%s' should be between 1 seconds to 65535" $connectTime) }}
      {{- end }}
      {{- include "base.field" (list "connectTime" $connectTime "quote") }}
    {{- end }}
  {{- end }}

  {{- /* routerID（string, 可选）: 非空时输出。 */ -}}
  {{- $routerID := include "base.string.normalize" (include "base.get" (list . "routerID")) | trim }}
  {{- if $routerID }}
    {{- include "base.field" (list "routerID" $routerID "quote") }}
  {{- end }}

  {{- /* nodeSelectors（LabelSelector array, 可选）: 逐项委托 definitions.labelSelector，空结果省略。 */ -}}
  {{- $_nodeSelectorsParsed := include "base.get" (list . "nodeSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_nodeSelectorsParsed) "true" }}
    {{- fail "[metallb.bgp.bgpPeerSpec] nodeSelectors: must be array type" }}
  {{- end }}
  {{- $nodeSelectors := list }}
  {{- range $_item := $_nodeSelectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.bgp.bgpPeerSpec] nodeSelectors: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.labelSelector" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.bgp.bgpPeerSpec] nodeSelectors: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail "[metallb.bgp.bgpPeerSpec] nodeSelectors: definitions.labelSelector returned empty output" }}
    {{- end }}
    {{- $nodeSelectors = mustAppend $nodeSelectors $_rendered }}
  {{- end }}
  {{- if $nodeSelectors }}
    {{- include "base.field" (list "nodeSelectors" $nodeSelectors "base.slice") }}
  {{- end }}

  {{- /* password（string, 可选）: 保留原值，非空时带引号输出。 */ -}}
  {{- $password := include "base.string.normalize" (include "base.get" (list . "password")) }}
  {{- if $password }}
    {{- include "base.field" (list "password" $password "quote") }}
  {{- end }}

  {{- /* passwordSecret（SecretReference, 可选）: 缺失、null 或空对象时省略，委托 definitions.secretReference。 */ -}}
  {{- $_passwordSecretRaw := include "base.get" (list . "passwordSecret") }}
  {{- if $_passwordSecretRaw }}
    {{- $_passwordSecretParsed := $_passwordSecretRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_passwordSecretParsed) "true" }}
      {{- fail "[metallb.bgp.bgpPeerSpec] passwordSecret: must be map type" }}
    {{- end }}
    {{- if not (kindIs "map" $_passwordSecretParsed) }}
      {{- fail "[metallb.bgp.bgpPeerSpec] passwordSecret: must be map type" }}
    {{- end }}
    {{- if $_passwordSecretParsed }}
      {{- $_passwordSecret := include "definitions.secretReference" $_passwordSecretParsed | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_passwordSecret) "true" }}
        {{- fail "[metallb.bgp.bgpPeerSpec] passwordSecret: definitions.secretReference returned invalid YAML" }}
      {{- end }}
      {{- if $_passwordSecret }}
        {{- include "base.field" (list "passwordSecret" $_passwordSecret "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* bfdProfile（string, 可选）: 非空时输出。 */ -}}
  {{- $bfdProfile := include "base.string.normalize" (include "base.get" (list . "bfdProfile")) | trim }}
  {{- if $bfdProfile }}
    {{- include "base.field" (list "bfdProfile" $bfdProfile "quote") }}
  {{- end }}

  {{- /* enableGracefulRestart（boolean, 可选）: 缺失、null 或空白时省略，显式 false 输出。 */ -}}
  {{- $enableGracefulRestart := include "base.scalar.bool" (include "base.get" (list . "enableGracefulRestart") | trim) }}
  {{- if $enableGracefulRestart }}
    {{- include "base.field" (list "enableGracefulRestart" $enableGracefulRestart "base.bool") }}
  {{- end }}

  {{- /* ebgpMultiHop（boolean, 可选）: 缺失、null 或空白时省略，显式 false 输出。 */ -}}
  {{- $ebgpMultiHop := include "base.scalar.bool" (include "base.get" (list . "ebgpMultiHop") | trim) }}
  {{- if $ebgpMultiHop }}
    {{- include "base.field" (list "ebgpMultiHop" $ebgpMultiHop "base.bool") }}
  {{- end }}

  {{- /* vrf（string, 可选）: 非空时输出。 */ -}}
  {{- $vrf := include "base.string.normalize" (include "base.get" (list . "vrf")) | trim }}
  {{- if $vrf }}
    {{- include "base.field" (list "vrf" $vrf "quote") }}
  {{- end }}

  {{- /* disableMP（boolean, 可选）: 缺失、null 或空白时省略，显式 false 输出。 */ -}}
  {{- $disableMP := include "base.scalar.bool" (include "base.get" (list . "disableMP") | trim) }}
  {{- if $disableMP }}
    {{- include "base.field" (list "disableMP" $disableMP "base.bool") }}
  {{- end }}

  {{- /* dualStackAddressFamily（boolean, 可选）: 缺失、null 或空白时省略，显式 false 输出。 */ -}}
  {{- $dualStackAddressFamily := include "base.scalar.bool" (include "base.get" (list . "dualStackAddressFamily") | trim) }}
  {{- if $dualStackAddressFamily }}
    {{- include "base.field" (list "dualStackAddressFamily" $dualStackAddressFamily "base.bool") }}
  {{- end }}
{{- end }}
