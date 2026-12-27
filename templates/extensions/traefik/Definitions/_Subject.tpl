{{- /*
  渲染 Subject 字段片段。

  行为 (按 CRD schema 字段顺序):
    - commonName (boolean, 可选): 是否向 subject 添加 organizationalUnit 信息。
    - country (boolean, 可选): 是否向 subject 添加 country 信息。
    - domainComponent (boolean, 可选): 是否向 subject 添加 domainComponent 信息。
    - locality (boolean, 可选): 是否向 subject 添加 locality 信息。
    - organization (boolean, 可选): 是否向 subject 添加 organization 信息。
    - organizationalUnit (boolean, 可选): 是否向 subject 添加 organizationalUnit 信息。
    - province (boolean, 可选): 是否向 subject 添加 province 信息。
    - serialNumber (boolean, 可选): 是否向 subject 添加 serialNumber 信息。

  边界:
    - 只输出 Subject 的字段片段，不输出外层结构；未知字段忽略；无有效字段时输出空字符串。
    - 字段类型、枚举、范围、pattern 与 CEL 约束在渲染前校验，非法时中断渲染。
    - 本模板失败消息使用 [traefik.definitions.subject] 前缀；委托 base.* 时保留其自身前缀。

  入参: Subject map。

  返回值: Subject 的 YAML 字段片段；无有效字段时为空字符串。

  示例:
    {{- include "traefik.definitions.subject" (dict "commonName" true) }}
*/ -}}
{{- define "traefik.definitions.subject" -}}
  {{- /* commonName（boolean, 可选）: 是否向 subject 添加 organizationalUnit 信息。 */ -}}
  {{- $commonName := include "base.scalar.bool" (include "base.get" (list . "commonName") | trim) }}
  {{- if $commonName }}
    {{- include "base.field" (list "commonName" $commonName "base.bool") }}
  {{- end }}

  {{- /* country（boolean, 可选）: 是否向 subject 添加 country 信息。 */ -}}
  {{- $country := include "base.scalar.bool" (include "base.get" (list . "country") | trim) }}
  {{- if $country }}
    {{- include "base.field" (list "country" $country "base.bool") }}
  {{- end }}

  {{- /* domainComponent（boolean, 可选）: 是否向 subject 添加 domainComponent 信息。 */ -}}
  {{- $domainComponent := include "base.scalar.bool" (include "base.get" (list . "domainComponent") | trim) }}
  {{- if $domainComponent }}
    {{- include "base.field" (list "domainComponent" $domainComponent "base.bool") }}
  {{- end }}

  {{- /* locality（boolean, 可选）: 是否向 subject 添加 locality 信息。 */ -}}
  {{- $locality := include "base.scalar.bool" (include "base.get" (list . "locality") | trim) }}
  {{- if $locality }}
    {{- include "base.field" (list "locality" $locality "base.bool") }}
  {{- end }}

  {{- /* organization（boolean, 可选）: 是否向 subject 添加 organization 信息。 */ -}}
  {{- $organization := include "base.scalar.bool" (include "base.get" (list . "organization") | trim) }}
  {{- if $organization }}
    {{- include "base.field" (list "organization" $organization "base.bool") }}
  {{- end }}

  {{- /* organizationalUnit（boolean, 可选）: 是否向 subject 添加 organizationalUnit 信息。 */ -}}
  {{- $organizationalUnit := include "base.scalar.bool" (include "base.get" (list . "organizationalUnit") | trim) }}
  {{- if $organizationalUnit }}
    {{- include "base.field" (list "organizationalUnit" $organizationalUnit "base.bool") }}
  {{- end }}

  {{- /* province（boolean, 可选）: 是否向 subject 添加 province 信息。 */ -}}
  {{- $province := include "base.scalar.bool" (include "base.get" (list . "province") | trim) }}
  {{- if $province }}
    {{- include "base.field" (list "province" $province "base.bool") }}
  {{- end }}

  {{- /* serialNumber（boolean, 可选）: 是否向 subject 添加 serialNumber 信息。 */ -}}
  {{- $serialNumber := include "base.scalar.bool" (include "base.get" (list . "serialNumber") | trim) }}
  {{- if $serialNumber }}
    {{- include "base.field" (list "serialNumber" $serialNumber "base.bool") }}
  {{- end }}
{{- end }}
