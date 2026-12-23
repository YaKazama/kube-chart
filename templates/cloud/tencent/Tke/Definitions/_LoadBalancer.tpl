{{- /*
  渲染腾讯云 TKE LoadBalancer 字段片段。

  行为 (按 API 字段顺序):
    - l7Listeners (Listener array, 条件必填): 非空原生对象数组，逐项委托 tencent.tke.definitions.l7Listener 渲染并保持输入顺序；缺失、null 或空数组时省略。
    - l4Listeners (Listener array, 条件必填): 非空原生对象数组，逐项委托 tencent.tke.definitions.l4Listener 渲染并保持输入顺序；缺失、null 或空数组时省略。
    - l7Listeners 与 l4Listeners 至少提供一个非空数组，两者均缺失、null 或空数组时中断。

  边界:
    - 只输出 l7Listeners 与 l4Listeners，不包含 loadBalancer 父键、apiVersion 或 kind。
    - 仅接受原生对象数组；字符串简写、非对象元素、null 元素或空对象元素时中断。
    - 除 l7Listeners、l4Listeners 及其同级别名以外的入参字段静默忽略。

  入参: LoadBalancer 对象 map，可包含 l7Listeners 与 l4Listeners。

  返回值: 可嵌入 TkeServiceConfig spec 的 LoadBalancer YAML 字段片段，至少包含一个监听器数组；非法输入中断渲染。

  示例:
    {{- include "tencent.tke.definitions.loadBalancer" (dict "l7Listeners" (list (dict "protocol" "HTTP" "port" 80 "domains" (list (dict "domain" "" "rules" (list (dict "url" "/"))))))) }}
*/ -}}
{{- define "tencent.tke.definitions.loadBalancer" -}}
  {{- /* l7Listeners（Listener array，条件必填）: 非空原生对象数组，逐项委托 tencent.tke.definitions.l7Listener 渲染并保持输入顺序。 */ -}}
  {{- $_l7ListenersParsed := include "base.get" (list . "l7Listeners") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_l7ListenersParsed) "true" }}
    {{- fail "[tencent.tke.definitions.loadBalancer] l7Listeners: must be array type" }}
  {{- end }}
  {{- $l7Listeners := list }}
  {{- range $_i, $_item := $_l7ListenersParsed }}
    {{- if not (and (kindIs "map" $_item) $_item) }}
      {{- fail (printf "[tencent.tke.definitions.loadBalancer] l7Listeners[%d]: each item must be non-empty object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "tencent.tke.definitions.l7Listener" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[tencent.tke.definitions.loadBalancer] l7Listeners[%d]: tencent.tke.definitions.l7Listener returned invalid YAML" $_i) }}
    {{- end }}
    {{- if not $_rendered }}
      {{- fail (printf "[tencent.tke.definitions.loadBalancer] l7Listeners[%d]: tencent.tke.definitions.l7Listener returned empty output" $_i) }}
    {{- end }}
    {{- $l7Listeners = mustAppend $l7Listeners $_rendered }}
  {{- end }}

  {{- /* l4Listeners（Listener array，条件必填）: 非空原生对象数组，逐项委托 tencent.tke.definitions.l4Listener 渲染并保持输入顺序。 */ -}}
  {{- $_l4ListenersParsed := include "base.get" (list . "l4Listeners") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_l4ListenersParsed) "true" }}
    {{- fail "[tencent.tke.definitions.loadBalancer] l4Listeners: must be array type" }}
  {{- end }}
  {{- $l4Listeners := list }}
  {{- range $_i, $_item := $_l4ListenersParsed }}
    {{- if not (and (kindIs "map" $_item) $_item) }}
      {{- fail (printf "[tencent.tke.definitions.loadBalancer] l4Listeners[%d]: each item must be non-empty object type, got '%s'" $_i (kindOf $_item)) }}
    {{- end }}
    {{- $_rendered := include "tencent.tke.definitions.l4Listener" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail (printf "[tencent.tke.definitions.loadBalancer] l4Listeners[%d]: tencent.tke.definitions.l4Listener returned invalid YAML" $_i) }}
    {{- end }}
    {{- if not $_rendered }}
      {{- fail (printf "[tencent.tke.definitions.loadBalancer] l4Listeners[%d]: tencent.tke.definitions.l4Listener returned empty output" $_i) }}
    {{- end }}
    {{- $l4Listeners = mustAppend $l4Listeners $_rendered }}
  {{- end }}

  {{- if and (not $l7Listeners) (not $l4Listeners) }}
    {{- fail "[tencent.tke.definitions.loadBalancer] l7Listeners: at least one of l7Listeners or l4Listeners must be non-empty" }}
  {{- end }}
  {{- if $l7Listeners }}
    {{- include "base.field" (list "l7Listeners" $l7Listeners "base.slice") }}
  {{- end }}
  {{- if $l4Listeners }}
    {{- include "base.field" (list "l4Listeners" $l4Listeners "base.slice") }}
  {{- end }}
{{- end }}
