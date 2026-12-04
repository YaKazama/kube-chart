{{- /*
  渲染 Kubernetes PodSpec 字段片段。

  行为:
    - 按 Kubernetes API 字段顺序输出本模板列出的字段。
    - 统一通过 base.get 取值，兼容同级 <字段名>Alias；多类型输入先归一化后委托 definitions.*。
    - containers 为必填字段；containers 与 initContainers 的数组委托结果为空、无效 YAML 或非对象时剔除，最终为空则失败。
    - 其余字段的子模板返回非法 YAML 时立即中断；空输出按字段未设置处理，不输出该字段。
    - 未列出的 PodSpec 字段忽略；本模板只输出当前层字段，不输出 spec 父键。

  入参: 父级 include 透传的上下文 map，可包含 PodSpec 字段以及 Files、Values、Context。

  返回值: 可嵌入 spec 下的 PodSpec YAML 字段片段。

  示例:
    {{- include "core.podSpec" . }}
*/ -}}
{{- define "core.podSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* os（PodOS, 可选）: 字符串补齐 name，原生对象原样复制，供 PodOS、容器和 PodSecurityContext 复用。 */ -}}
  {{- $os := dict }}
  {{- $_osRaw := include "base.get" (list . "os") }}
  {{- if $_osRaw }}
    {{- $_osParsed := $_osRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_osParsed) "true" }}
      {{- $_osName := include "base.string.normalize" $_osRaw | trim }}
      {{- if not $_osName }}
        {{- fail "[core.podSpec] os: must be string or map type" }}
      {{- end }}
      {{- $os = dict "name" $_osName }}
    {{- else }}
      {{- $os = mustDeepCopy $_osParsed }}
    {{- end }}
  {{- end }}

  {{- /* 布尔字段: 只接受布尔值或 true/false 字面量，归一化结果用于字段生效和互斥判断。 */ -}}
  {{- $bools := dict }}
  {{- range $_name := list "automountServiceAccountToken" "hostIPC" "hostNetwork" "hostPID" "hostUsers" "setHostnameAsFQDN" "shareProcessNamespace" }}
    {{- $_raw := include "base.get" (list $ $_name) | trim }}
    {{- if $_raw }}
      {{- $_value := include "base.scalar.bool" $_raw }}
      {{- $_ := set $bools $_name (eq $_value "true") }}
    {{- end }}
  {{- end }}

  {{- /* hostnameOverride（string, 可选）: 先取值，供互斥约束和字段渲染共同使用。 */ -}}
  {{- $hostnameOverride := include "base.string.normalize" (include "base.get" (list . "hostnameOverride")) | trim }}

  {{- /* 跨字段互斥约束在任何字段输出前完成。 */ -}}
  {{- if and (get $bools "hostPID") (get $bools "shareProcessNamespace") }}
    {{- fail "[core.podSpec] hostPID: must not be true together with shareProcessNamespace" }}
  {{- end }}
  {{- if and $hostnameOverride (get $bools "hostNetwork") }}
    {{- fail "[core.podSpec] hostnameOverride: conflicting with hostNetwork" }}
  {{- end }}
  {{- if and $hostnameOverride (get $bools "setHostnameAsFQDN") }}
    {{- fail "[core.podSpec] hostnameOverride: conflicting with setHostnameAsFQDN" }}
  {{- end }}

  {{- /* activeDeadlineSeconds（integer, 可选）: 接受整数、整数值浮点或无符号十进制整数字符串；缺失或 null 不输出，显式空字符串与仅空白字符串中断；仅正整数生效，0 不输出。 */ -}}
  {{- $_activeDeadlineSecondsRaw := include "base.get" (list . "activeDeadlineSeconds" (dict "allowEmpty" false)) }}
  {{- if $_activeDeadlineSecondsRaw }}
    {{- $_activeDeadlineSecondsText := include "base.scalar.int" (list $_activeDeadlineSecondsRaw true) }}
    {{- $_activeDeadlineSecondsValue := int (include "base.int.range" (list (int (include "base.int" $_activeDeadlineSecondsText)) 0)) }}
    {{- if gt $_activeDeadlineSecondsValue 0 }}
      {{- include "base.field" (list "activeDeadlineSeconds" $_activeDeadlineSecondsValue "base.int") }}
    {{- end }}
  {{- end }}

  {{- /* affinity（Affinity, 可选）: 内部逐键识别同级别名后归一化为规范键，同级字段补缺且 affinity 内值优先。 */ -}}
  {{- $affinity := dict }}
  {{- $_affinityRaw := include "base.get" (list . "affinity") | trim }}
  {{- if $_affinityRaw }}
    {{- $_affinityParsed := $_affinityRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_affinityParsed) "true" }}
      {{- fail "[core.podSpec] affinity: must be map type" }}
    {{- end }}
    {{- range $_key := list "nodeAffinity" "podAffinity" "podAntiAffinity" }}
      {{- $_innerRaw := include "base.get" (list $_affinityParsed $_key) | trim }}
      {{- if $_innerRaw }}
        {{- $_innerParsed := $_innerRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_innerParsed) "true" }}
          {{- fail (printf "[core.podSpec] affinity.%s: must be map type" $_key) }}
        {{- end }}
        {{- if $_innerParsed }}
          {{- $_ := set $affinity $_key (mustDeepCopy $_innerParsed) }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- $affinitySiblings := dict }}
  {{- range $_key := list "nodeAffinity" "podAffinity" "podAntiAffinity" }}
    {{- $_siblingRaw := include "base.get" (list $ $_key) | trim }}
    {{- if $_siblingRaw }}
      {{- $_siblingParsed := $_siblingRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_siblingParsed) "true" }}
        {{- fail (printf "[core.podSpec] %s: must be map type" $_key) }}
      {{- end }}
      {{- if $_siblingParsed }}
        {{- $_ := set $affinitySiblings $_key $_siblingParsed }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- $_ := mustMerge $affinity $affinitySiblings }}
  {{- if $affinity }}
    {{- $_affinityRendered := include "definitions.affinity" $affinity | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_affinityRendered) "true" }}
      {{- fail "[core.podSpec] affinity: invalid YAML output from definitions.affinity" }}
    {{- end }}
    {{- if $_affinityRendered }}
      {{- include "base.field" (list "affinity" $_affinityRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* automountServiceAccountToken（boolean, 可选）: 仅 true 输出。 */ -}}
  {{- if get $bools "automountServiceAccountToken" }}
    {{- include "base.field" (list "automountServiceAccountToken" true "base.bool") }}
  {{- end }}

  {{- /* 容器委托上下文: 固定的 Files、Values、Context 只按存在状态取一次，供 containers 与 initContainers 共用。 */ -}}
  {{- $containerExtras := pick $ "Files" "Values" "Context" }}

  {{- /* containers（Container array, 必填）: map 归一为单元素数组后逐项委托。 */ -}}
  {{- $_containersRaw := include "base.get" (list . "containers" (dict "required" true)) | trim }}
  {{- if not $_containersRaw }}
    {{- fail "[core.podSpec] containers: required field is missing" }}
  {{- end }}
  {{- /* base.get 对数组输出顶层 YAML 序列，需用 fromYamlArray 恢复；失败时再按 map 形态解析为单元素数组。 */ -}}
  {{- $_containers := $_containersRaw | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_containers) "true" }}
    {{- $_containers = $_containersRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_containers) "true" }}
      {{- fail "[core.podSpec] containers: must be map or array type" }}
    {{- end }}
    {{- $_containers = list $_containers }}
  {{- end }}
  {{- $containers := list }}
  {{- range $_item := $_containers }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[core.podSpec] containers: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.container" (mustMerge $_item (dict "os" $os) $containerExtras) | fromYaml }}
    {{- if and (ne (include "base.isFromYamlError" $_rendered) "true") $_rendered }}
      {{- $containers = mustAppend $containers $_rendered }}
    {{- end }}
  {{- end }}
  {{- $containers = mustUniq $containers }}
  {{- if not $containers }}
    {{- fail "[core.podSpec] containers: required field has no valid output" }}
  {{- end }}
  {{- include "base.field" (list "containers" $containers "base.slice") }}

  {{- /* dnsPolicy（string, 可选）: 大小写不敏感归一化为官方值后按 Kubernetes 枚举校验。 */ -}}
  {{- $dnsPolicy := include "base.string.normalize" (include "base.get" (list . "dnsPolicy")) | trim }}
  {{- if $dnsPolicy }}
    {{- $allows := list "ClusterFirstWithHostNet" "ClusterFirst" "Default" "None" }}
    {{- $dnsPolicy = include "base.string.enum" (list $dnsPolicy $allows) }}
    {{- include "base.field" (list "dnsPolicy" $dnsPolicy "base.string" $allows) }}
  {{- end }}

  {{- /* hostAliases（HostAlias array, 可选）: 字符串项按空格/逗号拆分后委托。 */ -}}
  {{- $_hostAliasesRaw := include "base.get" (list . "hostAliases") | trim }}
  {{- if $_hostAliasesRaw }}
    {{- $_hostAliasesArr := $_hostAliasesRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_hostAliasesArr) "true" }}
      {{- fail "[core.podSpec] hostAliases: must be array type" }}
    {{- end }}
    {{- $hostAliases := list }}
    {{- range $_entry := $_hostAliasesArr }}
      {{- $_hostAlias := dict }}
      {{- if kindIs "map" $_entry }}
        {{- $_hostAlias = mustDeepCopy $_entry }}
      {{- else if kindIs "string" $_entry }}
        {{- $_parts := mustWithout (mustRegexSplit $_const.SPLIT.SPACE_COMMA (trim $_entry) -1) "" }}
        {{- if lt (len $_parts) 2 }}
          {{- fail (printf "[core.podSpec] hostAliases: '%s' must contain an IP and hostname" $_entry) }}
        {{- end }}
        {{- $_hostnames := list }}
        {{- range $_hostname := mustRest $_parts }}
          {{- $_hostnames = mustAppend $_hostnames (toString $_hostname) }}
        {{- end }}
        {{- $_hostAlias = dict "ip" (toString (index $_parts 0)) "hostnames" $_hostnames }}
      {{- else }}
        {{- fail "[core.podSpec] hostAliases: each item must be string or object type" }}
      {{- end }}
      {{- $_rendered := include "definitions.hostAlias" $_hostAlias | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[core.podSpec] hostAliases: invalid YAML output from definitions.hostAlias" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $hostAliases = mustAppend $hostAliases $_rendered }}
      {{- end }}
    {{- end }}
    {{- $hostAliases = mustUniq $hostAliases }}
    {{- if $hostAliases }}
      {{- include "base.field" (list "hostAliases" $hostAliases "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* hostIPC（boolean, 可选）: 仅 true 输出。 */ -}}
  {{- if get $bools "hostIPC" }}
    {{- include "base.field" (list "hostIPC" true "base.bool") }}
  {{- end }}

  {{- /* hostNetwork（boolean, 可选）: 仅 true 输出。 */ -}}
  {{- if get $bools "hostNetwork" }}
    {{- include "base.field" (list "hostNetwork" true "base.bool") }}
  {{- end }}

  {{- /* hostPID（boolean, 可选）: 仅 true 输出。 */ -}}
  {{- if get $bools "hostPID" }}
    {{- include "base.field" (list "hostPID" true "base.bool") }}
  {{- end }}

  {{- /* hostUsers（boolean, 可选）: true 与 false 均输出。 */ -}}
  {{- if hasKey $bools "hostUsers" }}
    {{- include "base.field" (list "hostUsers" (get $bools "hostUsers") "base.bool") }}
  {{- end }}

  {{- /* hostname（string, 可选）: 按 RFC 1035 单段名称校验。 */ -}}
  {{- $hostname := include "base.string.normalize" (include "base.get" (list . "hostname")) | trim }}
  {{- if $hostname }}
    {{- include "base.field" (list "hostname" (include "base.rfc" (list $hostname "1035")) "quote") }}
  {{- end }}

  {{- /* hostnameOverride（string, 可选）: 按 RFC 1123 单段名称校验。 */ -}}
  {{- if $hostnameOverride }}
    {{- include "base.field" (list "hostnameOverride" (include "base.rfc" (list $hostnameOverride "1123")) "quote") }}
  {{- end }}

  {{- /* imagePullSecrets（LocalObjectReference array, 可选）: 字符串项补齐 name 后逐项委托。 */ -}}
  {{- $_imagePullSecretsRaw := include "base.get" (list . "imagePullSecrets") | trim }}
  {{- if $_imagePullSecretsRaw }}
    {{- $_imagePullSecretsArr := $_imagePullSecretsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_imagePullSecretsArr) "true" }}
      {{- fail "[core.podSpec] imagePullSecrets: must be array type" }}
    {{- end }}
    {{- $imagePullSecrets := list }}
    {{- range $_entry := $_imagePullSecretsArr }}
      {{- $_reference := dict }}
      {{- if kindIs "map" $_entry }}
        {{- $_reference = mustDeepCopy $_entry }}
      {{- else if kindIs "string" $_entry }}
        {{- $_reference = dict "name" $_entry }}
      {{- else }}
        {{- fail "[core.podSpec] imagePullSecrets: each item must be string or object type" }}
      {{- end }}
      {{- $_rendered := include "definitions.localObjectReference" $_reference | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[core.podSpec] imagePullSecrets: invalid YAML output from definitions.localObjectReference" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $imagePullSecrets = mustAppend $imagePullSecrets $_rendered }}
      {{- end }}
    {{- end }}
    {{- $imagePullSecrets = mustUniq $imagePullSecrets }}
    {{- if $imagePullSecrets }}
      {{- include "base.field" (list "imagePullSecrets" $imagePullSecrets "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* initContainers（Container array, 可选）: 归一化与委托规则同 containers。 */ -}}
  {{- $_initContainersRaw := include "base.get" (list . "initContainers") | trim }}
  {{- if $_initContainersRaw }}
    {{- /* base.get 对数组输出顶层 YAML 序列，需用 fromYamlArray 恢复；失败时再按 map 形态解析为单元素数组。 */ -}}
    {{- $_initContainers := $_initContainersRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_initContainers) "true" }}
      {{- $_initContainers = $_initContainersRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_initContainers) "true" }}
        {{- fail "[core.podSpec] initContainers: must be map or array type" }}
      {{- end }}
      {{- $_initContainers = list $_initContainers }}
    {{- end }}
    {{- $initContainers := list }}
    {{- range $_item := $_initContainers }}
      {{- if not (kindIs "map" $_item) }}
        {{- fail "[core.podSpec] initContainers: each item must be object type" }}
      {{- end }}
      {{- $_rendered := include "definitions.container" (mustMerge $_item (dict "os" $os) $containerExtras) | fromYaml }}
      {{- if and (ne (include "base.isFromYamlError" $_rendered) "true") $_rendered }}
        {{- $initContainers = mustAppend $initContainers $_rendered }}
      {{- end }}
    {{- end }}
    {{- $initContainers = mustUniq $initContainers }}
    {{- if $initContainers }}
      {{- include "base.field" (list "initContainers" $initContainers "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* nodeName（string, 可选）: 非空时输出原字符串。 */ -}}
  {{- $nodeName := include "base.string.normalize" (include "base.get" (list . "nodeName")) | trim }}
  {{- if $nodeName }}
    {{- include "base.field" (list "nodeName" $nodeName "quote") }}
  {{- end }}

  {{- /* nodeSelector（object, 可选）: 非空 map 输出，其他类型失败。 */ -}}
  {{- $_nodeSelectorRaw := include "base.get" (list . "nodeSelector") | trim }}
  {{- if $_nodeSelectorRaw }}
    {{- $_nodeSelector := $_nodeSelectorRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_nodeSelector) "true" }}
      {{- fail "[core.podSpec] nodeSelector: must be map type" }}
    {{- end }}
    {{- if $_nodeSelector }}
      {{- include "base.field" (list "nodeSelector" $_nodeSelector "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* os（PodOS, 可选）: 委托归一化对象。 */ -}}
  {{- if $os }}
    {{- $_osRendered := include "definitions.podOS" $os | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_osRendered) "true" }}
      {{- fail "[core.podSpec] os: invalid YAML output from definitions.podOS" }}
    {{- end }}
    {{- if $_osRendered }}
      {{- include "base.field" (list "os" $_osRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* preemptionPolicy（string, 可选）: 大小写不敏感归一化为官方值后按 Kubernetes 枚举校验。 */ -}}
  {{- $preemptionPolicy := include "base.string.normalize" (include "base.get" (list . "preemptionPolicy")) | trim }}
  {{- if $preemptionPolicy }}
    {{- $allows := list "Never" "PreemptLowerPriority" }}
    {{- $preemptionPolicy = include "base.string.enum" (list $preemptionPolicy $allows) }}
    {{- include "base.field" (list "preemptionPolicy" $preemptionPolicy "base.string" $allows) }}
  {{- end }}

  {{- /* priorityClassName（string, 可选）: 非空时输出，不限制枚举。 */ -}}
  {{- $priorityClassName := include "base.string.normalize" (include "base.get" (list . "priorityClassName")) | trim }}
  {{- if $priorityClassName }}
    {{- include "base.field" (list "priorityClassName" $priorityClassName "quote") }}
  {{- end }}

  {{- /* readinessGates（PodReadinessGate array, 可选）: 字符串项补齐 conditionType 后逐项委托。 */ -}}
  {{- $_readinessGatesRaw := include "base.get" (list . "readinessGates") | trim }}
  {{- if $_readinessGatesRaw }}
    {{- $_readinessGatesArr := $_readinessGatesRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_readinessGatesArr) "true" }}
      {{- fail "[core.podSpec] readinessGates: must be array type" }}
    {{- end }}
    {{- $readinessGates := list }}
    {{- range $_entry := $_readinessGatesArr }}
      {{- $_gate := dict }}
      {{- if kindIs "map" $_entry }}
        {{- $_gate = mustDeepCopy $_entry }}
      {{- else if kindIs "string" $_entry }}
        {{- $_gate = dict "conditionType" $_entry }}
      {{- else }}
        {{- fail "[core.podSpec] readinessGates: each item must be string or object type" }}
      {{- end }}
      {{- $_rendered := include "definitions.podReadinessGate" $_gate | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[core.podSpec] readinessGates: invalid YAML output from definitions.podReadinessGate" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $readinessGates = mustAppend $readinessGates $_rendered }}
      {{- end }}
    {{- end }}
    {{- $readinessGates = mustUniq $readinessGates }}
    {{- if $readinessGates }}
      {{- include "base.field" (list "readinessGates" $readinessGates "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* resourceClaims（PodResourceClaim array, 可选）: 字符串最多拆为三段，缺省段不写入。 */ -}}
  {{- $_resourceClaimsRaw := include "base.get" (list . "resourceClaims") | trim }}
  {{- if $_resourceClaimsRaw }}
    {{- $_resourceClaimsArr := $_resourceClaimsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_resourceClaimsArr) "true" }}
      {{- fail "[core.podSpec] resourceClaims: must be array type" }}
    {{- end }}
    {{- $resourceClaims := list }}
    {{- range $_entry := $_resourceClaimsArr }}
      {{- $_claim := dict }}
      {{- if kindIs "map" $_entry }}
        {{- $_claim = mustDeepCopy $_entry }}
      {{- else if kindIs "string" $_entry }}
        {{- $_parts := mustWithout (mustRegexSplit $_const.SPLIT.SPACE_COMMA (trim $_entry) -1) "" }}
        {{- if or (eq (len $_parts) 0) (gt (len $_parts) 3) }}
          {{- fail (printf "[core.podSpec] resourceClaims: '%s' must contain one to three segments" $_entry) }}
        {{- end }}
        {{- $_claim = dict "name" (toString (index $_parts 0)) }}
        {{- if ge (len $_parts) 2 }}
          {{- $_ = set $_claim "resourceClaimName" (toString (index $_parts 1)) }}
        {{- end }}
        {{- if ge (len $_parts) 3 }}
          {{- $_ = set $_claim "resourceClaimTemplateName" (toString (index $_parts 2)) }}
        {{- end }}
      {{- else }}
        {{- fail "[core.podSpec] resourceClaims: each item must be string or object type" }}
      {{- end }}
      {{- $_rendered := include "definitions.podResourceClaim" $_claim | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[core.podSpec] resourceClaims: invalid YAML output from definitions.podResourceClaim" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $resourceClaims = mustAppend $resourceClaims $_rendered }}
      {{- end }}
    {{- end }}
    {{- $resourceClaims = mustUniq $resourceClaims }}
    {{- if $resourceClaims }}
      {{- include "base.field" (list "resourceClaims" $resourceClaims "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* resources（ResourceRequirements, 可选）: resourcesFileRefs 优先从文件读取并合并；未设置或解析后无有效项时回退到内联 resources。 */ -}}
  {{- $_resourcesParsed := dict }}
  {{- $_fileRefsRaw := include "base.get" (list . "resourcesFileRefs") | trim }}
  {{- if $_fileRefsRaw }}
    {{- $_fileRefsMerged := include "base.fileRefs" (list . $_fileRefsRaw) }}
    {{- if $_fileRefsMerged }}
      {{- $_resourcesParsed = $_fileRefsMerged | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_resourcesParsed) "true" }}
        {{- fail "[core.podSpec] resourcesFileRefs: invalid YAML output from base.fileRefs" }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- if not $_resourcesParsed }}
    {{- $_resourcesRaw := include "base.get" (list . "resources") | trim }}
    {{- if $_resourcesRaw }}
      {{- $_resourcesParsed = $_resourcesRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_resourcesParsed) "true" }}
        {{- fail "[core.podSpec] resources: must be map type" }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- if $_resourcesParsed }}
    {{- $_rendered := include "definitions.resourceRequirements" (mustMerge (dict "_kind" "PodSpec") $_resourcesParsed) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[core.podSpec] resources: invalid YAML output from definitions.resourceRequirements" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "resources" $_rendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* restartPolicy（string, 可选）: 按 _rkind 判定 Job 身份决定允许值；Job 身份下缺失或为空时兜底 Never。 */ -}}
  {{- $_rkind := include "base.get" (list . "_rkind" (dict "alias" false)) | trim }}
  {{- $isJob := has $_rkind (list "Job" "CronJob") }}
  {{- $restartPolicy := include "base.string.normalize" (include "base.get" (list . "restartPolicy")) | trim }}
  {{- if and (not $restartPolicy) $isJob }}
    {{- $restartPolicy = "Never" }}
  {{- end }}
  {{- if $restartPolicy }}
    {{- $allows := ternary (list "Never" "OnFailure") (list "Always" "Never" "OnFailure") $isJob }}
    {{- $restartPolicy = include "base.string.enum" (list $restartPolicy $allows) }}
    {{- include "base.field" (list "restartPolicy" $restartPolicy "base.string" $allows) }}
  {{- end }}

  {{- /* runtimeClassName（string, 可选）: 非空时输出原字符串。 */ -}}
  {{- $runtimeClassName := include "base.string.normalize" (include "base.get" (list . "runtimeClassName")) | trim }}
  {{- if $runtimeClassName }}
    {{- include "base.field" (list "runtimeClassName" $runtimeClassName "quote") }}
  {{- end }}

  {{- /* schedulerName（string, 可选）: 非空时输出原字符串。 */ -}}
  {{- $schedulerName := include "base.string.normalize" (include "base.get" (list . "schedulerName")) | trim }}
  {{- if $schedulerName }}
    {{- include "base.field" (list "schedulerName" $schedulerName "quote") }}
  {{- end }}

  {{- /* securityContext（PodSecurityContext, 可选）: 复制原对象并注入同源 os 后委托。 */ -}}
  {{- $_securityContextRaw := include "base.get" (list . "securityContext") | trim }}
  {{- if $_securityContextRaw }}
    {{- $_securityContextParsed := $_securityContextRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_securityContextParsed) "true" }}
      {{- fail "[core.podSpec] securityContext: must be map type" }}
    {{- end }}
    {{- if $_securityContextParsed }}
      {{- $securityContext := mustDeepCopy $_securityContextParsed }}
      {{- $_ = set $securityContext "os" $os }}
      {{- $_rendered := include "definitions.podSecurityContext" $securityContext | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[core.podSpec] securityContext: invalid YAML output from definitions.podSecurityContext" }}
      {{- end }}
      {{- if $_rendered }}
        {{- include "base.field" (list "securityContext" $_rendered "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* serviceAccountName（string, 可选）: 非空时输出原字符串。 */ -}}
  {{- $serviceAccountName := include "base.string.normalize" (include "base.get" (list . "serviceAccountName")) | trim }}
  {{- if $serviceAccountName }}
    {{- include "base.field" (list "serviceAccountName" $serviceAccountName "quote") }}
  {{- end }}

  {{- /* setHostnameAsFQDN（boolean, 可选）: 仅 true 输出。 */ -}}
  {{- if get $bools "setHostnameAsFQDN" }}
    {{- include "base.field" (list "setHostnameAsFQDN" true "base.bool") }}
  {{- end }}

  {{- /* shareProcessNamespace（boolean, 可选）: 仅 true 输出。 */ -}}
  {{- if get $bools "shareProcessNamespace" }}
    {{- include "base.field" (list "shareProcessNamespace" true "base.bool") }}
  {{- end }}

  {{- /* subdomain（string, 可选）: 非空时输出原字符串并保持字符串类型。 */ -}}
  {{- $subdomain := include "base.string.normalize" (include "base.get" (list . "subdomain")) | trim }}
  {{- if $subdomain }}
    {{- include "base.field" (list "subdomain" $subdomain "quote") }}
  {{- end }}

  {{- /* terminationGracePeriodSeconds（integer, 可选）: 接受整数、整数值浮点或无符号十进制整数字符串；缺失或 null 不输出，显式空字符串与仅空白字符串中断；非负整数均输出，显式 0 也输出。 */ -}}
  {{- $_terminationGracePeriodSecondsRaw := include "base.get" (list . "terminationGracePeriodSeconds" (dict "allowEmpty" false)) }}
  {{- if $_terminationGracePeriodSecondsRaw }}
    {{- $_terminationGracePeriodSecondsText := include "base.scalar.int" (list $_terminationGracePeriodSecondsRaw true) }}
    {{- include "base.field" (list "terminationGracePeriodSeconds" (int (include "base.int.range" (list (int (include "base.int" $_terminationGracePeriodSecondsText)) 0))) "base.int") }}
  {{- end }}

  {{- /* tolerations（Toleration array, 可选）: 逐项以自身为上下文委托。 */ -}}
  {{- $_tolerationsRaw := include "base.get" (list . "tolerations") | trim }}
  {{- if $_tolerationsRaw }}
    {{- $_tolerationsArr := $_tolerationsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_tolerationsArr) "true" }}
      {{- fail "[core.podSpec] tolerations: must be array type" }}
    {{- end }}
    {{- $tolerations := list }}
    {{- range $_entry := $_tolerationsArr }}
      {{- if not (kindIs "map" $_entry) }}
        {{- fail "[core.podSpec] tolerations: each item must be object type" }}
      {{- end }}
      {{- $_rendered := include "definitions.toleration" $_entry | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[core.podSpec] tolerations: invalid YAML output from definitions.toleration" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $tolerations = mustAppend $tolerations $_rendered }}
      {{- end }}
    {{- end }}
    {{- $tolerations = mustUniq $tolerations }}
    {{- if $tolerations }}
      {{- include "base.field" (list "tolerations" $tolerations "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* topologySpreadConstraints（TopologySpreadConstraint array, 可选）: 逐项以自身为上下文委托。 */ -}}
  {{- $_topologySpreadConstraintsRaw := include "base.get" (list . "topologySpreadConstraints") | trim }}
  {{- if $_topologySpreadConstraintsRaw }}
    {{- $_topologySpreadConstraintsArr := $_topologySpreadConstraintsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_topologySpreadConstraintsArr) "true" }}
      {{- fail "[core.podSpec] topologySpreadConstraints: must be array type" }}
    {{- end }}
    {{- $topologySpreadConstraints := list }}
    {{- range $_entry := $_topologySpreadConstraintsArr }}
      {{- if not (kindIs "map" $_entry) }}
        {{- fail "[core.podSpec] topologySpreadConstraints: each item must be object type" }}
      {{- end }}
      {{- $_rendered := include "definitions.topologySpreadConstraint" $_entry | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[core.podSpec] topologySpreadConstraints: invalid YAML output from definitions.topologySpreadConstraint" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $topologySpreadConstraints = mustAppend $topologySpreadConstraints $_rendered }}
      {{- end }}
    {{- end }}
    {{- $topologySpreadConstraints = mustUniq $topologySpreadConstraints }}
    {{- if $topologySpreadConstraints }}
      {{- include "base.field" (list "topologySpreadConstraints" $topologySpreadConstraints "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* volumes（Volume array, 可选）: 原生对象与字符串短写统一归一化为 name + source，交给 definitions.volume。 */ -}}
  {{- $_volumesRaw := include "base.get" (list . "volumes") | trim }}
  {{- if $_volumesRaw }}
    {{- $_volumesArr := $_volumesRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_volumesArr) "true" }}
      {{- fail "[core.podSpec] volumes: must be array type" }}
    {{- end }}
    {{- $volumeTypes := dict "cm" "configMap" "configmap" "configMap" "secret" "secret" "pvc" "persistentVolumeClaim" "persistentvolumeclaim" "persistentVolumeClaim" "emptydir" "emptyDir" "hostpath" "hostPath" "nfs" "nfs" "image" "image" "fc" "fc" "iscsi" "iscsi" "csi" "csi" "downwardapi" "downwardAPI" "api" "downwardAPI" }}
    {{- $volumes := list }}
    {{- range $_entry := $_volumesArr }}
      {{- $volume := dict }}
      {{- if kindIs "map" $_entry }}
        {{- $_ = set $volume "name" (get $_entry "name") }}
        {{- $_volumeType := "" }}
        {{- $_volumeData := "" }}
        {{- range $_key, $_value := $_entry }}
          {{- if ne $_key "name" }}
            {{- if $_volumeType }}
              {{- fail (printf "[core.podSpec] volumes: '%v' has more than one volume source key" (get $volume "name")) }}
            {{- end }}
            {{- $_volumeType = $_key }}
            {{- $_volumeData = $_value }}
          {{- end }}
        {{- end }}
        {{- if not $_volumeType }}
          {{- fail (printf "[core.podSpec] volumes: '%v' must contain exactly one volume source key" (get $volume "name")) }}
        {{- end }}
        {{- if hasKey $volumeTypes (lower $_volumeType) }}
          {{- $_volumeType = get $volumeTypes (lower $_volumeType) }}
        {{- end }}
        {{- if and (or (eq $_volumeType "ephemeral") (eq $_volumeType "projected")) (kindIs "string" $_volumeData) }}
          {{- fail (printf "[core.podSpec] volumes: '%v' %s: string input is not supported, use object/map format" (get $volume "name") $_volumeType) }}
        {{- end }}
        {{- $_ = set $volume $_volumeType $_volumeData }}
      {{- else if kindIs "string" $_entry }}
        {{- $_text := trim $_entry }}
        {{- if mustRegexMatch $_const.K8S.VOLUME.UNSUPPORTED_SHORT $_text }}
          {{- fail (printf "[core.podSpec] volumes: '%s': string input is not supported, use object/map format" $_text) }}
        {{- end }}
        {{- if not (mustRegexMatch $_const.K8S.VOLUME.SHORT $_text) }}
          {{- fail (printf "[core.podSpec] volumes: '%s' does not match the short form" $_entry) }}
        {{- end }}
        {{- $_volumeType := mustRegexReplaceAll $_const.K8S.VOLUME.SHORT $_text "$1" | trim }}
        {{- $_volumeName := mustRegexReplaceAll $_const.K8S.VOLUME.SHORT $_text "$2" | trim }}
        {{- $_volumeData := mustRegexReplaceAll $_const.K8S.VOLUME.SHORT $_text "$3" | trim }}
        {{- $_volumeType = get $volumeTypes (lower $_volumeType) }}
        {{- $_ = set $volume "name" $_volumeName }}
        {{- $_ = set $volume $_volumeType $_volumeData }}
      {{- else }}
        {{- fail "[core.podSpec] volumes: each item must be string or object type" }}
      {{- end }}
      {{- $_rendered := include "definitions.volume" $volume | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[core.podSpec] volumes: invalid YAML output from definitions.volume" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $volumes = mustAppend $volumes $_rendered }}
      {{- end }}
    {{- end }}
    {{- $volumes = mustUniq $volumes }}
    {{- if $volumes }}
      {{- include "base.field" (list "volumes" $volumes "base.slice") }}
    {{- end }}
  {{- end }}
{{- end }}
