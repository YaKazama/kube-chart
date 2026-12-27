{{- /*
  渲染 TraefikServiceSpec 字段片段。

  行为 (按 CRD schema 字段顺序):
    - failover (Failover, 可选): failover 服务配置。
    - highestRandomWeight (HighestRandomWeight, 可选): highestRandomWeight（最高随机权重）服务配置。
    - mirroring (Mirroring, 可选): mirroring 服务配置。
    - weighted (Weighted, 可选): 加权轮询（Weighted Round Robin）配置。

  边界:
    - 只输出 TraefikService 的 Spec 字段片段，不输出 apiVersion、kind、metadata 与 status；未知字段忽略。
    - 互斥分支必须恰好设置一个：failover、highestRandomWeight、mirroring、weighted。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.http.traefikServiceSpec] 前缀；委托 base.* 或 traefik.definitions.* 时保留其自身前缀。

  入参: TraefikServiceSpec 的字段上下文 map（不包含 spec 外层键）。

  返回值: TraefikServiceSpec 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.http.traefikServiceSpec" (dict "failover" (dict "errors" (dict "maxRequestBodyBytes" 1) "fallback" (dict "name" "example") "service" (dict "name" "example"))) }}
*/ -}}
{{- define "traefik.http.traefikServiceSpec" -}}
  {{- $present := 0 }}
  {{- $_failoverRaw := include "base.get" (list . "failover") | trim }}
  {{- if $_failoverRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_highestRandomWeightRaw := include "base.get" (list . "highestRandomWeight") | trim }}
  {{- if $_highestRandomWeightRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_mirroringRaw := include "base.get" (list . "mirroring") | trim }}
  {{- if $_mirroringRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- $_weightedRaw := include "base.get" (list . "weighted") | trim }}
  {{- if $_weightedRaw }}
    {{- $present = add1 $present }}
  {{- end }}
  {{- if ne (int $present) 1 }}
    {{- fail (printf "[traefik.http.traefikServiceSpec] spec: exactly one of the branches must be set, got '%d'" $present) }}
  {{- end }}

  {{- /* failover（Failover, 可选）: failover 服务配置。 */ -}}
  {{- if $_failoverRaw }}
    {{- $_failoverParsed := $_failoverRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_failoverParsed) "true" }}
      {{- fail "[traefik.http.traefikServiceSpec] failover: must be object type" }}
    {{- end }}
    {{- $_failoverRendered := include "traefik.definitions.failover" $_failoverParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_failoverRendered) "true" }}
      {{- fail "[traefik.http.traefikServiceSpec] failover: traefik.definitions.failover returned invalid YAML" }}
    {{- end }}
    {{- if $_failoverRendered }}
      {{- include "base.field" (list "failover" $_failoverRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* highestRandomWeight（HighestRandomWeight, 可选）: highestRandomWeight（最高随机权重）服务配置。 */ -}}
  {{- if $_highestRandomWeightRaw }}
    {{- $_highestRandomWeightParsed := $_highestRandomWeightRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_highestRandomWeightParsed) "true" }}
      {{- fail "[traefik.http.traefikServiceSpec] highestRandomWeight: must be object type" }}
    {{- end }}
    {{- $_highestRandomWeightRendered := include "traefik.definitions.highestRandomWeight" $_highestRandomWeightParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_highestRandomWeightRendered) "true" }}
      {{- fail "[traefik.http.traefikServiceSpec] highestRandomWeight: traefik.definitions.highestRandomWeight returned invalid YAML" }}
    {{- end }}
    {{- if $_highestRandomWeightRendered }}
      {{- include "base.field" (list "highestRandomWeight" $_highestRandomWeightRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* mirroring（Mirroring, 可选）: mirroring 服务配置。 */ -}}
  {{- if $_mirroringRaw }}
    {{- $_mirroringParsed := $_mirroringRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_mirroringParsed) "true" }}
      {{- fail "[traefik.http.traefikServiceSpec] mirroring: must be object type" }}
    {{- end }}
    {{- $_mirroringRendered := include "traefik.definitions.mirroring" $_mirroringParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_mirroringRendered) "true" }}
      {{- fail "[traefik.http.traefikServiceSpec] mirroring: traefik.definitions.mirroring returned invalid YAML" }}
    {{- end }}
    {{- if $_mirroringRendered }}
      {{- include "base.field" (list "mirroring" $_mirroringRendered "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* weighted（Weighted, 可选）: 加权轮询（Weighted Round Robin）配置。 */ -}}
  {{- if $_weightedRaw }}
    {{- $_weightedParsed := $_weightedRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_weightedParsed) "true" }}
      {{- fail "[traefik.http.traefikServiceSpec] weighted: must be object type" }}
    {{- end }}
    {{- $_weightedRendered := include "traefik.definitions.weighted" $_weightedParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_weightedRendered) "true" }}
      {{- fail "[traefik.http.traefikServiceSpec] weighted: traefik.definitions.weighted returned invalid YAML" }}
    {{- end }}
    {{- if $_weightedRendered }}
      {{- include "base.field" (list "weighted" $_weightedRendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
