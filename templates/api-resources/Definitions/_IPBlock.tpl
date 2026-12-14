{{- /*
  渲染 Kubernetes IPBlock 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - cidr (string, 必填): 经 base.get 必填模式取值，按 YAML 标量语义解码后委托 base.net.cidr 校验，以带引号标量输出。
    - except (string array, 可选): 逐元素按逗号或空白拆分、去重去空后，逐项委托 base.net.cidr 校验；IPv4 cidr 下额外要求每项落在 cidr 内，输出时以列表渲染。

  边界:
    - 只输出 cidr 与 except，不包含 ipBlock 父键。
    - cidr 缺失、为空、裸 IP、含 zone 或前缀越界时中断。
    - except 元素与 cidr 地址族不同、或 IPv4 except 不在 cidr 内时中断；IPv6 cidr 不做归属校验。
    - 除 cidr、except 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - cidr   (string, 必填)        CIDR 网段，必须带 /prefix
    - except (string array, 可选)  排除网段，允许单项内写多个 CIDR

  返回值: 可嵌入 NetworkPolicyPeer 的 ipBlock 下的 IPBlock YAML 字段片段。

  示例:
    {{- include "definitions.ipBlock" (dict "cidr" "10.0.0.0/8" "except" (list "10.1.0.0/16")) }}
*/ -}}
{{- define "definitions.ipBlock" -}}
  {{- $const := include "base.env" "" | fromYaml }}

  {{- /* cidr（string, 必填）: 必填取值后按 YAML 标量语义解码，委托 base.net.cidr 校验形态与前缀范围，以带引号标量输出。 */ -}}
  {{- $cidr := include "base.net.cidr" (include "base.string.normalize" (include "base.get" (list . "cidr" (dict "required" true))) | trim) }}
  {{- include "base.field" (list "cidr" $cidr "quote") }}

  {{- /* except（string array, 可选）: 原样恢复为数组后按逗号或空白拆分、去重去空，逐项校验 CIDR、地址族与 IPv4 归属范围，非空时以列表输出。 */ -}}
  {{- $_exceptParsed := include "base.get" (list . "except") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_exceptParsed) "true" }}
    {{- fail "[definitions.ipBlock] except: must be array type" }}
  {{- end }}
  {{- $except := list }}
  {{- range $_item := include "base.slice.cleanup" (list $_exceptParsed $const.SPLIT.SPACE_COMMA) | fromYamlArray }}
    {{- if not (kindIs "string" $_item) }}
      {{- fail (printf "[definitions.ipBlock] except: each item must be string type, got '%s'" (kindOf $_item)) }}
    {{- end }}
    {{- $_entry := include "base.net.cidr" $_item }}
    {{- if ne (contains ":" $cidr) (contains ":" $_entry) }}
      {{- fail (printf "[definitions.ipBlock] except: '%s' must be the same address family as cidr '%s'" $_entry $cidr) }}
    {{- end }}
    {{- if not (contains ":" $cidr) }}
      {{- if ne (include "base.net.cidr.contains" (list $cidr $_entry)) "true" }}
        {{- fail (printf "[definitions.ipBlock] except: '%s' is not contained in cidr '%s'" $_entry $cidr) }}
      {{- end }}
    {{- end }}
    {{- $except = mustAppend $except $_entry }}
  {{- end }}
  {{- $except = mustUniq $except }}
  {{- if $except }}
    {{- include "base.field" (list "except" $except "base.slice") }}
  {{- end }}
{{- end }}
