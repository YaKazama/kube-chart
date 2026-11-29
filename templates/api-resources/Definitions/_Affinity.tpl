{{- /*
  渲染 Kubernetes Affinity 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - nodeAffinity    (NodeAffinity, 可选): 解析为 map 后委托 definitions.nodeAffinity。
    - podAffinity     (PodAffinity, 可选): 解析为 map 后委托 definitions.podAffinity。
    - podAntiAffinity (PodAntiAffinity, 可选): 解析为 map 后委托 definitions.podAntiAffinity。

  边界:
    - 三类子结构各自独立取值，取值不是 map 时中断。
    - 只解析并委托子结构，不读取 preferred、required、术语字段或同级 *Alias。
    - 子模板返回值不是合法 YAML 时中断；三类子结构均无有效内容时输出空字符串，不输出空 map。

  入参: 上下文 map，可包含以下字段:
    - nodeAffinity    (NodeAffinity, 可选)    节点亲和性调度规则
    - podAffinity     (PodAffinity, 可选)     Pod 亲和性调度规则
    - podAntiAffinity (PodAntiAffinity, 可选) Pod 反亲和性调度规则

  返回值: 可嵌入 affinity 下的 Affinity YAML 字段片段；三类子结构均无有效内容时为空字符串。

  示例:
    {{- include "definitions.affinity" (dict "podAffinity" (dict "requiredDuringSchedulingIgnoredDuringExecution" (list (dict "topologyKey" "zone")))) }}
*/ -}}
{{- define "definitions.affinity" -}}
  {{- /* nodeAffinity（NodeAffinity, 可选）: 解析为 map 后委托 definitions.nodeAffinity，解析结果非空时输出。 */ -}}
  {{- $_nodeAffinityRaw := include "base.get" (list . "nodeAffinity" "" "" false false) | trim }}
  {{- if $_nodeAffinityRaw }}
    {{- $_nodeAffinity := fromYaml $_nodeAffinityRaw }}
    {{- if eq (include "base.isFromYamlError" $_nodeAffinity) "true" }}
      {{- fail "[definitions.affinity] nodeAffinity: must be map type" }}
    {{- end }}
    {{- if $_nodeAffinity }}
      {{- $_rendered := include "definitions.nodeAffinity" $_nodeAffinity | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[definitions.affinity] nodeAffinity: definitions.nodeAffinity returned invalid YAML" }}
      {{- end }}
      {{- if $_rendered }}
        {{- include "base.field" (list "nodeAffinity" $_rendered "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* podAffinity（PodAffinity, 可选）: 解析为 map 后委托 definitions.podAffinity，解析结果非空时输出。 */ -}}
  {{- $_podAffinityRaw := include "base.get" (list . "podAffinity" "" "" false false) | trim }}
  {{- if $_podAffinityRaw }}
    {{- $_podAffinity := fromYaml $_podAffinityRaw }}
    {{- if eq (include "base.isFromYamlError" $_podAffinity) "true" }}
      {{- fail "[definitions.affinity] podAffinity: must be map type" }}
    {{- end }}
    {{- if $_podAffinity }}
      {{- $_rendered := include "definitions.podAffinity" $_podAffinity | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[definitions.affinity] podAffinity: definitions.podAffinity returned invalid YAML" }}
      {{- end }}
      {{- if $_rendered }}
        {{- include "base.field" (list "podAffinity" $_rendered "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* podAntiAffinity（PodAntiAffinity, 可选）: 解析为 map 后委托 definitions.podAntiAffinity，解析结果非空时输出。 */ -}}
  {{- $_podAntiAffinityRaw := include "base.get" (list . "podAntiAffinity" "" "" false false) | trim }}
  {{- if $_podAntiAffinityRaw }}
    {{- $_podAntiAffinity := fromYaml $_podAntiAffinityRaw }}
    {{- if eq (include "base.isFromYamlError" $_podAntiAffinity) "true" }}
      {{- fail "[definitions.affinity] podAntiAffinity: must be map type" }}
    {{- end }}
    {{- if $_podAntiAffinity }}
      {{- $_rendered := include "definitions.podAntiAffinity" $_podAntiAffinity | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[definitions.affinity] podAntiAffinity: definitions.podAntiAffinity returned invalid YAML" }}
      {{- end }}
      {{- if $_rendered }}
        {{- include "base.field" (list "podAntiAffinity" $_rendered "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}
{{- end }}
