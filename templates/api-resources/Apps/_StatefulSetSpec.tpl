{{- /*
  渲染 Kubernetes StatefulSetSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - minReadySeconds (integer, 可选): 接受整数或无符号十进制整数字符串，缺失或 null 时不输出，显式空字符串与仅空白字符串中断；显式 0 与正值输出，上限 2147483647。
    - ordinals (StatefulSetOrdinals, 可选): 原生 map 只保留 start；integer 形态等价于 start，为 0 时不输出；map 形态 start: 0 输出；start 大于 replicas（缺失时按 1）时中断；归一化后委托 definitions.statefulSetOrdinals 渲染。
    - persistentVolumeClaimRetentionPolicy (StatefulSetPersistentVolumeClaimRetentionPolicy, 可选): map 原样委托；字符串简写按 whenDeleted、whenScaled 两段捕获，归一化时折叠引号后下传，由该模板完成枚举归一化与渲染。
    - podManagementPolicy (string, 可选): 大小写不敏感匹配 OrderedReady、Parallel，归一化为官方值后输出。
    - replicas (integer, 可选): 接受整数或无符号十进制整数字符串，缺失或 null 不输出，显式空字符串与仅空白字符串中断；允许显式 0，上限 2147483647。
    - revisionHistoryLimit (integer, 可选): 接受整数或无符号十进制整数字符串，缺失或 null 不输出，显式空字符串与仅空白字符串中断；允许显式 0，上限 2147483647。
    - selector (LabelSelector, 必填): 清洗字段并以用户标签左优合并基础标签后委托 definitions.labelSelector 渲染。
    - serviceName (string, 必填): 按 YAML 标量语义解码后非空时输出，以带引号标量渲染。
    - template (PodTemplateSpec, 必填): 透传原始上下文并委托 core.podTemplateSpec 渲染。
    - updateStrategy (StatefulSetUpdateStrategy, 可选): map 原样委托；字符串简写按 type、maxUnavailable、partition 三段捕获，归一化时折叠引号后下传，由该模板完成 type 归一化与滚动参数渲染。
    - volumeClaimTemplates (PersistentVolumeClaim array, 可选): 空数组省略；逐项校验对象类型后把上层 _rkind 注入该元素并委托 core.persistentVolumeClaim 渲染。

  边界:
    - 只输出 StatefulSetSpec 当前层字段，不包含 spec 父键；其余字段静默忽略。
    - ordinals 的 integer 形态、0 值省略与 replicas 上限由本模板负责；map 与 integer 的归一化互斥，解析失败后不静默回退。
    - persistentVolumeClaimRetentionPolicy 与 updateStrategy 的枚举归一化、空字段省略与 type 守卫由对应 definitions 模板负责；本模板只做形态分派、字符串简写语法校验、捕获值引号折叠与字段写入。
    - 子模板返回空输出时省略对应字段，不中断；子模板返回无效 YAML 时中断，非 map/list 结果由 base.map 或 base.slice 中断。
    - 四个整数字段均不内置默认值，缺失或 null 时不输出，由 Kubernetes API 自身默认值生效；显式空字符串与仅空白字符串中断；无符号十进制整数字符串可用，小数浮点与其他类型由 base.int 中断。

  入参: 上下文 map，可包含上述 StatefulSetSpec 字段以及基础标签和 PodTemplateSpec 所需上下文。

  返回值: 可嵌入 StatefulSet 的 spec 下的 StatefulSetSpec YAML 字段片段。

  示例:
    {{- include "apps.statefulSetSpec" (dict "selector" (dict) "serviceName" "demo") }}
*/ -}}
{{- define "apps.statefulSetSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* minReadySeconds（integer）: 缺失或 null 时不输出，由 API 默认值生效；显式空字符串与仅空白字符串中断；显式 0 与正整数渲染，上限 2147483647。 */ -}}
  {{- $_minReadySecondsRaw := include "base.get" (list . "minReadySeconds" (dict "allowEmpty" false)) }}
  {{- if $_minReadySecondsRaw }}
    {{- $_minReadySecondsText := include "base.scalar.int" (list $_minReadySecondsRaw true) }}
    {{- include "base.field" (list "minReadySeconds" (int (include "base.int.range" (list (int (include "base.int" $_minReadySecondsText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* replicas（integer）: 与 ordinals 的 start 上限比较，缺失时以官方默认值 1 参与比较；渲染保留在官方字段位置。 */ -}}
  {{- $_replicasRaw := include "base.get" (list . "replicas" (dict "allowEmpty" false)) | trim }}
  {{- $replicas := 0 }}
  {{- $replicasBound := 1 }}
  {{- if $_replicasRaw }}
    {{- $_replicasText := include "base.scalar.int" (list $_replicasRaw true) }}
    {{- $replicas = int (include "base.int.range" (list (int (include "base.int" $_replicasText)) 0 2147483647)) }}
    {{- $replicasBound = $replicas }}
  {{- end }}

  {{- /* ordinals（StatefulSetOrdinals）: map 只保留 start，integer 等价于 start；integer 0 不输出，map 的 start: 0 输出；start 超出副本上限时中断。 */ -}}
  {{- $ordinals := dict }}
  {{- $_ordinalsRaw := include "base.get" (list . "ordinals") | trim }}
  {{- if $_ordinalsRaw }}
    {{- $_ordinalsMap := $_ordinalsRaw | fromYaml }}

    {{- if eq (include "base.isFromYamlError" $_ordinalsMap) "true" }}
      {{- $_ordinalsScalar := fromYaml (printf "v: %s" $_ordinalsRaw) }}
      {{- if eq (include "base.isFromYamlError" $_ordinalsScalar) "true" }}
        {{- fail "[apps.statefulSetSpec] ordinals: must be map or integer type" }}
      {{- end }}
      {{- $_ordinalsStart := int (include "base.int.range" (list (int (include "base.int" $_ordinalsScalar.v)) 0 2147483647)) }}
      {{- if gt $_ordinalsStart 0 }}
        {{- $_ := set $ordinals "start" $_ordinalsStart }}
      {{- end }}

    {{- else }}
      {{- $_startRaw := include "base.get" (list $_ordinalsMap "start" (dict "allowEmpty" false)) | trim }}
      {{- if $_startRaw }}
        {{- $_startText := include "base.scalar.int" (list $_startRaw true) }}
        {{- $_ := set $ordinals "start" (int (include "base.int.range" (list (int (include "base.int" $_startText)) 0 2147483647))) }}
      {{- end }}
    {{- end }}

    {{- if and $ordinals (gt (int (get $ordinals "start")) $replicasBound) }}
      {{- fail (printf "[apps.statefulSetSpec] ordinals: start must not be greater than replicas, got '%d' and '%d'" (get $ordinals "start") $replicasBound) }}
    {{- end }}
  {{- end }}

  {{- if $ordinals }}
    {{- $ordinalsRendered := include "definitions.statefulSetOrdinals" $ordinals | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $ordinalsRendered) "true" }}
      {{- fail "[apps.statefulSetSpec] ordinals: definitions.statefulSetOrdinals returned invalid YAML" }}
    {{- end }}
    {{- if $ordinalsRendered }}
      {{- include "base.field" (list "ordinals" $ordinalsRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* persistentVolumeClaimRetentionPolicy（StatefulSetPersistentVolumeClaimRetentionPolicy）: 可选，map 原样委托；字符串简写捕获后折叠引号再委托渲染。 */ -}}
  {{- $_policyRaw := include "base.get" (list . "persistentVolumeClaimRetentionPolicy") | trim }}
  {{- $policy := dict }}
  {{- if $_policyRaw }}
    {{- $_policyParsed := $_policyRaw | fromYaml }}

    {{- if eq (include "base.isFromYamlError" $_policyParsed) "true" }}
      {{- $_policyText := include "base.string.normalize" $_policyRaw | trim }}
      {{- $pattern := $_const.APPS.STATEFUL_SET.PERSISTENT_VOLUME_CLAIM_RETENTION_POLICY }}
      {{- if not (mustRegexMatch $pattern $_policyText) }}
        {{- fail (printf "[apps.statefulSetSpec] persistentVolumeClaimRetentionPolicy: does not match %s, got '%s'" $pattern $_policyText) }}
      {{- end }}
      {{- $policy = dict
            "whenDeleted" (trimAll "\"'" (mustRegexReplaceAll $pattern $_policyText "$1"))
            "whenScaled" (trimAll "\"'" (mustRegexReplaceAll $pattern $_policyText "$2")) }}

    {{- else }}
      {{- $policy = $_policyParsed }}
    {{- end }}

    {{- $policyOutput := include "definitions.statefulSetPersistentVolumeClaimRetentionPolicy" $policy | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $policyOutput) "true" }}
      {{- fail "[apps.statefulSetSpec] persistentVolumeClaimRetentionPolicy: definitions.statefulSetPersistentVolumeClaimRetentionPolicy returned invalid YAML" }}
    {{- end }}
    {{- if $policyOutput }}
      {{- include "base.field" (list "persistentVolumeClaimRetentionPolicy" $policyOutput "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* podManagementPolicy（string）: 缺失或为空时不输出，非空时大小写不敏感归一化为 OrderedReady 或 Parallel。 */ -}}
  {{- $podManagementPolicy := include "base.string.normalize" (include "base.get" (list . "podManagementPolicy")) | trim }}
  {{- $podManagementPolicyAllows := list "OrderedReady" "Parallel" }}
  {{- if $podManagementPolicy }}
    {{- $podManagementPolicy = include "base.string.enum" (list $podManagementPolicy $podManagementPolicyAllows) }}
    {{- include "base.field" (list "podManagementPolicy" $podManagementPolicy "" $podManagementPolicyAllows) }}
  {{- end }}

  {{- /* replicas（integer）: 缺失或 null 时不输出，由 API 默认值生效；显式空字符串与仅空白字符串中断；允许显式 0 并渲染 0，上限 2147483647。 */ -}}
  {{- if $_replicasRaw }}
    {{- include "base.field" (list "replicas" $replicas "base.int") }}
  {{- end }}

  {{- /* revisionHistoryLimit（integer）: 缺失或 null 时不输出，由 API 默认值生效；显式空字符串与仅空白字符串中断；允许显式 0 并渲染 0，上限 2147483647。 */ -}}
  {{- $_revisionHistoryLimitRaw := include "base.get" (list . "revisionHistoryLimit" (dict "allowEmpty" false)) }}
  {{- if $_revisionHistoryLimitRaw }}
    {{- $_revisionHistoryLimitText := include "base.scalar.int" (list $_revisionHistoryLimitRaw true) }}
    {{- include "base.field" (list "revisionHistoryLimit" (int (include "base.int.range" (list (int (include "base.int" $_revisionHistoryLimitText)) 0 2147483647))) "base.int") }}
  {{- end }}

  {{- /* selector（LabelSelector）: 必填，清洗字段并以用户标签左优合并基础标签后委托渲染。 */ -}}
  {{- $_selectorRaw := include "base.get" (list . "selector" (dict "required" true)) }}
  {{- if not $_selectorRaw }}
    {{- fail "[apps.statefulSetSpec] selector: required field is missing or null" }}
  {{- end }}
  {{- $_selectorParsed := $_selectorRaw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_selectorParsed) "true" }}
    {{- fail "[apps.statefulSetSpec] selector: must be map type" }}
  {{- end }}
  {{- $_selector := pick $_selectorParsed "matchExpressions" "matchLabels" "matchExpressionsAlias" "matchLabelsAlias" }}
  {{- $_baseLabels := include "base.labels" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_baseLabels) "true" }}
    {{- fail "[apps.statefulSetSpec] selector: base.labels returned invalid YAML" }}
  {{- end }}

  {{- $selector := mustMergeOverwrite (dict "matchLabels" (mustDeepCopy $_baseLabels)) (mustDeepCopy $_selector) }}
  {{- $selectorOutput := include "definitions.labelSelector" $selector | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $selectorOutput) "true" }}
    {{- fail "[apps.statefulSetSpec] selector: definitions.labelSelector returned invalid YAML" }}
  {{- end }}
  {{- if empty $selectorOutput }}
    {{- fail "[apps.statefulSetSpec] selector: definitions.labelSelector returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "selector" $selectorOutput "base.map") }}

  {{- /* serviceName（string）: 必填，非空时以带引号标量输出。 */ -}}
  {{- $serviceName := include "base.string.normalize" (include "base.get" (list . "serviceName" (dict "required" true))) | trim }}
  {{- if not $serviceName }}
    {{- fail "[apps.statefulSetSpec] serviceName: required field is missing or null" }}
  {{- end }}
  {{- include "base.field" (list "serviceName" $serviceName "quote") }}

  {{- /* template（PodTemplateSpec）: 必填，透传原始上下文并委托渲染。 */ -}}
  {{- $template := include "core.podTemplateSpec" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $template) "true" }}
    {{- fail "[apps.statefulSetSpec] template: core.podTemplateSpec returned invalid YAML" }}
  {{- end }}
  {{- if empty $template }}
    {{- fail "[apps.statefulSetSpec] template: core.podTemplateSpec returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "template" $template "base.map") }}

  {{- /* updateStrategy（StatefulSetUpdateStrategy）: 可选，map 原样委托；字符串简写捕获后折叠引号再委托 definitions.statefulSetUpdateStrategy 渲染。 */ -}}
  {{- $_updateStrategyRaw := include "base.get" (list . "updateStrategy") }}
  {{- if $_updateStrategyRaw }}
    {{- $_updateStrategyParsed := $_updateStrategyRaw | fromYaml }}
    {{- $updateStrategy := $_updateStrategyParsed }}

    {{- if eq (include "base.isFromYamlError" $_updateStrategyParsed) "true" }}
      {{- $_updateStrategyText := include "base.string.normalize" $_updateStrategyRaw | trim }}
      {{- $pattern := $_const.APPS.STATEFUL_SET.UPDATE_STRATEGY }}
      {{- if not (mustRegexMatch $pattern $_updateStrategyText) }}
        {{- fail (printf "[apps.statefulSetSpec] updateStrategy: does not match %s, got '%s'" $pattern $_updateStrategyText) }}
      {{- end }}
      {{- $updateStrategy = dict
            "type" (trimAll "\"'" (mustRegexReplaceAll $pattern $_updateStrategyText "$1"))
            "rollingUpdate" (dict
              "maxUnavailable" (trimAll "\"'" (mustRegexReplaceAll $pattern $_updateStrategyText "$2"))
              "partition" (trimAll "\"'" (mustRegexReplaceAll $pattern $_updateStrategyText "$3"))) }}
    {{- end }}

    {{- $updateStrategyOutput := include "definitions.statefulSetUpdateStrategy" $updateStrategy | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $updateStrategyOutput) "true" }}
      {{- fail "[apps.statefulSetSpec] updateStrategy: definitions.statefulSetUpdateStrategy returned invalid YAML" }}
    {{- end }}
    {{- if $updateStrategyOutput }}
      {{- include "base.field" (list "updateStrategy" $updateStrategyOutput "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* volumeClaimTemplates（PersistentVolumeClaim array）: 可选，空数组省略；上层 _rkind 读取一次后逐项注入该元素，再委托 core.persistentVolumeClaim。 */ -}}
  {{- $_volumeClaimTemplatesRaw := include "base.get" (list . "volumeClaimTemplates") | trim }}
  {{- if $_volumeClaimTemplatesRaw }}
    {{- $_volumeClaimTemplates := $_volumeClaimTemplatesRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_volumeClaimTemplates) "true" }}
      {{- fail "[apps.statefulSetSpec] volumeClaimTemplates: must be array type" }}
    {{- end }}
    {{- $volumeClaimTemplates := list }}
    {{- $rkind := include "base.get" (list . "_rkind" (dict "alias" false)) | trim }}
    {{- range $_item := $_volumeClaimTemplates }}
      {{- if not (kindIs "map" $_item) }}
        {{- fail "[apps.statefulSetSpec] volumeClaimTemplates: each item must be object type" }}
      {{- end }}
      {{- $_ := set $_item "_rkind" $rkind }}
      {{- $_rendered := include "core.persistentVolumeClaim" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[apps.statefulSetSpec] volumeClaimTemplates: core.persistentVolumeClaim returned invalid YAML" }}
      {{- end }}
      {{- $volumeClaimTemplates = mustAppend $volumeClaimTemplates $_rendered }}
    {{- end }}
    {{- if $volumeClaimTemplates }}
      {{- include "base.field" (list "volumeClaimTemplates" $volumeClaimTemplates "base.slice") }}
    {{- end }}
  {{- end }}
{{- end }}
