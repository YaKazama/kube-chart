{{- /*
  渲染 Kubernetes SecurityContext 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - allowPrivilegeEscalation (boolean, 可选): 大小写不敏感归一化为小写布尔值；空值、null、空字符串与仅空白视为未设置并省略，显式 false 也输出。
    - appArmorProfile (AppArmorProfile, 可选): 非空 map 时委托 definitions.appArmorProfile 渲染。
    - capabilities (Capabilities, 可选): 非空 map 时委托 definitions.capabilities 渲染。
    - privileged (boolean, 可选): 同 allowPrivilegeEscalation。
    - procMount (string, 可选): 归一后非空时以 Default、Unmasked 枚举校验并输出。
    - readOnlyRootFilesystem (boolean, 可选): 同 allowPrivilegeEscalation。
    - runAsGroup (integer, 可选): 非空时按非负整数输出，显式 0 有效，负值中断；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - runAsNonRoot (boolean, 可选): 同 allowPrivilegeEscalation。
    - runAsUser (integer, 可选): 同 runAsGroup，非负整数，负值中断。
    - seLinuxOptions (SELinuxOptions, 可选): 非空 map 时委托 definitions.seLinuxOptions 渲染。
    - seccompProfile (SeccompProfile, 可选): 非空 map 时委托 definitions.seccompProfile 渲染。
    - windowsOptions (WindowsSecurityContextOptions, 可选): 非空 map 时委托 definitions.windowsSecurityContextOptions 渲染。

  边界:
    - 只输出当前层字段，不输出 os、父级 securityContext 键、apiVersion 或 kind；无有效内容时输出空内容。
    - os 只作为适用性控制输入：缺省、取不到 name、无法归一化为 string 或不是 linux、windows 时按 linux 处理，比较前统一转小写。
    - runAsNonRoot 同时适用于 linux 与 windows；os=windows 时出现其他字段、按 linux 处理时出现 windowsOptions 均中断。
    - 适用性按键存在性判定：null 视为不存在，空 map、空 array、空字符串与 0 视为存在；校验先于任何字段输出完成。
    - 标量取值统一 trim；boolean 字段按 YAML 标量语义归一化为小写布尔值，结果非空时输出，缺失、null、空字符串与仅空白视为未设置并省略；integer 字段显式 0 有效，空值不按 0 处理。
    - procMount 官方类型为 string，枚举为 Default、Unmasked；boolean、数字等非 string 输入中断。
    - 本模板自身产生的失败消息使用 [definitions.securityContext] 前缀并携带字段名；委托 base.* 与子模板时保留其自身前缀。
    - base.get 默认开启别名识别，因此各字段同级 <字段>Alias 隐式生效；除 os 与上述字段及其同级别名以外的入参字段静默忽略。
    - 委托的 definitions.capabilities 由同一 Definitions 层实现，本模板只按名称调用，不创建其 define。

  入参: 上下文 map，由 definitions.container 传入 securityContext 副本并注入同源 os，可包含以下字段:
    - os                          (PodOS, 可选)                        仅用于适用性判定，不参与输出
    - allowPrivilegeEscalation    (boolean, 可选)
    - appArmorProfile             (AppArmorProfile, 可选)
    - capabilities                (Capabilities, 可选)
    - privileged                  (boolean, 可选)
    - procMount                   (string, 可选)
    - readOnlyRootFilesystem      (boolean, 可选)
    - runAsGroup                  (integer, 可选)
    - runAsNonRoot                (boolean, 可选)
    - runAsUser                   (integer, 可选)
    - seLinuxOptions              (SELinuxOptions, 可选)
    - seccompProfile              (SeccompProfile, 可选)
    - windowsOptions              (WindowsSecurityContextOptions, 可选)

  返回值: 可嵌入 securityContext 下的 SecurityContext YAML 字段片段；无有效内容时为空内容。

  示例:
    {{- include "definitions.securityContext" (dict "os" (dict "name" "linux") "privileged" false) }}
*/ -}}
{{- define "definitions.securityContext" -}}

  {{- /* os（PodOS, 可选）: 只读取 os.name，去引号并转小写；等于 windows 时为 windows，其余全部按 linux 处理。 */ -}}
  {{- $os := "linux" }}
  {{- $_osNameRaw := include "base.get" (list . "os.name") | trim }}
  {{- if $_osNameRaw }}
    {{- if eq "windows" (lower (include "base.string.normalize" $_osNameRaw | trim)) }}
      {{- $os = "windows" }}
    {{- end }}
  {{- end }}

  {{- /* 适用性前置校验: 按 os 选出禁止字段，规范键或同级别名非 null 即中断，全部校验先于字段输出完成。 */ -}}
  {{- $linuxOnlyFields := list "allowPrivilegeEscalation" "appArmorProfile" "capabilities" "privileged" "procMount" "readOnlyRootFilesystem" "runAsGroup" "runAsUser" "seLinuxOptions" "seccompProfile" }}
  {{- $forbiddenFields := ternary $linuxOnlyFields (list "windowsOptions") (eq $os "windows") }}
  {{- range $_field := $forbiddenFields }}
    {{- $_aliasKey := printf "%sAlias" $_field }}
    {{- if or (and (hasKey $ $_field) (ne (kindOf (get $ $_field)) "invalid")) (and (hasKey $ $_aliasKey) (ne (kindOf (get $ $_aliasKey)) "invalid")) }}
      {{- fail (printf "[definitions.securityContext] %s: cannot be set when os is %s" $_field $os) }}
    {{- end }}
  {{- end }}

  {{- /* allowPrivilegeEscalation（boolean, 可选）: 大小写不敏感归一化为小写布尔值，空值跳过，非空时以布尔输出，显式 false 也输出。 */ -}}
  {{- $allowPrivilegeEscalation := include "base.scalar.bool" (include "base.get" (list . "allowPrivilegeEscalation") | trim) }}
  {{- if $allowPrivilegeEscalation }}
    {{- include "base.field" (list "allowPrivilegeEscalation" $allowPrivilegeEscalation "base.bool") }}
  {{- end }}

  {{- /* appArmorProfile（AppArmorProfile, 可选）: 恢复结构字段数据，非空时在 appArmorProfile 位置渲染。 */ -}}
  {{- $_appArmorProfileRaw := include "definitions.securityContext.struct" (dict "key" "appArmorProfile" "define" "definitions.appArmorProfile" "raw" (include "base.get" (list . "appArmorProfile"))) | trim }}
  {{- if $_appArmorProfileRaw }}
    {{- $_appArmorProfile := $_appArmorProfileRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_appArmorProfile) "true" }}
      {{- fail "[definitions.securityContext] appArmorProfile: definitions.securityContext.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_appArmorProfile }}
      {{- include "base.field" (list "appArmorProfile" $_appArmorProfile "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* capabilities（Capabilities, 可选）: 恢复结构字段数据，非空时在 capabilities 位置渲染。 */ -}}
  {{- $_capabilitiesRaw := include "definitions.securityContext.struct" (dict "key" "capabilities" "define" "definitions.capabilities" "raw" (include "base.get" (list . "capabilities"))) | trim }}
  {{- if $_capabilitiesRaw }}
    {{- $_capabilities := $_capabilitiesRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_capabilities) "true" }}
      {{- fail "[definitions.securityContext] capabilities: definitions.securityContext.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_capabilities }}
      {{- include "base.field" (list "capabilities" $_capabilities "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* privileged（boolean, 可选）: 同 allowPrivilegeEscalation。 */ -}}
  {{- $privileged := include "base.scalar.bool" (include "base.get" (list . "privileged") | trim) }}
  {{- if $privileged }}
    {{- include "base.field" (list "privileged" $privileged "base.bool") }}
  {{- end }}

  {{- /* procMount（string, 可选）: 归一后非空时大小写不敏感匹配 Default、Unmasked 并输出官方值。 */ -}}
  {{- $procMount := include "base.string.normalize" (include "base.get" (list . "procMount")) | trim }}
  {{- if $procMount }}
    {{- $allows := list "Default" "Unmasked" }}
    {{- $procMount = include "base.string.enum" (list $procMount $allows) }}
    {{- include "base.field" (list "procMount" $procMount "base.string" $allows) }}
  {{- end }}

  {{- /* readOnlyRootFilesystem（boolean, 可选）: 同 allowPrivilegeEscalation。 */ -}}
  {{- $readOnlyRootFilesystem := include "base.scalar.bool" (include "base.get" (list . "readOnlyRootFilesystem") | trim) }}
  {{- if $readOnlyRootFilesystem }}
    {{- include "base.field" (list "readOnlyRootFilesystem" $readOnlyRootFilesystem "base.bool") }}
  {{- end }}

  {{- /* runAsGroup（integer, 可选）: 缺失或 null 时不输出，显式空字符串与仅空白字符串中断；按 YAML 标量语义归一化后交 base.int.positive，显式 0 有效，负值中断。 */ -}}
  {{- $_runAsGroupRaw := include "base.get" (list . "runAsGroup" (dict "allowEmpty" false)) | trim }}
  {{- $_runAsGroupText := include "base.scalar.int" (list $_runAsGroupRaw true) }}
  {{- if $_runAsGroupText }}
    {{- $_runAsGroupValue := include "base.int.positive" $_runAsGroupText }}
    {{- include "base.field" (list "runAsGroup" $_runAsGroupValue "base.int") }}
  {{- end }}

  {{- /* runAsNonRoot（boolean, 可选）: 同 allowPrivilegeEscalation；linux 与 windows 均适用。 */ -}}
  {{- $runAsNonRoot := include "base.scalar.bool" (include "base.get" (list . "runAsNonRoot") | trim) }}
  {{- if $runAsNonRoot }}
    {{- include "base.field" (list "runAsNonRoot" $runAsNonRoot "base.bool") }}
  {{- end }}

  {{- /* runAsUser（integer, 可选）: 同 runAsGroup，非负整数，负值中断。 */ -}}
  {{- $_runAsUserRaw := include "base.get" (list . "runAsUser" (dict "allowEmpty" false)) | trim }}
  {{- $_runAsUserText := include "base.scalar.int" (list $_runAsUserRaw true) }}
  {{- if $_runAsUserText }}
    {{- $_runAsUserValue := include "base.int.positive" $_runAsUserText }}
    {{- include "base.field" (list "runAsUser" $_runAsUserValue "base.int") }}
  {{- end }}

  {{- /* seLinuxOptions（SELinuxOptions, 可选）: 恢复结构字段数据，非空时在 seLinuxOptions 位置渲染。 */ -}}
  {{- $_seLinuxOptionsRaw := include "definitions.securityContext.struct" (dict "key" "seLinuxOptions" "define" "definitions.seLinuxOptions" "raw" (include "base.get" (list . "seLinuxOptions"))) | trim }}
  {{- if $_seLinuxOptionsRaw }}
    {{- $_seLinuxOptions := $_seLinuxOptionsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_seLinuxOptions) "true" }}
      {{- fail "[definitions.securityContext] seLinuxOptions: definitions.securityContext.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_seLinuxOptions }}
      {{- include "base.field" (list "seLinuxOptions" $_seLinuxOptions "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* seccompProfile（SeccompProfile, 可选）: 恢复结构字段数据，非空时在 seccompProfile 位置渲染。 */ -}}
  {{- $_seccompProfileRaw := include "definitions.securityContext.struct" (dict "key" "seccompProfile" "define" "definitions.seccompProfile" "raw" (include "base.get" (list . "seccompProfile"))) | trim }}
  {{- if $_seccompProfileRaw }}
    {{- $_seccompProfile := $_seccompProfileRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_seccompProfile) "true" }}
      {{- fail "[definitions.securityContext] seccompProfile: definitions.securityContext.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_seccompProfile }}
      {{- include "base.field" (list "seccompProfile" $_seccompProfile "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* windowsOptions（WindowsSecurityContextOptions, 可选）: 恢复结构字段数据，非空时在 windowsOptions 位置渲染。 */ -}}
  {{- $_windowsOptionsRaw := include "definitions.securityContext.struct" (dict "key" "windowsOptions" "define" "definitions.windowsSecurityContextOptions" "raw" (include "base.get" (list . "windowsOptions"))) | trim }}
  {{- if $_windowsOptionsRaw }}
    {{- $_windowsOptions := $_windowsOptionsRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_windowsOptions) "true" }}
      {{- fail "[definitions.securityContext] windowsOptions: definitions.securityContext.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_windowsOptions }}
      {{- include "base.field" (list "windowsOptions" $_windowsOptions "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}


{{- /*
  处理单个委托结构字段数据。

  行为:
    - 委托 base.structField 完成原始输出解析、空 map 跳过、子模板委托与非空数据判定；固定 owner 为 definitions.securityContext，类型错误文案使用缺省 must be map type，并原样转发 key、define、raw。
    - 返回数据非空时返回其 YAML 文本。

  边界:
    - 只处理单个字段数据，不调用 base.field，不输出字段，不负责取值、别名识别与 os 适用性判定。
    - 失败消息来自 base.structField，使用 [definitions.securityContext] 前缀并携带字段名，子模板失败消息保留其自身前缀。

  入参: 上下文 map，恒含以下字段:
    - key    (string, 必填) 字段名
    - define (string, 必填) 子模板名
    - raw    (string, 可选) base.get 返回的原始 YAML 字符串

  返回值: 结构字段数据 YAML 文本；无有效内容时为空字符串。

  示例:
    {{- include "definitions.securityContext.struct" (dict "key" "seLinuxOptions" "define" "definitions.seLinuxOptions" "raw" (include "base.get" (list . "seLinuxOptions"))) }}
*/ -}}
{{- define "definitions.securityContext.struct" -}}
  {{- $_rendered := include "base.structField" (dict "owner" "definitions.securityContext" "key" .key "define" .define "raw" .raw) | fromYaml }}
  {{- if $_rendered }}
    {{- include "base.map" $_rendered }}
  {{- end }}
{{- end }}
