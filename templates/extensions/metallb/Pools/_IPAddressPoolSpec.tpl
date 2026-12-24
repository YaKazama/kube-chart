{{- /*
  渲染 MetalLB IPAddressPoolSpec 字段片段。

  行为 (按 MetalLB API 文档字段顺序):
    - addresses (string array, 必填): 缺失、null 或为空时中断；非 array 中断。
    - autoAssign (boolean, 可选): 缺失、null 或空白时省略，显式 false 输出。
    - avoidBuggyIPs (boolean, 可选): 缺失、null 或空白时省略，显式 false 输出。
    - serviceAllocation (ServiceAllocation, 可选): 缺失、null 或空对象时省略；委托 metallb.definitions.serviceAllocation。

  边界:
    - 只输出当前层字段，未声明键静默忽略。
    - 不注入 autoAssign、avoidBuggyIPs 的默认值；不校验地址段文本格式。

  入参: IPAddressPoolSpec 字段 map，可包含 addresses、autoAssign、avoidBuggyIPs、serviceAllocation。

  返回值: 可嵌入 IPAddressPool 的 spec 下的 YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "metallb.pools.ipAddressPoolSpec" (dict "addresses" (list "192.168.2.0/24")) }}
*/ -}}
{{- define "metallb.pools.ipAddressPoolSpec" -}}
  {{- /* addresses（string array, 必填）: 缺失、null 或为空时中断，非 array 中断。 */ -}}
  {{- $_addressesParsed := include "base.get" (list . "addresses" (dict "required" true)) | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_addressesParsed) "true" }}
    {{- fail "[metallb.pools.ipAddressPoolSpec] addresses: must be array type" }}
  {{- end }}
  {{- $addresses := toStrings $_addressesParsed }}
  {{- if not $addresses }}
    {{- fail "[metallb.pools.ipAddressPoolSpec] addresses: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "addresses" $addresses "base.slice") }}

  {{- /* autoAssign（boolean, 可选）: 缺失、null 或空白时省略，显式 false 输出。 */ -}}
  {{- $autoAssign := include "base.scalar.bool" (include "base.get" (list . "autoAssign") | trim) }}
  {{- if $autoAssign }}
    {{- include "base.field" (list "autoAssign" $autoAssign "base.bool") }}
  {{- end }}

  {{- /* avoidBuggyIPs（boolean, 可选）: 缺失、null 或空白时省略，显式 false 输出。 */ -}}
  {{- $avoidBuggyIPs := include "base.scalar.bool" (include "base.get" (list . "avoidBuggyIPs") | trim) }}
  {{- if $avoidBuggyIPs }}
    {{- include "base.field" (list "avoidBuggyIPs" $avoidBuggyIPs "base.bool") }}
  {{- end }}

  {{- /* serviceAllocation（ServiceAllocation, 可选）: 缺失、null 或空对象时省略，非 map 中断。 */ -}}
  {{- $_serviceAllocationRaw := include "base.get" (list . "serviceAllocation") }}
  {{- if $_serviceAllocationRaw }}
    {{- $_serviceAllocationParsed := $_serviceAllocationRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_serviceAllocationParsed) "true" }}
      {{- fail "[metallb.pools.ipAddressPoolSpec] serviceAllocation: must be map type" }}
    {{- end }}
    {{- if not (kindIs "map" $_serviceAllocationParsed) }}
      {{- fail "[metallb.pools.ipAddressPoolSpec] serviceAllocation: must be map type" }}
    {{- end }}
    {{- if $_serviceAllocationParsed }}
      {{- $_serviceAllocation := include "metallb.definitions.serviceAllocation" $_serviceAllocationParsed | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_serviceAllocation) "true" }}
        {{- fail "[metallb.pools.ipAddressPoolSpec] serviceAllocation: metallb.definitions.serviceAllocation returned invalid YAML" }}
      {{- end }}
      {{- if $_serviceAllocation }}
        {{- include "base.field" (list "serviceAllocation" $_serviceAllocation "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}
{{- end }}
