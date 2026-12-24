{{- /*
  渲染 MetalLB ServiceAllocation 字段片段。

  行为 (按 MetalLB API 文档字段顺序):
    - priority (integer, 可选): 接受整数或无符号/带符号十进制整数字符串，缺失或 null 时不输出，无业务范围限制。
    - namespaces (string array, 可选): 缺失、null 或为空时不输出，非 array 中断。
    - namespaceSelectors (LabelSelector array, 可选): 每项委托 definitions.labelSelector，空项省略。
    - serviceSelectors (LabelSelector array, 可选): 每项委托 definitions.labelSelector，空项省略。

  边界:
    - 只输出当前层字段，不输出父键；未声明键静默忽略。
    - priority 的整数形态与 int64 范围由 base.int / base.signedInt 中断；不做业务范围校验。
    - 选择器项必须为 object，字符串简写不适用于 LabelSelector 数组项。

  入参: ServiceAllocation 字段 map，可包含 priority、namespaces、namespaceSelectors、serviceSelectors。

  返回值: 可嵌入 spec.serviceAllocation 下的 YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "metallb.definitions.serviceAllocation" (dict "priority" 0 "namespaces" (list "default")) }}
*/ -}}
{{- define "metallb.definitions.serviceAllocation" -}}
  {{- /* priority（integer, 可选）: 缺失或 null 时省略，整数按 base.int 输出。 */ -}}
  {{- $_priorityRaw := include "base.get" (list . "priority" (dict "allowEmpty" false)) }}
  {{- if $_priorityRaw }}
    {{- $_priorityText := include "base.scalar.int" (list $_priorityRaw true) }}
    {{- $priority := int (include "base.signedInt" $_priorityText) }}
    {{- include "base.field" (list "priority" $priority "base.int") }}
  {{- end }}

  {{- /* namespaces（string array, 可选）: 缺失、null 或为空时省略，非 array 中断。 */ -}}
  {{- $_namespacesParsed := include "base.get" (list . "namespaces") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_namespacesParsed) "true" }}
    {{- fail "[metallb.definitions.serviceAllocation] namespaces: must be array type" }}
  {{- end }}
  {{- $namespaces := toStrings $_namespacesParsed }}
  {{- if $namespaces }}
    {{- include "base.field" (list "namespaces" $namespaces "base.slice") }}
  {{- end }}

  {{- /* namespaceSelectors（LabelSelector array, 可选）: 逐项委托 definitions.labelSelector，空结果省略。 */ -}}
  {{- $_namespaceSelectorsParsed := include "base.get" (list . "namespaceSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_namespaceSelectorsParsed) "true" }}
    {{- fail "[metallb.definitions.serviceAllocation] namespaceSelectors: must be array type" }}
  {{- end }}
  {{- $namespaceSelectors := list }}
  {{- range $_item := $_namespaceSelectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.definitions.serviceAllocation] namespaceSelectors: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.labelSelector" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.definitions.serviceAllocation] namespaceSelectors: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail "[metallb.definitions.serviceAllocation] namespaceSelectors: definitions.labelSelector returned empty output" }}
    {{- end }}
    {{- $namespaceSelectors = mustAppend $namespaceSelectors $_rendered }}
  {{- end }}
  {{- if $namespaceSelectors }}
    {{- include "base.field" (list "namespaceSelectors" $namespaceSelectors "base.slice") }}
  {{- end }}

  {{- /* serviceSelectors（LabelSelector array, 可选）: 逐项委托 definitions.labelSelector，空结果省略。 */ -}}
  {{- $_serviceSelectorsParsed := include "base.get" (list . "serviceSelectors") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_serviceSelectorsParsed) "true" }}
    {{- fail "[metallb.definitions.serviceAllocation] serviceSelectors: must be array type" }}
  {{- end }}
  {{- $serviceSelectors := list }}
  {{- range $_item := $_serviceSelectorsParsed }}
    {{- if not (kindIs "map" $_item) }}
      {{- fail "[metallb.definitions.serviceAllocation] serviceSelectors: each item must be object type" }}
    {{- end }}
    {{- $_rendered := include "definitions.labelSelector" $_item | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[metallb.definitions.serviceAllocation] serviceSelectors: definitions.labelSelector returned invalid YAML" }}
    {{- end }}
    {{- if empty $_rendered }}
      {{- fail "[metallb.definitions.serviceAllocation] serviceSelectors: definitions.labelSelector returned empty output" }}
    {{- end }}
    {{- $serviceSelectors = mustAppend $serviceSelectors $_rendered }}
  {{- end }}
  {{- if $serviceSelectors }}
    {{- include "base.field" (list "serviceSelectors" $serviceSelectors "base.slice") }}
  {{- end }}
{{- end }}
