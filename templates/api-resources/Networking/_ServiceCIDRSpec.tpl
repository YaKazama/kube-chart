{{- /*
  渲染 Kubernetes ServiceCIDRSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - cidrs (string array, 必填): 必填且非空取值后恢复为 array，逐元素要求 string；随后按逗号或空白拆分、trim、去空并去重，逐项委托 base.net.cidr 校验与规范化，再对规范化结果去重，最后校验数量与地址族并以列表输出。

  边界:
    - 只输出 cidrs，不包含 spec 父键与 status。
    - cidrs 缺失、为空数组、元素非 string、拆分去空后为空、任一 CIDR 非法或前缀越界时中断。
    - 去重后要求 1-2 个 CIDR，且每种 IP 地址族至多 1 个；IPv6 以是否含 ':' 判定。
    - 合并去重按字符串相等判定；10.0.0.0/8 与 10.0.0.0/08 规范化后视为同一项。
    - 除 cidrs 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，cidrs 为至少包含 1 个 string 的 array，单项内允许以逗号或空白分隔多个 CIDR。

  返回值: 可嵌入 ServiceCIDR 的 spec 下的 ServiceCIDRSpec YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "networking.serviceCIDRSpec" (dict "cidrs" (list "10.96.0.0/12" "fd00:10:96::/112")) }}
*/ -}}
{{- define "networking.serviceCIDRSpec" -}}
  {{- /* cidrs（string array, 必填）: 必填取值恢复为 array 并逐元素执行 string 门禁；拆分去空后逐项委托 base.net.cidr 校验与规范化，去重后校验数量与地址族，以列表输出。 */ -}}
  {{- $_cidrsParsed := include "base.get" (list . "cidrs" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_cidrsParsed) "true" }}
    {{- fail "[networking.serviceCIDRSpec] cidrs: must be array type" }}
  {{- end }}
  {{- range $_entry := $_cidrsParsed }}
    {{- if not (kindIs "string" $_entry) }}
      {{- fail (printf "[networking.serviceCIDRSpec] cidrs: elements must be strings, got '%v' (%s)" $_entry (kindOf $_entry)) }}
    {{- end }}
  {{- end }}

  {{- $_const := include "base.env" "" | fromYaml }}
  {{- $_segmentsParsed := include "base.slice.cleanup" (list $_cidrsParsed $_const.SPLIT.SPACE_COMMA) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_segmentsParsed) "true" }}
    {{- fail "[networking.serviceCIDRSpec] cidrs: base.slice.cleanup returned invalid YAML" }}
  {{- end }}

  {{- $cidrs := list }}
  {{- range $_segment := $_segmentsParsed }}
    {{- $cidrs = mustAppend $cidrs (include "base.net.cidr" $_segment) }}
  {{- end }}
  {{- $cidrs = mustUniq $cidrs }}
  {{- if not $cidrs }}
    {{- fail "[networking.serviceCIDRSpec] cidrs: must contain at least 1 CIDR" }}
  {{- end }}
  {{- if gt (len $cidrs) 2 }}
    {{- fail (printf "[networking.serviceCIDRSpec] cidrs: must contain at most 2 CIDRs, got '%d'" (len $cidrs)) }}
  {{- end }}

  {{- $families := dict }}
  {{- range $_cidr := $cidrs }}
    {{- $_family := ternary "IPv6" "IPv4" (contains ":" $_cidr) }}
    {{- if hasKey $families $_family }}
      {{- fail (printf "[networking.serviceCIDRSpec] cidrs: must contain at most one %s CIDR, got '%s'" $_family $_cidr) }}
    {{- end }}
    {{- $_ := set $families $_family true }}
  {{- end }}

  {{- include "base.field" (list "cidrs" $cidrs "base.slice") }}
{{- end }}
