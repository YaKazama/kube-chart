{{- /*
  渲染 gateway.networking.k8s.io/v1 的 GatewaySpecAddress 字段片段。

  行为 (按 API 字段顺序):
    - type (AddressType，可选): 接受 IPAddress、Hostname、NamedAddress（大小写不敏感并归一化为官方拼写）或官方格式的 `<dns-subdomain>/<path>` 自定义值，最长 253 字符；省略时不输出。
    - value (string，可选): 去除首尾空白后最长 253 字符；空白时省略。
    - routability (GatewayAddressRoutabilityType，可选，实验性): 接受空值、Cluster（大小写不敏感归一化）或 `<dns-subdomain>/<suffix>`，最长 253 字符，前缀须为 DNS 子域名且不得为 k8s.io 或 .k8s.io 子域；省略时不输出。

  边界: 只接收 GatewaySpecAddress 对象 map，不接受字符串简写；字段类型、长度、枚举、格式或保留域非法时中断。
  入参: GatewaySpecAddress 对象 map，可包含 type、value 与 routability。
  返回值: 不含父键的 GatewaySpecAddress YAML 字段片段；全部字段为空时返回空内容。

  示例:
    {{- include "gateway-api.definitions.gatewaySpecAddress" (dict "type" "IPAddress" "value" "1.2.3.4" "routability" "Cluster") }}
*/ -}}
{{- define "gateway-api.definitions.gatewaySpecAddress" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* type（AddressType，可选）: 预定义类型或域名前缀自定义类型，预定义值大小写不敏感归一化。 */ -}}
  {{- $allowedTypes := list "IPAddress" "Hostname" "NamedAddress" }}
  {{- $type := "" }}
  {{- $typeIsPredefined := false }}
  {{- $_typeRaw := include "base.get" (list . "type") }}
  {{- if $_typeRaw }}
    {{- $_typeValue := include "base.string.normalize" $_typeRaw | trim }}
    {{- if $_typeValue }}
      {{- if has (lower $_typeValue) (list "ipaddress" "hostname" "namedaddress") }}
        {{- $type = include "base.string.enum" (list $_typeValue $allowedTypes) }}
        {{- $typeIsPredefined = true }}
      {{- else }}
        {{- if or (gt (len (splitList "" $_typeValue)) 253) (not (mustRegexMatch $const.GATEWAY.GATEWAY.ADDRESS_TYPE $_typeValue)) }}
          {{- fail "[gateway-api.definitions.gatewaySpecAddress] type: expected IPAddress, Hostname, NamedAddress or a domain-prefixed AddressType up to 253 characters" }}
        {{- end }}
        {{- $type = $_typeValue }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* value（string，可选）: 去除首尾空白后最长 253 字符；空值省略。 */ -}}
  {{- $value := include "base.string.normalize" (include "base.get" (list . "value")) | trim }}
  {{- if $value }}
    {{- if gt (len (splitList "" $value)) 253 }}
      {{- fail "[gateway-api.definitions.gatewaySpecAddress] value: expected at most 253 characters" }}
    {{- end }}
  {{- end }}

  {{- /* routability（GatewayAddressRoutabilityType，可选）: 空值、Cluster 或域名前缀实现自定义值，禁用 k8s.io 保留域。 */ -}}
  {{- $routability := "" }}
  {{- $_routabilityRaw := include "base.get" (list . "routability") }}
  {{- if $_routabilityRaw }}
    {{- $_routabilityValue := include "base.string.normalize" $_routabilityRaw | trim }}
    {{- if $_routabilityValue }}
      {{- if eq (lower $_routabilityValue) "cluster" }}
        {{- $routability = "Cluster" }}
      {{- else }}
        {{- if gt (len (splitList "" $_routabilityValue)) 253 }}
          {{- fail "[gateway-api.definitions.gatewaySpecAddress] routability: expected at most 253 characters" }}
        {{- end }}
        {{- $_segments := splitList "/" $_routabilityValue }}
        {{- if lt (len $_segments) 2 }}
          {{- fail "[gateway-api.definitions.gatewaySpecAddress] routability: expected Cluster or a domain-prefixed value" }}
        {{- end }}
        {{- $_prefix := mustFirst $_segments }}
        {{- $_suffix := join "/" (mustRest $_segments) }}
        {{- if or (not $_prefix) (not $_suffix) (gt (len $_prefix) 253) (not (mustRegexMatch $const.RFC.RFC1123_SUBDOMAIN $_prefix)) (eq $_prefix "k8s.io") (hasSuffix ".k8s.io" $_prefix) }}
          {{- fail "[gateway-api.definitions.gatewaySpecAddress] routability: prefix must be a DNS subdomain and must not be k8s.io or a k8s.io subdomain" }}
        {{- end }}
        {{- $routability = $_routabilityValue }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- if $type }}
    {{- if $typeIsPredefined }}
      {{- include "base.field" (list "type" $type "base.string" $allowedTypes) }}
    {{- else }}
      {{- include "base.field" (list "type" (quote $type) "base.rawString") }}
    {{- end }}
  {{- end }}
  {{- if $value }}
    {{- include "base.field" (list "value" (quote $value) "base.rawString") }}
  {{- end }}
  {{- if $routability }}
    {{- include "base.field" (list "routability" (quote $routability) "base.rawString") }}
  {{- end }}
{{- end }}
