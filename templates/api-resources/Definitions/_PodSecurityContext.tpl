{{- /*
  渲染 Kubernetes PodSecurityContext 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - appArmorProfile (AppArmorProfile, 可选): 非空 map 时委托 definitions.appArmorProfile 渲染。
    - fsGroup (integer, 可选): 非空时按非负整数输出，显式 0 有效，负值中断；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - fsGroupChangePolicy (string, 可选): 非空时以 Always、OnRootMismatch 枚举校验后输出。
    - runAsGroup (integer, 可选): 同 fsGroup。
    - runAsNonRoot (boolean, 可选): 大小写不敏感归一化为小写布尔值；空值、null、空字符串与仅空白视为未设置并省略，显式 false 也输出。
    - runAsUser (integer, 可选): 同 fsGroup。
    - seLinuxChangePolicy (string, 可选): 非空时以 MountOption、Recursive 枚举校验后输出。
    - seLinuxOptions (SELinuxOptions, 可选): 非空 map 时委托 definitions.seLinuxOptions 渲染。
    - seccompProfile (SeccompProfile, 可选): 非空 map 时委托 definitions.seccompProfile 渲染。
    - supplementalGroups (integer array, 可选): 去空、去重后非空时输出，0 有效；元素经 base.slice.cleanup 的 number 模式转换并按整数正则校验，整数字符串可用，小数浮点与非整数文本中断。
    - supplementalGroupsPolicy (string, 可选): 非空时以 Merge、Strict 枚举校验后输出。
    - sysctls (Sysctl array, 可选): 逐条清洗、去重后委托 definitions.sysctl 并回收非空结果。
    - windowsOptions (WindowsSecurityContextOptions, 可选): 非空 map 时委托 definitions.windowsSecurityContextOptions 渲染。

  边界:
    - 只输出当前层字段，不输出 os、父级 securityContext 键、apiVersion 或 kind；无有效内容时输出空内容。
    - os 只作为适用性控制输入：缺省、取不到 name、无法归一化为 string 或不是 linux、windows 时按 linux 处理，比较前统一转小写。
    - runAsNonRoot 同时适用于 linux 与 windows；os=windows 时出现其他字段、按 linux 处理时出现 windowsOptions 均中断。
    - 适用性按键存在性判定：null 视为不存在，空 map、空 array、空字符串与 0 视为存在；校验先于任何字段输出完成。
    - 本模板自身产生的失败消息使用 [definitions.podSecurityContext] 前缀并携带字段名；委托 base.* 与子模板时保留其自身前缀。
    - base.get 默认开启别名识别，因此各字段同级 <字段>Alias 隐式生效；除 os 与上层字段及其同级别名以外的入参字段静默忽略。
    - sysctls 元素逐条经 base.get 读取 name 与 value，同级 nameAlias、valueAlias 生效；空值条目在委托前移除。
    - 委托的 5 个子模板由后续 change 实现，本模板只按名称调用，不创建其 define。

  入参: 上下文 map，由 core.podSpec 传入 securityContext 副本并注入同源 os，可包含以下字段:
    - os                          (PodOS, 可选)                        仅用于适用性判定，不参与输出
    - appArmorProfile             (AppArmorProfile, 可选)
    - fsGroup                     (integer, 可选)
    - fsGroupChangePolicy         (string, 可选)
    - runAsGroup                  (integer, 可选)
    - runAsNonRoot                (boolean, 可选)
    - runAsUser                   (integer, 可选)
    - seLinuxChangePolicy         (string, 可选)
    - seLinuxOptions              (SELinuxOptions, 可选)
    - seccompProfile              (SeccompProfile, 可选)
    - supplementalGroups          (integer array, 可选)
    - supplementalGroupsPolicy    (string, 可选)
    - sysctls                     (Sysctl array, 可选)
    - windowsOptions              (WindowsSecurityContextOptions, 可选)

  返回值: 可嵌入 securityContext 下的 PodSecurityContext YAML 字段片段；无有效内容时为空内容。

  示例:
    {{- include "definitions.podSecurityContext" (dict "os" (dict "name" "linux") "fsGroup" 1000) }}
*/ -}}
{{- define "definitions.podSecurityContext" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* os（PodOS, 可选）: 只读取 os.name，去引号并转小写；等于 windows 时为 windows，其余全部按 linux 处理。 */ -}}
  {{- $os := "linux" }}
  {{- $_osNameRaw := include "base.get" (list . "os.name") | trim }}
  {{- if $_osNameRaw }}
    {{- if eq "windows" (lower (include "base.string.normalize" $_osNameRaw | trim)) }}
      {{- $os = "windows" }}
    {{- end }}
  {{- end }}

  {{- /* 适用性前置校验: 按 os 选出禁止字段，规范键或同级别名非 null 即中断，全部校验先于字段输出完成。 */ -}}
  {{- $linuxOnlyFields := list "appArmorProfile" "fsGroup" "fsGroupChangePolicy" "runAsGroup" "runAsUser" "seLinuxChangePolicy" "seLinuxOptions" "seccompProfile" "supplementalGroups" "supplementalGroupsPolicy" "sysctls" }}
  {{- $forbiddenFields := ternary $linuxOnlyFields (list "windowsOptions") (eq $os "windows") }}
  {{- range $_field := $forbiddenFields }}
    {{- $_aliasKey := printf "%sAlias" $_field }}
    {{- if or (and (hasKey $ $_field) (ne (kindOf (get $ $_field)) "invalid")) (and (hasKey $ $_aliasKey) (ne (kindOf (get $ $_aliasKey)) "invalid")) }}
      {{- fail (printf "[definitions.podSecurityContext] %s: cannot be set when os is %s" $_field $os) }}
    {{- end }}
  {{- end }}

  {{- /* appArmorProfile（AppArmorProfile, 可选）: 恢复结构字段数据，非空时在 appArmorProfile 位置渲染。 */ -}}
  {{- $_appArmorProfileRaw := include "definitions.podSecurityContext.struct" (dict "key" "appArmorProfile" "define" "definitions.appArmorProfile" "raw" (include "base.get" (list . "appArmorProfile"))) | trim }}
  {{- if $_appArmorProfileRaw }}
    {{- $_appArmorProfile := $_appArmorProfileRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_appArmorProfile) "true" }}
      {{- fail "[definitions.podSecurityContext] appArmorProfile: definitions.podSecurityContext.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_appArmorProfile }}
      {{- include "base.field" (list "appArmorProfile" $_appArmorProfile "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* fsGroup（integer, 可选）: 缺失或 null 时不输出，显式空字符串与仅空白字符串中断；按 YAML 标量语义归一化后交 base.int.positive，显式 0 有效，负值中断。 */ -}}
  {{- $_fsGroupRaw := include "base.get" (list . "fsGroup" (dict "allowEmpty" false)) | trim }}
  {{- $_fsGroupText := include "base.scalar.int" (list $_fsGroupRaw true) }}
  {{- if $_fsGroupText }}
    {{- $_fsGroupValue := include "base.int.positive" $_fsGroupText }}
    {{- include "base.field" (list "fsGroup" $_fsGroupValue "base.int") }}
  {{- end }}

  {{- /* fsGroupChangePolicy（string, 可选）: 归一后非空时大小写不敏感匹配 Always、OnRootMismatch 并输出官方值。 */ -}}
  {{- $fsGroupChangePolicy := include "base.string.normalize" (include "base.get" (list . "fsGroupChangePolicy")) | trim }}
  {{- if $fsGroupChangePolicy }}
    {{- $allows := list "Always" "OnRootMismatch" }}
    {{- $fsGroupChangePolicy = include "base.string.enum" (list $fsGroupChangePolicy $allows) }}
    {{- include "base.field" (list "fsGroupChangePolicy" $fsGroupChangePolicy "base.string" $allows) }}
  {{- end }}

  {{- /* runAsGroup（integer, 可选）: 同 fsGroup。 */ -}}
  {{- $_runAsGroupRaw := include "base.get" (list . "runAsGroup" (dict "allowEmpty" false)) | trim }}
  {{- $_runAsGroupText := include "base.scalar.int" (list $_runAsGroupRaw true) }}
  {{- if $_runAsGroupText }}
    {{- $_runAsGroupValue := include "base.int.positive" $_runAsGroupText }}
    {{- include "base.field" (list "runAsGroup" $_runAsGroupValue "base.int") }}
  {{- end }}

  {{- /* runAsNonRoot（boolean, 可选）: 大小写不敏感归一化为小写布尔值，空值跳过，非空时以布尔输出，显式 false 也输出。 */ -}}
  {{- $runAsNonRoot := include "base.scalar.bool" (include "base.get" (list . "runAsNonRoot") | trim) }}
  {{- if $runAsNonRoot }}
    {{- include "base.field" (list "runAsNonRoot" $runAsNonRoot "base.bool") }}
  {{- end }}

  {{- /* runAsUser（integer, 可选）: 同 fsGroup。 */ -}}
  {{- $_runAsUserRaw := include "base.get" (list . "runAsUser" (dict "allowEmpty" false)) | trim }}
  {{- $_runAsUserText := include "base.scalar.int" (list $_runAsUserRaw true) }}
  {{- if $_runAsUserText }}
    {{- $_runAsUserValue := include "base.int.positive" $_runAsUserText }}
    {{- include "base.field" (list "runAsUser" $_runAsUserValue "base.int") }}
  {{- end }}

  {{- /* seLinuxChangePolicy（string, 可选）: 归一后非空时大小写不敏感匹配 MountOption、Recursive 并输出官方值。 */ -}}
  {{- $seLinuxChangePolicy := include "base.string.normalize" (include "base.get" (list . "seLinuxChangePolicy")) | trim }}
  {{- if $seLinuxChangePolicy }}
    {{- $allows := list "MountOption" "Recursive" }}
    {{- $seLinuxChangePolicy = include "base.string.enum" (list $seLinuxChangePolicy $allows) }}
    {{- include "base.field" (list "seLinuxChangePolicy" $seLinuxChangePolicy "base.string" $allows) }}
  {{- end }}

  {{- /* seLinuxOptions（SELinuxOptions, 可选）: 恢复结构字段数据，非空时在 seLinuxOptions 位置渲染。 */ -}}
  {{- $_seLinuxOptionsRaw := include "definitions.podSecurityContext.struct" (dict "key" "seLinuxOptions" "define" "definitions.seLinuxOptions" "raw" (include "base.get" (list . "seLinuxOptions"))) | trim }}
  {{- if $_seLinuxOptionsRaw }}
    {{- $_seLinuxOptions := $_seLinuxOptionsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_seLinuxOptions) "true" }}
      {{- fail "[definitions.podSecurityContext] seLinuxOptions: definitions.podSecurityContext.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_seLinuxOptions }}
      {{- include "base.field" (list "seLinuxOptions" $_seLinuxOptions "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* seccompProfile（SeccompProfile, 可选）: 恢复结构字段数据，非空时在 seccompProfile 位置渲染。 */ -}}
  {{- $_seccompProfileRaw := include "definitions.podSecurityContext.struct" (dict "key" "seccompProfile" "define" "definitions.seccompProfile" "raw" (include "base.get" (list . "seccompProfile"))) | trim }}
  {{- if $_seccompProfileRaw }}
    {{- $_seccompProfile := $_seccompProfileRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_seccompProfile) "true" }}
      {{- fail "[definitions.podSecurityContext] seccompProfile: definitions.podSecurityContext.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_seccompProfile }}
      {{- include "base.field" (list "seccompProfile" $_seccompProfile "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* supplementalGroups（integer array, 可选）: 先移除 null、空白字符串与嵌套数组，再委托 base.slice.cleanup 的 number 模式完成整数转换、类型校验与去重，保留显式 0。 */ -}}
  {{- $supplementalGroups := list }}
  {{- $_supplementalGroupsRaw := include "base.get" (list . "supplementalGroups") | trim }}
  {{- if $_supplementalGroupsRaw }}
    {{- $_supplementalGroups := fromYamlArray $_supplementalGroupsRaw }}
    {{- if eq (include "base.isFromYamlArrayError" $_supplementalGroups) "true" }}
      {{- fail "[definitions.podSecurityContext] supplementalGroups: must be array type" }}
    {{- end }}
    {{- $items := list }}
    {{- range $_item := $_supplementalGroups }}
      {{- if or (kindIs "invalid" $_item) (and (kindIs "string" $_item) (eq (trim $_item) "")) }}
        {{- continue }}
      {{- end }}
      {{- if kindIs "slice" $_item }}
        {{- fail (printf "[definitions.podSecurityContext] supplementalGroups: item '%v' must be an integer" $_item) }}
      {{- end }}
      {{- $items = mustAppend $items $_item }}
    {{- end }}
    {{- $supplementalGroups = include "base.slice.cleanup" (list $items $const.SPLIT.COMMA $const.TYPES.INT "" "" false "number") | fromYamlArray }}
  {{- end }}
  {{- if $supplementalGroups }}
    {{- include "base.field" (list "supplementalGroups" $supplementalGroups "base.slice") }}
  {{- end }}

  {{- /* supplementalGroupsPolicy（string, 可选）: 归一后非空时大小写不敏感匹配 Merge、Strict 并输出官方值。 */ -}}
  {{- $supplementalGroupsPolicy := include "base.string.normalize" (include "base.get" (list . "supplementalGroupsPolicy")) | trim }}
  {{- if $supplementalGroupsPolicy }}
    {{- $allows := list "Merge" "Strict" }}
    {{- $supplementalGroupsPolicy = include "base.string.enum" (list $supplementalGroupsPolicy $allows) }}
    {{- include "base.field" (list "supplementalGroupsPolicy" $supplementalGroupsPolicy "base.string" $allows) }}
  {{- end }}

  {{- /* sysctls（Sysctl array, 可选）: 逐条只取 name 与 value 并归一为 string，去空去重后委托 definitions.sysctl。 */ -}}
  {{- $_sysctlsRaw := include "base.get" (list . "sysctls") | trim }}
  {{- if $_sysctlsRaw }}
    {{- $_sysctls := fromYamlArray $_sysctlsRaw }}
    {{- if eq (include "base.isFromYamlArrayError" $_sysctls) "true" }}
      {{- fail "[definitions.podSecurityContext] sysctls: must be array type" }}
    {{- end }}

    {{- $sysctls := list }}
    {{- range $index, $_item := $_sysctls }}
      {{- if not (kindIs "map" $_item) }}
        {{- fail (printf "[definitions.podSecurityContext] sysctls[%d]: must be map type, got '%s'" $index (kindOf $_item)) }}
      {{- end }}

      {{- $sysctl := dict }}
      {{- range $_name := list "name" "value" }}
        {{- $_value := include "base.string.normalize" (include "base.get" (list $_item $_name (dict "type" "toString"))) | trim }}
        {{- $_ := set $sysctl $_name $_value }}
      {{- end }}

      {{- /* name 与 value 均非空才保留；投影后的条目按完整内容去重，同名不同值因 value 不同而保留。 */ -}}
      {{- if and $sysctl.name $sysctl.value }}
        {{- $sysctls = mustAppend $sysctls $sysctl }}
      {{- end }}
    {{- end }}
    {{- $sysctls = mustUniq $sysctls }}

    {{- $sysctlsRendered := list }}
    {{- range $_item := $sysctls }}
      {{- $_rendered := include "definitions.sysctl" $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[definitions.podSecurityContext] sysctls: definitions.sysctl returned invalid YAML" }}
      {{- end }}
      {{- if $_rendered }}
        {{- $sysctlsRendered = mustAppend $sysctlsRendered $_rendered }}
      {{- end }}
    {{- end }}

    {{- if $sysctlsRendered }}
      {{- include "base.field" (list "sysctls" $sysctlsRendered "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* windowsOptions（WindowsSecurityContextOptions, 可选）: 恢复结构字段数据，非空时在 windowsOptions 位置渲染。 */ -}}
  {{- $_windowsOptionsRaw := include "definitions.podSecurityContext.struct" (dict "key" "windowsOptions" "define" "definitions.windowsSecurityContextOptions" "raw" (include "base.get" (list . "windowsOptions"))) | trim }}
  {{- if $_windowsOptionsRaw }}
    {{- $_windowsOptions := $_windowsOptionsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_windowsOptions) "true" }}
      {{- fail "[definitions.podSecurityContext] windowsOptions: definitions.podSecurityContext.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_windowsOptions }}
      {{- include "base.field" (list "windowsOptions" $_windowsOptions "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}


{{- /*
  处理单个委托结构字段数据。

  行为:
    - 委托 base.structField 完成原始输出解析、空 map 跳过、子模板委托与非空数据判定；固定 owner 为 definitions.podSecurityContext，类型错误文案使用缺省 must be map type，并原样转发 key、define、raw。
    - 返回数据非空时返回其 YAML 文本。

  边界:
    - 只处理单个字段数据，不调用 base.field，不输出字段，不负责取值、别名识别与 os 适用性判定。
    - 失败消息来自 base.structField，使用 [definitions.podSecurityContext] 前缀并携带字段名，子模板失败消息保留其自身前缀。

  入参: 上下文 map，恒含以下字段:
    - key    (string, 必填) 字段名
    - define (string, 必填) 子模板名
    - raw    (string, 可选) base.get 返回的原始 YAML 字符串

  返回值: 结构字段数据 YAML 文本；无有效内容时为空字符串。

  示例:
    {{- include "definitions.podSecurityContext.struct" (dict "key" "seLinuxOptions" "define" "definitions.seLinuxOptions" "raw" (include "base.get" (list . "seLinuxOptions"))) }}
*/ -}}
{{- define "definitions.podSecurityContext.struct" -}}
  {{- $_rendered := include "base.structField" (dict "owner" "definitions.podSecurityContext" "key" .key "define" .define "raw" .raw) | fromYaml }}
  {{- if $_rendered }}
    {{- include "base.map" $_rendered }}
  {{- end }}
{{- end }}
