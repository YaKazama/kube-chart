{{- /*
  渲染单个 Gateway API v1.7 UDPRoute 资源。

  行为 (按 API 字段顺序):
    - apiVersion (string，固定): gateway.networking.k8s.io/v1。
    - kind (string，固定): UDPRoute。
    - metadata (ObjectMeta): 委托 definitions.objectMeta。
    - spec (UDPRouteSpec，必填): 向 gateway-api.routing.udpRouteSpec 透传当前上下文。

  边界: 在父 Chart 提供的局部上下文中设置资源身份，元数据或规格非法时中断。
  入参: 可写 map，包含 ObjectMeta 上下文字段和 spec。
  返回值: 无文档分隔符的 UDPRoute YAML。

  示例:
    {{- include "gateway-api.routing.udpRoute" (dict "name" "dns" "spec" (dict "rules" "dns:53")) }}
*/ -}}
{{- define "gateway-api.routing.udpRoute" -}}
  {{- /* apiVersion（string）: 固定 Gateway API 版本。 */ -}}
  {{- nindent 0 "" -}}apiVersion: "gateway.networking.k8s.io/v1"
  {{- /* kind（string）: 固定 UDPRoute 资源身份。 */ -}}
  {{- nindent 0 "" -}}kind: "UDPRoute"
  {{- $_ := set . "_kind" "UDPRoute" }}
  {{- $_ := set . "_rkind" "UDPRoute" }}

  {{- /* metadata（ObjectMeta）: 用当前资源身份渲染元数据。 */ -}}
  {{- $metadata := include "definitions.objectMeta" (omit . "_pkind") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $metadata) "true" }}
    {{- fail (printf "[gateway-api.routing.udpRoute] metadata: %s" $metadata.Error) }}
  {{- end }}
  {{- include "base.field" (list "metadata" $metadata "base.map") }}

  {{- /* spec（UDPRouteSpec，必填）: 保留规格模板的字段顺序。 */ -}}
  {{- $specText := include "gateway-api.routing.udpRouteSpec" . | trim }}
  {{- $_spec := fromYaml $specText }}
  {{- if eq (include "base.isFromYamlError" $_spec) "true" }}
    {{- fail (printf "[gateway-api.routing.udpRoute] spec: %s" $_spec.Error) }}
  {{- end }}
  {{- $_field := include "base.field" (list "spec" $_spec "base.map") | trim }}
  {{- mustFirst (splitList "\n" $_field) | nindent 0 }}
  {{- $specText | nindent 2 }}
{{- end }}
