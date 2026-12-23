{{- /*
  渲染腾讯云 TKE TkeServiceConfigSpec 字段片段。

  行为 (按 API 字段顺序):
    - loadBalancer (LoadBalancer, 必填): 以当前上下文透传委托 tencent.tke.definitions.loadBalancer 渲染；`l7Listeners` 与 `l4Listeners` 与 ObjectMeta 字段同层扁平输入；两者均缺失、为 null 或为空数组时中断。

  边界:
    - 只输出 loadBalancer，不包含 spec 父键、apiVersion、kind 或 status。
    - 仅接受原生格式输入；`l7Listeners` 与 `l4Listeners` 位于入参同层，不读取 loadBalancer 嵌套包装键；未定义字段静默忽略。

  入参: 与 ObjectMeta 字段同层的 map，包含 l7Listeners 或 l4Listeners（至少一个非空）。

  返回值: 可嵌入 TkeServiceConfig 的 spec 下的 TkeServiceConfigSpec YAML 字段片段；非法输入中断渲染。

  示例:
    {{- include "tencent.tke.serviceConfig.tkeServiceConfigSpec" (dict "l7Listeners" (list (dict "protocol" "HTTP" "port" 80 "domains" (list (dict "domain" "" "rules" (list (dict "url" "/"))))))) }}
*/ -}}
{{- define "tencent.tke.serviceConfig.tkeServiceConfigSpec" -}}
  {{- /* loadBalancer（LoadBalancer，必填）: 以当前上下文透传委托 tencent.tke.definitions.loadBalancer 渲染，l7Listeners 与 l4Listeners 与 ObjectMeta 字段同层扁平输入。 */ -}}
  {{- $loadBalancerRendered := include "tencent.tke.definitions.loadBalancer" . | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $loadBalancerRendered) "true" }}
    {{- fail "[tencent.tke.serviceConfig.tkeServiceConfigSpec] loadBalancer: tencent.tke.definitions.loadBalancer returned invalid YAML" }}
  {{- end }}
  {{- if not $loadBalancerRendered }}
    {{- fail "[tencent.tke.serviceConfig.tkeServiceConfigSpec] loadBalancer: tencent.tke.definitions.loadBalancer returned empty output" }}
  {{- end }}
  {{- include "base.field" (list "loadBalancer" $loadBalancerRendered "base.map") }}
{{- end }}
