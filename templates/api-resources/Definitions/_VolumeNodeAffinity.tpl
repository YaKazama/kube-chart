{{- /*
  渲染 Kubernetes VolumeNodeAffinity 字段片段。

  行为:
    - required (NodeSelector、NodeSelectorTerm array 或 string, 可选): 非空 map 直接委托 definitions.nodeSelector；array 组装为 nodeSelectorTerms 后委托；string 作为单个 matchExpressions 条目组装为单个 NodeSelectorTerm。

  边界:
    - 只读取 required；preferred、podAffinity 与 podAntiAffinity 静默忽略。
    - required 非 map/array/string 时中断；缺失、null 或为空字符串时省略。
    - 本模板自身产生的失败消息使用 [definitions.volumeNodeAffinity] 前缀；委托 definitions.nodeSelector 时保留其自身前缀。

  入参: VolumeNodeAffinity 字段 map，可包含以下字段:
    - required (NodeSelector、NodeSelectorTerm array 或 string, 可选) 硬性节点约束

  返回值: 可嵌入 nodeAffinity 位置的 VolumeNodeAffinity YAML 字段片段。

  示例:
    {{- include "definitions.volumeNodeAffinity" (dict "required" "a in (b)") }}
      // required:
      //   nodeSelectorTerms:
      //   - matchExpressions:
      //     - key: "a"
      //       operator: In
      //       values:
      //       - b
*/ -}}
{{- define "definitions.volumeNodeAffinity" -}}
  {{- /* required（NodeSelector、NodeSelectorTerm array 或 string, 可选）: map 直接委托；array 组装 nodeSelectorTerms；string 组装为单 term 的 matchExpressions；结果非空时以 base.map 输出。 */ -}}
  {{- $_requiredRaw := include "base.get" (list . "required") | trim }}
  {{- if $_requiredRaw }}
    {{- $_required := fromYaml $_requiredRaw }}
    {{- if eq (include "base.isFromYamlError" $_required) "true" }}
      {{- $_requiredList := fromYamlArray $_requiredRaw }}
      {{- if eq (include "base.isFromYamlArrayError" $_requiredList) "true" }}
        {{- $_requiredScalar := include "base.scalar" $_requiredRaw | fromYaml }}
        {{- if ne $_requiredScalar.kind "string" }}
          {{- fail "[definitions.volumeNodeAffinity] required: must be map, array, or string type" }}
        {{- end }}
        {{- $_required = dict "nodeSelectorTerms" (list (dict "matchExpressions" (list $_requiredScalar.value))) }}
      {{- else if not $_requiredList }}
        {{- fail "[definitions.volumeNodeAffinity] required: must not be empty" }}
      {{- else }}
        {{- $_required = dict "nodeSelectorTerms" $_requiredList }}
      {{- end }}
    {{- end }}
    {{- $_rendered := include "definitions.nodeSelector" $_required | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
      {{- fail "[definitions.volumeNodeAffinity] required: definitions.nodeSelector returned invalid YAML" }}
    {{- end }}
    {{- if $_rendered }}
      {{- include "base.field" (list "required" $_rendered "base.map") }}
    {{- end }}
  {{- end }}
{{- end }}
