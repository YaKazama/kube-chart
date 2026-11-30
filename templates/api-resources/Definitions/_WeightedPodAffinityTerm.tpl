{{- /*
  渲染 Kubernetes WeightedPodAffinityTerm 字段片段。

  行为 (按 K8s API 文档字段顺序):
    - podAffinityTerm (PodAffinityTerm, 必填): 经 base.get 必填取值，解析为 map 后整 map 原样委托 definitions.podAffinityTerm，返回值排除解析错误后以 base.field 输出。
    - weight (integer, 必填): 经 base.get 必填取值，剥离 YAML 标量引号后委托 base.int 校验整数形态并归一化，再由 base.int.range 校验 1 - 100 闭区间，最后以 base.field 输出。

  边界:
    - 只识别 podAffinityTerm 与 weight 两个规范键；base.get 默认开启别名识别，因此 podAffinityTermAlias、weightAlias 隐式生效，本模板不额外实现别名映射。
    - podAffinityTerm 缺失、为 null 或为空 map 时由 base.get 必填校验中断；取值不是 map 时中断。
    - weight 缺失、为 null 或为空字符串时由 base.get 必填校验中断；带引号数字剥离引号后按整数接受；不是整数形态、为浮点、布尔、map 或 list 时中断；超出 1 - 100 时中断。
    - 本模板不解析 podAffinityTerm 内部的 topologyKey、labelSelector、namespaceSelector、matchLabelKeys、namespaces，内部结构由 definitions.podAffinityTerm 负责。
    - 子模板返回值不是合法 YAML 时中断；除 podAffinityTerm、weight 以外的入参字段静默忽略；不输出 status。

  入参: 上下文 map，由 definitions.podAffinity 或 definitions.podAntiAffinity 传入，恒含以下字段:
    - podAffinityTerm  (PodAffinityTerm, 必填) 与权重关联的 Pod 亲和性术语
    - weight           (integer, 必填)         软性亲和性权重，1 - 100

  返回值: 可嵌入 preferredDuringSchedulingIgnoredDuringExecution 单个元素的 YAML 字段片段。

  示例:
    {{- include "definitions.weightedPodAffinityTerm" (dict "weight" 11 "podAffinityTerm" (dict "topologyKey" "kubernetes.io/hostname")) }}
*/ -}}
{{- define "definitions.weightedPodAffinityTerm" -}}
  {{- /* podAffinityTerm（PodAffinityTerm, 必填）: 必填取值并解析为 map 后委托 definitions.podAffinityTerm，返回值排除 YAML 解析错误后以 base.field 输出；子模板空输出不中断。 */ -}}
  {{- $_podAffinityTerm := include "base.termField" (dict "context" . "key" "podAffinityTerm" "template" "definitions.podAffinityTerm" "owner" "definitions.weightedPodAffinityTerm" "requireNonEmpty" false) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_podAffinityTerm) "true" }}
    {{- fail "[definitions.weightedPodAffinityTerm] podAffinityTerm: base.termField returned invalid YAML" }}
  {{- end }}
  {{- include "base.field" (list "podAffinityTerm" $_podAffinityTerm "base.map") }}

  {{- /* weight（integer, 必填）: base.get 承担必填取值与别名识别，剥离 YAML 标量引号后委托 base.int 校验整数形态，再由 base.int.range 校验 1 - 100 闭区间；本模板以 base.field 输出返回的整数值。 */ -}}
  {{- include "base.field" (list "weight" (include "base.weightField" .) "base.int") }}
{{- end }}


{{- /*
  把 preferred 元素归一化为 WeightedPodAffinityTerm 的委托上下文。

  行为: weight 经 base.get 取值并保留默认别名识别，缺失或为空时中断，剥离 YAML 标量引号后交 base.int 归一化为整数；podAffinityTerm 与同级术语字段互斥，同时存在非空取值时中断；仅 podAffinityTerm 存在时解析为 map，仅同级字段存在时作为 podAffinityTerm，两者都未提供或结果为空 map 时中断。

  入参: list [元素 map, 子结构名, 元素下标, owner 模板名]。

  边界: 只做上下文归一化，包含 weight 的整数形态校验、podAffinityTerm 与同级字段的冲突判断；不校验 weight 取值范围，也不渲染任何字段。

  返回值: 可 fromYaml 解析且恒含 weight 与 podAffinityTerm 两个键的 YAML 映射文本。

  示例:
    {{- include "definitions.weightedPodAffinityTerm.normalize" (list $term "preferredDuringSchedulingIgnoredDuringExecution" 0 "definitions.podAffinity") | fromYaml }}
*/ -}}
{{- define "definitions.weightedPodAffinityTerm.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $term := index . 0 }}
  {{- $kind := index . 1 }}
  {{- $index := index . 2 }}
  {{- $owner := index . 3 }}

  {{- /* weight（integer, 必填）: 默认别名识别支持 weightAlias；剥离 YAML 标量引号后交 base.int，整数字符串可用，小数浮点与其他类型中断，范围由子模板校验。 */ -}}
  {{- $_weightRaw := include "base.get" (list $term "weight") | trim }}
  {{- if not $_weightRaw }}
    {{- fail (printf "[%s] %s[%d].weight: required field is missing or empty" $owner $kind $index) }}
  {{- end }}
  {{- $weight := int64 (include "base.int" (mustRegexReplaceAll $const.SYS.YAML_QUOTED $_weightRaw "$1" | trim)) }}

  {{- /* podAffinityTerm（PodAffinityTerm, 可选）: 原生取值按 map 解析；与同级术语字段同时存在非空取值时中断。 */ -}}
  {{- $_podTermRaw := include "base.get" (list $term "podAffinityTerm") | trim }}
  {{- $podTerm := dict }}
  {{- if $_podTermRaw }}
    {{- $_parsed := fromYaml $_podTermRaw }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail (printf "[%s] %s[%d].podAffinityTerm: must be map type" $owner $kind $index) }}
    {{- end }}
    {{- $podTerm = $_parsed }}
  {{- end }}

  {{- /* weight、weightAlias、podAffinityTerm、podAffinityTermAlias 不参与同级字段折叠；其余字段作为抽象形态的术语本体。 */ -}}
  {{- $rest := mustDeepCopy $term }}
  {{- $_ := unset $rest "weight" }}
  {{- $_ := unset $rest "weightAlias" }}
  {{- $_ := unset $rest "podAffinityTerm" }}
  {{- $_ := unset $rest "podAffinityTermAlias" }}
  {{- if and $_podTermRaw $rest }}
    {{- fail (printf "[%s] %s[%d]: podAffinityTerm must not be set together with term fields" $owner $kind $index) }}
  {{- end }}
  {{- if not $_podTermRaw }}
    {{- $podTerm = $rest }}
  {{- end }}
  {{- if not $podTerm }}
    {{- fail (printf "[%s] %s[%d].podAffinityTerm: required field is missing or empty" $owner $kind $index) }}
  {{- end }}

  {{- toYamlPretty (dict "weight" $weight "podAffinityTerm" $podTerm) }}
{{- end }}
