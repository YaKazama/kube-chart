{{- /*
  渲染 gateway.networking.k8s.io/v1 的 ListenerEntry 字段片段。

  行为 (按 API 字段顺序):
    - name、hostname、port、protocol、tls、allowedRoutes、filters: 字段集合、官方字段顺序与字段级行为与 Listener 同名字段一致，委托 gateway-api.definitions.listener 渲染。

  边界: 只接收 ListenerEntry 对象 map，不接受字符串简写；字段校验、跨字段约束与失败由 gateway-api.definitions.listener 收口；子模板输出解析失败或为空时中断；名称唯一性由调用方负责。
  入参: ListenerEntry 对象 map，包含必填 name、port、protocol 与可选 hostname、tls、allowedRoutes、filters。
  返回值: 不含父键的 ListenerEntry YAML 字段片段。

  示例:
    {{- include "gateway-api.definitions.listenerEntry" (dict "name" "web" "port" 80 "protocol" "HTTP") }}
*/ -}}
{{- define "gateway-api.definitions.listenerEntry" -}}
  {{- /* name、hostname、port、protocol、tls、allowedRoutes、filters（ListenerEntry 字段）: 委托 gateway-api.definitions.listener 校验并按官方字段顺序渲染。 */ -}}
  {{- $rendered := include "gateway-api.definitions.listener" . }}
  {{- $fields := $rendered | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $fields) "true" }}
    {{- fail "[gateway-api.definitions.listenerEntry] fields: gateway-api.definitions.listener returned invalid YAML" }}
  {{- end }}
  {{- if empty $fields }}
    {{- fail "[gateway-api.definitions.listenerEntry] fields: gateway-api.definitions.listener returned empty output" }}
  {{- end }}
  {{- $rendered }}
{{- end }}
