{{- /*
  渲染 Kubernetes ResourceRequirements 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - claims (ResourceClaim array, 可选): 数组元素可为 string 简写或原生 map，归一化为 map 后逐项委托 definitions.resourceClaim，回收非空结果。
    - limits (object, 可选): 原生 map 或位置简写，委托 definitions.resourceRequirements.field 归一化、校验并返回数据。
    - requests (object, 可选): 同 limits。

  边界:
    - 三个字段均为可选；全部无有效输出时本模板输出空内容，不输出 resources 父键。
    - 只识别 claims、limits、requests 三个规范键；base.get 默认开启别名识别，因此 claimsAlias、limitsAlias、requestsAlias 隐式生效。
    - 容器级资源键允许 cpu、memory、ephemeral-storage、hugepages-<size> 以及形如 <prefix>/<name> 的扩展资源（恰好一个斜杠且两段非空）；不满足这些形态的键静默丢弃。
    - 上下文含 _kind=PodSpec 表示 Pod 级调用：claims 静默忽略，资源键收窄为 cpu、memory、hugepages-<size>，ephemeral-storage 与扩展资源键静默丢弃。
    - _kind 为内部私有控制字段，固定按字面键读取，不参与别名识别。
    - 巨页（hugepages）处理说明: 使用 `cat /proc/meminfo | grep -i huge` 查看宿主机的 Hugepagesize 与 HugePages_Total，按 Hugepagesize 决定 size，按 HugePages_Total 决定 max = size × 页数；size 与 max 必须同单位且换算后成整数倍。
    - cpu 只接受非负整数或 `<integer>m`；memory 使用内存规则，ephemeral-storage 使用存储规则，二者均只接受 `<integer><单位>`；hugepages 的 size 与值按内存规则校验；扩展资源只接受非负整数。
    - 除上述字段及其同级别名以外的入参字段静默忽略；不输出 status。

  入参: 上下文 map，由 core.podSpec 或容器模板透传，可包含以下字段:
    - _kind    (string, 可选)              内部私有调用方标识；PodSpec 表示 Pod 级 resources，不参与别名识别
    - claims   (ResourceClaim array, 可选) 容器使用的资源声明
    - limits   (object, 可选)              资源上限
    - requests (object, 可选)              资源下限

  返回值: 可嵌入 spec 或容器下的 ResourceRequirements YAML 字段片段；无有效内容时为空。

  示例:
    {{- include "definitions.resourceRequirements" (dict "limits" (dict "cpu" "500m" "memory" "512Mi")) }}
*/ -}}
{{- define "definitions.resourceRequirements" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* _kind（string, 可选）: 由 core.podSpec 写入的内部私有 PodSpec 标记，固定按字面键读取且不参与别名识别，用于收窄资源键范围并忽略 claims。 */ -}}
  {{- $kind := include "base.get" (list . "_kind" (dict "alias" false)) | trim }}

  {{- /* claims（ResourceClaim array, 可选）: string 简写按空格和逗号拆分为 name、request，map 项原样委托；Pod 级调用直接忽略。 */ -}}
  {{- $_claimsRaw := include "base.get" (list . "claims") | trim }}
  {{- if and $_claimsRaw (ne $kind "PodSpec") }}
    {{- $_claims := fromYamlArray $_claimsRaw }}
    {{- if eq (include "base.isFromYamlArrayError" $_claims) "true" }}
      {{- fail "[definitions.resourceRequirements] claims: must be array type" }}
    {{- end }}

    {{- $rendered := list }}
    {{- range $index, $_claim := $_claims }}
      {{- if kindIs "string" $_claim }}
        {{- $_parts := mustCompact (mustRegexSplit $const.SPLIT.SPACE_COMMA (trim $_claim) -1) }}
        {{- if or (eq (len $_parts) 0) (gt (len $_parts) 2) }}
          {{- fail (printf "[definitions.resourceRequirements] claims[%d]: must contain one or two segments, got '%s'" $index $_claim) }}
        {{- end }}
        {{- $_claim = dict "name" (toString (index $_parts 0)) }}
        {{- if ge (len $_parts) 2 }}
          {{- $_ := set $_claim "request" (toString (index $_parts 1)) }}
        {{- end }}

      {{- else if not (kindIs "map" $_claim) }}
        {{- fail (printf "[definitions.resourceRequirements] claims[%d]: must be string or map type, got '%s'" $index (kindOf $_claim)) }}
      {{- end }}

      {{- /* 委托子模板: 上下文恒为 map；返回空或非法 YAML 时剔除该项，由回收结果决定字段是否输出。 */ -}}
      {{- $_claimRendered := include "definitions.resourceClaim" $_claim | fromYaml }}
      {{- if and (ne (include "base.isFromYamlError" $_claimRendered) "true") $_claimRendered }}
        {{- $rendered = mustAppend $rendered $_claimRendered }}
      {{- end }}
    {{- end }}

    {{- if $rendered }}
      {{- include "base.field" (list "claims" $rendered "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* limits（object, 可选）: 恢复辅助模板返回的资源数据，非空时在 limits 位置渲染。 */ -}}
  {{- $_limitsRaw := include "definitions.resourceRequirements.field" (dict "field" "limits" "raw" (include "base.get" (list . "limits")) "kind" $kind) | trim }}
  {{- if $_limitsRaw }}
    {{- $_limits := $_limitsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_limits) "true" }}
      {{- fail "[definitions.resourceRequirements] limits: definitions.resourceRequirements.field returned invalid YAML" }}
    {{- end }}
    {{- if $_limits }}
      {{- include "base.field" (list "limits" $_limits "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* requests（object, 可选）: 恢复辅助模板返回的资源数据，非空时在 requests 位置渲染。 */ -}}
  {{- $_requestsRaw := include "definitions.resourceRequirements.field" (dict "field" "requests" "raw" (include "base.get" (list . "requests")) "kind" $kind) | trim }}
  {{- if $_requestsRaw }}
    {{- $_requests := $_requestsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_requests) "true" }}
      {{- fail "[definitions.resourceRequirements] requests: definitions.resourceRequirements.field returned invalid YAML" }}
    {{- end }}
    {{- if $_requests }}
      {{- include "base.field" (list "requests" $_requests "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}


{{- /*
  处理单个 CPU/Memory 资源字段数据（limits 或 requests）。

  行为:
    - 取值支持原生 map 与位置简写两种形态；简写按 `[cpu] [memory] [ephemeral-storage] ([size] [max])` 位置顺序解析。
    - 先剥离括注得到 hugepages-size 与 hugepages-max，再按空格和逗号拆分外层位置；`""`、`''` 与 `0` 分段视为未设置。
    - 两种形态归一化为同一资源 map 后共用白名单、零值与量值校验，再返回该 map 的 YAML 文本。

  边界:
    - 只处理传入的单个字段数据，不调用 base.field，不输出字段；容器级白名单为 cpu、memory、ephemeral-storage、hugepages-<size> 与形如 <prefix>/<name> 的扩展资源（恰好一个斜杠且两段非空）；Pod 级调用收窄为 cpu、memory、hugepages-<size>；不满足白名单的键静默丢弃。
    - 巨页（hugepages）处理说明: 使用 `cat /proc/meminfo | grep -i huge` 查看宿主机的 Hugepagesize 与 HugePages_Total，按 Hugepagesize 决定 size，按 HugePages_Total 决定 max = size × 页数；校验时统一换算为字节数，值归一化后保留，资源键保持原样。
    - 括注最多一个且必须成对，内含 size 与 max 两项；外层位置超过 3 个、括注数不为 1、括注内容不是 2 项时中断。
    - 简写先由 base.string.normalize 完整解码，因此 YAML 外层引号已被移除；本模板不再按引号剥离任何值，字面 `""` 与 `''` 作为等价占位按位置剔除。
    - 输入既不是 map 也不是字符串简写时由 base.string.normalize 中断；失败消息使用本模板前缀并携带字段路径。
    - 本模板不实现 claims，也不输出 status。

  入参: 上下文 map，恒含以下字段:
    - field (string, 必填) 字段名，limits 或 requests，仅用于失败路径
    - raw   (string, 可选) base.get 返回的原始 YAML 字符串
    - kind  (string, 可选) 调用方标识，PodSpec 表示 Pod 级 resources

  返回值: 资源字段数据 YAML 文本；无有效内容或原始取值为空时返回空字符串。

  示例:
    {{- include "definitions.resourceRequirements.field" (dict "field" "limits" "raw" "500m 512Mi" "kind" "") }}
*/ -}}
{{- define "definitions.resourceRequirements.field" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $factors := dict "Ki" 1024.0 "Mi" 1048576.0 "Gi" 1073741824.0 "Ti" 1099511627776.0 "Pi" 1125899906842624.0 "Ei" 1152921504606846976.0 "k" 1000.0 "M" 1000000.0 "G" 1000000000.0 "T" 1000000000000.0 "P" 1000000000000000.0 "E" 1000000000000000000.0 }}
  {{- $field := .field }}
  {{- $kind := .kind }}
  {{- $_raw := trim .raw }}

  {{- if $_raw }}
    {{- $pairs := dict }}
    {{- $_parsed := $_raw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- /* 位置简写: 先剥离唯一的括注，再按位置拆分；占位与未提供的位置均不产生键。 */ -}}
      {{- $text := include "base.string.normalize" $_raw | trim }}
      {{- $_groups := mustRegexFindAll $const.K8S.RESOURCE.HUGE_PAGES_PAIR $text -1 }}
      {{- if gt (len $_groups) 1 }}
        {{- fail (printf "[definitions.resourceRequirements.field] %s: at most one hugepages group is allowed" $field) }}
      {{- end }}

      {{- $slots := $text }}
      {{- if $_groups }}
        {{- $_group := index $_groups 0 }}
        {{- $slots = mustRegexReplaceAllLiteral $const.K8S.RESOURCE.HUGE_PAGES_PAIR $text "" | trim }}
        {{- $_inner := mustRegexSplit $const.SPLIT.SPACE_COMMA (trimSuffix ")" (trimPrefix "(" $_group)) -1 }}
        {{- if ne (len $_inner) 2 }}
          {{- fail (printf "[definitions.resourceRequirements.field] %s: hugepages group must contain size and max" $field) }}
        {{- end }}
        {{- $_ := set $pairs (printf "hugepages-%s" (index $_inner 0)) (index $_inner 1) }}
      {{- end }}

      {{- /* 字面 "" 与 '' 占位占据位置但不产生键；0 占位保留到统一零值判断阶段剔除。 */ -}}
      {{- $_slots := mustRegexSplit $const.SPLIT.SPACE_COMMA $slots -1 }}
      {{- if gt (len $_slots) 3 }}
        {{- fail (printf "[definitions.resourceRequirements.field] %s: at most three positional segments allowed, got '%d'" $field (len $_slots)) }}
      {{- end }}
      {{- $_names := list "cpu" "memory" "ephemeral-storage" }}
      {{- range $index, $_slot := $_slots }}
        {{- if not (mustHas $_slot (list "\"\"" "''")) }}
          {{- $_ := set $pairs (index $_names $index) $_slot }}
        {{- end }}
      {{- end }}

    {{- else }}
      {{- $pairs = $_parsed }}
    {{- end }}

    {{- /* 白名单筛选、零值剔除、量值校验与归一化: 两种形态共用同一条路径。 */ -}}
    {{- $resources := dict }}
    {{- range $key, $_value := $pairs }}
      {{- $_allowed := has $key (list "cpu" "memory" "ephemeral-storage") }}
      {{- if eq $kind "PodSpec" }}
        {{- $_allowed = has $key (list "cpu" "memory") }}
      {{- end }}
      {{- $isExtended := false }}
      {{- if ne $kind "PodSpec" }}
        {{- $_keyParts := splitList "/" $key }}
        {{- if and (eq (len $_keyParts) 2) (ne (index $_keyParts 0) "") (ne (index $_keyParts 1) "") }}
          {{- $isExtended = true }}
        {{- end }}
      {{- end }}

      {{- if or $_allowed $isExtended (hasPrefix "hugepages-" $key) }}
        {{- $_text := toString $_value | trim }}

        {{- /* 数值或字符串 0 视为未设置，先于其他校验剔除。 */ -}}
        {{- if ne $_text "0" }}
          {{- if eq $key "cpu" }}
            {{- $cpu := include "base.quantity" (list $_text "cpu") }}
            {{- if hasSuffix "m" $cpu }}
              {{- if ne (atoi (trimSuffix "m" $cpu)) 0 }}
                {{- $_ := set $resources "cpu" $cpu }}
              {{- end }}
            {{- else }}
              {{- $cores := atoi $cpu }}
              {{- if ne $cores 0 }}
                {{- $_ := set $resources "cpu" $cores }}
              {{- end }}
            {{- end }}

          {{- else if hasPrefix "hugepages-" $key }}
            {{- $_size := include "base.quantity" (list (trimPrefix "hugepages-" $key) "memory") }}
            {{- $_max := include "base.quantity" (list $_text "memory") }}
            {{- if or (not (mustRegexMatch $const.K8S.QUANTITY_MEMORY $_size)) (not (mustRegexMatch $const.K8S.QUANTITY_MEMORY $_max)) }}
              {{- fail (printf "[definitions.resourceRequirements.field] %s.%s: size and value must be <integer><unit>" $field $key) }}
            {{- end }}

            {{- /* 单位必须相同；换算为字节数后校验 max 更大且为 size 的整数倍，值归一化后输出。 */ -}}
            {{- $_sizeNumber := mustRegexReplaceAll $const.K8S.QUANTITY_MEMORY $_size "$1" }}
            {{- $_sizeUnit := mustRegexReplaceAll $const.K8S.QUANTITY_MEMORY $_size "$2" }}
            {{- $_maxNumber := mustRegexReplaceAll $const.K8S.QUANTITY_MEMORY $_max "$1" }}
            {{- $_maxUnit := mustRegexReplaceAll $const.K8S.QUANTITY_MEMORY $_max "$2" }}
            {{- if ne $_sizeUnit $_maxUnit }}
              {{- fail (printf "[definitions.resourceRequirements.field] %s.%s: size and max must use the same unit" $field $key) }}
            {{- end }}
            {{- $_factor := get $factors $_sizeUnit }}
            {{- $_sizeBytes := mulf (float64 (atoi $_sizeNumber)) $_factor }}
            {{- $_maxBytes := mulf (float64 (atoi $_maxNumber)) $_factor }}
            {{- if le $_sizeBytes 0.0 }}
              {{- fail (printf "[definitions.resourceRequirements.field] %s.%s: size must be greater than 0" $field $key) }}
            {{- end }}
            {{- if le $_maxBytes $_sizeBytes }}
              {{- fail (printf "[definitions.resourceRequirements.field] %s.%s: max must be greater than size" $field $key) }}
            {{- end }}
            {{- $_sizeBytesInt := int64 $_sizeBytes }}
            {{- $_maxBytesInt := int64 $_maxBytes }}
            {{- if ne (mod $_maxBytesInt $_sizeBytesInt) 0 }}
              {{- fail (printf "[definitions.resourceRequirements.field] %s.%s: max must be a multiple of size" $field $key) }}
            {{- end }}
            {{- $_ := set $resources $key $_max }}

          {{- else if eq $key "ephemeral-storage" }}
            {{- $_ := set $resources $key (include "base.quantity" (list $_text "storage")) }}

          {{- else if $isExtended }}
            {{- $_ := set $resources $key (int (include "base.quantity" (list $_value "extended"))) }}

          {{- else }}
            {{- $_ := set $resources $key (include "base.quantity" (list $_text "memory")) }}
          {{- end }}
        {{- end }}
      {{- end }}
    {{- end }}

    {{- if $resources }}
      {{- include "base.map" $resources }}
    {{- end }}
  {{- end }}
{{- end }}
