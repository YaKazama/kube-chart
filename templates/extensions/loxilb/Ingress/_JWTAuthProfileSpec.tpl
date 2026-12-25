{{- /*
  渲染 JWTAuthProfile spec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - issuer (string, 必填): 精确 iss，trim 后必须匹配 ^https?://。
    - jwksUrl (string, 可选): 签名密钥地址。
    - audiences / algs (string array, 可选): 受众与算法列表，逐项校验为 string。
    - leewaySec / refreshSec (integer, 可选): 非负整数，负数或小数中断。
    - tenantClaim / defaultTenant / userClaim / usernameClaim / modelsClaim / rolesClaim / modelRolePrefix (string, 可选): 身份与角色 claim 配置。
    - modelAuthz (string, 可选): 非空枚举 claims-required、allow-all，大小写不敏感归一化，空值省略。
    - forwardIdentity / authorizationPassthrough (boolean, 可选): 显式 false 仍输出。
    - priorityClass (string, 可选): 非空枚举 standard、critical、sheddable，大小写不敏感归一化，空值省略。

  边界: 只输出 spec 字段片段，不输出 spec 外层键；未知字段忽略；无有效字段时输出空字符串；非法类型、非法枚举或非法 issuer 中断渲染。

  入参: JWTAuthProfile 上下文 map。

  返回值: JWTAuthProfileSpec 的 YAML 字段片段。

  示例:
    {{- include "loxilb.jwtAuthProfileSpec" (dict "issuer" "https://issuer.example.com") }}
*/ -}}
{{- define "loxilb.jwtAuthProfileSpec" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* issuer（string, 必填）: 精确 iss，必须匹配 ^https?://。 */ -}}
  {{- $issuer := include "base.string.normalize" (include "base.get" (list . "issuer" (dict "required" true))) | trim }}
  {{- if not $issuer }}
    {{- fail "[loxilb.jwtAuthProfileSpec] issuer: required field is missing or empty" }}
  {{- end }}
  {{- if not (mustRegexMatch $const.LOXILB.JWT_AUTH_PROFILE.ISSUER $issuer) }}
    {{- fail (printf "[loxilb.jwtAuthProfileSpec] issuer: must start with http:// or https://, got '%s'" $issuer) }}
  {{- end }}
  {{- include "base.field" (list "issuer" $issuer "quote") }}

  {{- /* jwksUrl（string, 可选）: 签名密钥地址。 */ -}}
  {{- $jwksUrl := include "base.string.normalize" (include "base.get" (list . "jwksUrl")) | trim }}
  {{- if $jwksUrl }}
    {{- include "base.field" (list "jwksUrl" $jwksUrl "quote") }}
  {{- end }}

  {{- /* audiences（string array, 可选）: 可接受的 aud 与 azp 值。 */ -}}
  {{- $_audiencesParsed := include "base.get" (list . "audiences") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_audiencesParsed) "true" }}
    {{- fail "[loxilb.jwtAuthProfileSpec] audiences: must be array type" }}
  {{- end }}
  {{- $audiences := list }}
  {{- range $index, $_item := $_audiencesParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[loxilb.jwtAuthProfileSpec] audiences[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_itemTrimmed := trim $_item }}
    {{- if $_itemTrimmed }}
      {{- $audiences = mustAppend $audiences $_itemTrimmed }}
    {{- end }}
  {{- end }}
  {{- if $audiences }}
    {{- include "base.field" (list "audiences" $audiences "base.slice") }}
  {{- end }}

  {{- /* algs（string array, 可选）: 可接受的签名算法。 */ -}}
  {{- $_algsParsed := include "base.get" (list . "algs") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_algsParsed) "true" }}
    {{- fail "[loxilb.jwtAuthProfileSpec] algs: must be array type" }}
  {{- end }}
  {{- $algs := list }}
  {{- range $index, $_item := $_algsParsed }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[loxilb.jwtAuthProfileSpec] algs[%d]: must be string type, got '%s'" $index (kindOf $_item)) }}
    {{- end }}
    {{- $_itemTrimmed := trim $_item }}
    {{- if $_itemTrimmed }}
      {{- $algs = mustAppend $algs $_itemTrimmed }}
    {{- end }}
  {{- end }}
  {{- if $algs }}
    {{- include "base.field" (list "algs" $algs "base.slice") }}
  {{- end }}

  {{- /* leewaySec（integer, 可选）: 时钟偏差，最小 0。 */ -}}
  {{- $_leewaySecRaw := include "base.get" (list . "leewaySec") }}
  {{- if $_leewaySecRaw }}
    {{- $leewaySec := int (include "base.scalar.int" $_leewaySecRaw) }}
    {{- if lt $leewaySec 0 }}
      {{- fail (printf "[loxilb.jwtAuthProfileSpec] leewaySec: must be greater than or equal to 0, got %d" $leewaySec) }}
    {{- end }}
    {{- include "base.field" (list "leewaySec" (include "base.int.range" (list $leewaySec 0)) "base.int") }}
  {{- end }}

  {{- /* refreshSec（integer, 可选）: 密钥刷新周期，最小 0。 */ -}}
  {{- $_refreshSecRaw := include "base.get" (list . "refreshSec") }}
  {{- if $_refreshSecRaw }}
    {{- $refreshSec := int (include "base.scalar.int" $_refreshSecRaw) }}
    {{- if lt $refreshSec 0 }}
      {{- fail (printf "[loxilb.jwtAuthProfileSpec] refreshSec: must be greater than or equal to 0, got %d" $refreshSec) }}
    {{- end }}
    {{- include "base.field" (list "refreshSec" (include "base.int.range" (list $refreshSec 0)) "base.int") }}
  {{- end }}

  {{- /* tenantClaim（string, 可选）: 租户 claim。 */ -}}
  {{- $tenantClaim := include "base.string.normalize" (include "base.get" (list . "tenantClaim")) | trim }}
  {{- if $tenantClaim }}
    {{- include "base.field" (list "tenantClaim" $tenantClaim "quote") }}
  {{- end }}

  {{- /* defaultTenant（string, 可选）: 默认租户。 */ -}}
  {{- $defaultTenant := include "base.string.normalize" (include "base.get" (list . "defaultTenant")) | trim }}
  {{- if $defaultTenant }}
    {{- include "base.field" (list "defaultTenant" $defaultTenant "quote") }}
  {{- end }}

  {{- /* userClaim（string, 可选）: 用户 claim。 */ -}}
  {{- $userClaim := include "base.string.normalize" (include "base.get" (list . "userClaim")) | trim }}
  {{- if $userClaim }}
    {{- include "base.field" (list "userClaim" $userClaim "quote") }}
  {{- end }}

  {{- /* usernameClaim（string, 可选）: 用户名 claim。 */ -}}
  {{- $usernameClaim := include "base.string.normalize" (include "base.get" (list . "usernameClaim")) | trim }}
  {{- if $usernameClaim }}
    {{- include "base.field" (list "usernameClaim" $usernameClaim "quote") }}
  {{- end }}

  {{- /* modelsClaim（string, 可选）: 模型列表 claim。 */ -}}
  {{- $modelsClaim := include "base.string.normalize" (include "base.get" (list . "modelsClaim")) | trim }}
  {{- if $modelsClaim }}
    {{- include "base.field" (list "modelsClaim" $modelsClaim "quote") }}
  {{- end }}

  {{- /* rolesClaim（string, 可选）: 角色 claim。 */ -}}
  {{- $rolesClaim := include "base.string.normalize" (include "base.get" (list . "rolesClaim")) | trim }}
  {{- if $rolesClaim }}
    {{- include "base.field" (list "rolesClaim" $rolesClaim "quote") }}
  {{- end }}

  {{- /* modelRolePrefix（string, 可选）: 模型角色前缀。 */ -}}
  {{- $modelRolePrefix := include "base.string.normalize" (include "base.get" (list . "modelRolePrefix")) | trim }}
  {{- if $modelRolePrefix }}
    {{- include "base.field" (list "modelRolePrefix" $modelRolePrefix "quote") }}
  {{- end }}

  {{- /* modelAuthz（string, 可选）: 无模型列表 token 的行为，枚举 claims-required、allow-all。 */ -}}
  {{- $modelAuthzAllows := list "claims-required" "allow-all" }}
  {{- $modelAuthz := include "base.string.normalize" (include "base.get" (list . "modelAuthz")) | trim }}
  {{- if $modelAuthz }}
    {{- if not (has (lower $modelAuthz) $modelAuthzAllows) }}
      {{- fail (printf "[loxilb.jwtAuthProfileSpec] modelAuthz: must be one of claims-required, allow-all, got '%s'" $modelAuthz) }}
    {{- end }}
    {{- $modelAuthz = include "base.string.enum" (list $modelAuthz $modelAuthzAllows) }}
    {{- include "base.field" (list "modelAuthz" $modelAuthz "base.string" $modelAuthzAllows) }}
  {{- end }}

  {{- /* forwardIdentity（boolean, 可选）: 是否传递身份请求头。 */ -}}
  {{- $forwardIdentity := include "base.scalar.bool" (include "base.get" (list . "forwardIdentity") | trim) }}
  {{- if $forwardIdentity }}
    {{- include "base.field" (list "forwardIdentity" $forwardIdentity "base.bool") }}
  {{- end }}

  {{- /* authorizationPassthrough（boolean, 可选）: 是否保留 Authorization 请求头。 */ -}}
  {{- $authorizationPassthrough := include "base.scalar.bool" (include "base.get" (list . "authorizationPassthrough") | trim) }}
  {{- if $authorizationPassthrough }}
    {{- include "base.field" (list "authorizationPassthrough" $authorizationPassthrough "base.bool") }}
  {{- end }}

  {{- /* priorityClass（string, 可选）: 优先级类别，枚举 standard、critical、sheddable。 */ -}}
  {{- $priorityClassAllows := list "standard" "critical" "sheddable" }}
  {{- $priorityClass := include "base.string.normalize" (include "base.get" (list . "priorityClass")) | trim }}
  {{- if $priorityClass }}
    {{- if not (has (lower $priorityClass) $priorityClassAllows) }}
      {{- fail (printf "[loxilb.jwtAuthProfileSpec] priorityClass: must be one of standard, critical, sheddable, got '%s'" $priorityClass) }}
    {{- end }}
    {{- $priorityClass = include "base.string.enum" (list $priorityClass $priorityClassAllows) }}
    {{- include "base.field" (list "priorityClass" $priorityClass "base.string" $priorityClassAllows) }}
  {{- end }}
{{- end }}
