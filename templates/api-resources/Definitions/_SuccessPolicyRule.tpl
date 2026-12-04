{{- /*
  渲染 Kubernetes SuccessPolicyRule 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - succeededCount (integer, 可选): 非空时归一化为不小于 1 的整数并以 integer 输出；缺失、null 或空值时省略。
    - succeededIndexes (string, 可选): 非空时按逗号分隔的非负整数或 a-b 索引区间校验，索引上界受 completions 约束，通过后以带引号标量输出原始文本。

  边界:
    - 只输出当前层字段，不输出 rules 父键、apiVersion、kind 或控制键 completions。
    - 两个字段均可选但至少需提供一个：两者 trim 后均为空时中断。
    - 上下文按 map 契约读取 succeededCount、succeededIndexes、completions，不支持 string 简写。
    - 两字段的缺失、null 与空值均按未提供处理；succeededCount 的空字符串与仅空白同样省略，succeededIndexes 的含空白内容按格式错误中断。
    - succeededCount 必须大于 0；0、负数、小数与非整数文本由委托的标量解码或整数校验能力中断，保留其自身前缀。
    - succeededIndexes 含空白、分段为空、段内含非法字符、区间倒置或区间段数超过 2 时以本模板前缀中断。
    - succeededIndexes 的每个索引必须小于 completions；completions 缺失时按 1 处理，为 0 时不存在合法索引。
    - 两个字段同时提供时 succeededCount 不得超过 succeededIndexes 去重后的索引总数，重叠区间不重复计数。
    - 校验顺序为字段存在性、succeededCount 取值、succeededIndexes 格式、succeededIndexes 上界、跨字段数量；同时存在多个非法项时只报出第一个失败。
    - base.get 默认开启别名识别，因此同级 succeededCountAlias、succeededIndexesAlias、completionsAlias 隐式生效；除三个字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段，但至少提供 succeededCount 或 succeededIndexes 之一:
    - succeededCount   (integer, 可选) 所需的最少成功索引数量，必须大于 0
    - succeededIndexes (string, 可选)  所需成功索引集合，形如 1,3-5,7
    - completions      (integer, 可选) 索引上界，来自 JobSpec.completions；不输出

  返回值: 可嵌入 rules 数组元素的 SuccessPolicyRule YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "definitions.successPolicyRule" (dict "succeededCount" 2) }}
      // succeededCount: 2
    {{- include "definitions.successPolicyRule" (dict "succeededIndexes" "0,2-4" "completions" 5) }}
      // succeededIndexes: "0,2-4"
*/ -}}
{{- define "definitions.successPolicyRule" -}}
  {{- /* succeededCount（integer, 可选）: base.get 取值并默认识别同级别名，base.scalar 按 YAML 标量分类；string 解码后 trim，int/float64 直接取文本，invalid 视为未提供，空值省略。 */ -}}
  {{- $_succeededCountScalar := include "base.scalar" (include "base.get" (list . "succeededCount")) | fromYaml }}
  {{- $_succeededCountText := "" }}
  {{- if ne $_succeededCountScalar.kind "invalid" }}
    {{- $_succeededCountText = toString $_succeededCountScalar.value }}
    {{- if eq $_succeededCountScalar.kind "string" }}
      {{- $_succeededCountText = trim $_succeededCountText }}
    {{- end }}
  {{- end }}

  {{- /* succeededIndexes（string, 可选）: 同上取值与解码；空值省略。 */ -}}
  {{- $succeededIndexes := include "base.string.normalize" (include "base.get" (list . "succeededIndexes")) | trim }}

  {{- /* 存在性判定: 两字段 trim 后均为空时按官方要求中断。 */ -}}
  {{- if and (not $_succeededCountText) (not $succeededIndexes) }}
    {{- fail "[definitions.successPolicyRule] fields: at least one of 'succeededCount' or 'succeededIndexes' is required" }}
  {{- end }}

  {{- /* succeededCount 归一化: 非空时经 base.int.range 拒绝小于 1 的取值。 */ -}}
  {{- $succeededCount := 0 }}
  {{- if $_succeededCountText }}
    {{- $succeededCount = int (include "base.int.range" (list (int (include "base.int" $_succeededCountText)) 1)) }}
  {{- end }}

  {{- /* succeededIndexes（string, 可选）: 拒绝任何空白，按逗号分段并逐段解析为单个索引或 a <= b 的闭区间；全部分段通过格式校验后再校验索引上界，最后以带引号标量输出原始文本。 */ -}}
  {{- $ranges := list }}
  {{- if $succeededIndexes }}
    {{- $const := include "base.env" "" | fromYaml }}
    {{- if ne (nospace $succeededIndexes) $succeededIndexes }}
      {{- fail (printf "[definitions.successPolicyRule] succeededIndexes: must not contain whitespace, got '%s'" $succeededIndexes) }}
    {{- end }}
    {{- range $_segment := splitList "," $succeededIndexes }}
      {{- $bounds := splitList "-" $_segment }}
      {{- if gt (len $bounds) 2 }}
        {{- fail (printf "[definitions.successPolicyRule] succeededIndexes: '%s' allows at most one '-' separator" $_segment) }}
      {{- end }}
      {{- range $_bound := $bounds }}
        {{- if not (mustRegexMatch $const.TYPES.POSITIVE_INT $_bound) }}
          {{- fail (printf "[definitions.successPolicyRule] succeededIndexes: '%s' must be a non-negative integer or an 'a-b' range" $_segment) }}
        {{- end }}
      {{- end }}
      {{- $start := int (include "base.int" (index $bounds 0)) }}
      {{- $end := $start }}
      {{- if eq (len $bounds) 2 }}
        {{- $end = int (include "base.int" (index $bounds 1)) }}
        {{- if gt $start $end }}
          {{- fail (printf "[definitions.successPolicyRule] succeededIndexes: range '%s' must satisfy a <= b" $_segment) }}
        {{- end }}
      {{- end }}
      {{- $ranges = mustAppend $ranges (dict "start" $start "end" $end) }}
    {{- end }}

    {{- /* 上界: completions 缺失时按 1 处理，任一区间上端不小于上界时中断。 */ -}}
    {{- $completions := 1 }}
    {{- $_completionsRaw := include "base.get" (list . "completions") | trim }}
    {{- if $_completionsRaw }}
      {{- $completions = int (include "base.int" $_completionsRaw) }}
    {{- end }}
    {{- range $_range := $ranges }}
      {{- if ge (int $_range.end) $completions }}
        {{- fail (printf "[definitions.successPolicyRule] succeededIndexes: index '%d' must be less than completions '%d'" (int $_range.end) $completions) }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* 跨字段数量: 仅两字段同时生效时比较；按起止编号字符串排序后一次扫描合并相邻或重叠区间，得到去重后的索引总数。 */ -}}
  {{- if and $_succeededCountText $succeededIndexes }}
    {{- $items := list }}
    {{- range $_range := $ranges }}
      {{- $items = mustAppend $items (printf "%019d:%019d" (int $_range.start) (int $_range.end)) }}
    {{- end }}
    {{- $total := 0 }}
    {{- $currentStart := -1 }}
    {{- $currentEnd := -1 }}
    {{- range $_item := sortAlpha $items }}
      {{- $parts := splitList ":" $_item }}
      {{- $start := atoi (index $parts 0) }}
      {{- $end := atoi (index $parts 1) }}
      {{- if lt $currentStart 0 }}
        {{- $currentStart = $start }}
        {{- $currentEnd = $end }}
      {{- else if le $start (add1 $currentEnd) }}
        {{- if gt $end $currentEnd }}
          {{- $currentEnd = $end }}
        {{- end }}
      {{- else }}
        {{- $total = add $total (sub (add1 $currentEnd) $currentStart) }}
        {{- $currentStart = $start }}
        {{- $currentEnd = $end }}
      {{- end }}
    {{- end }}
    {{- $total = add $total (sub (add1 $currentEnd) $currentStart) }}
    {{- if gt $succeededCount $total }}
      {{- fail (printf "[definitions.successPolicyRule] succeededCount: must not exceed the %d distinct indexes in succeededIndexes, got '%d'" $total $succeededCount) }}
    {{- end }}
  {{- end }}

  {{- if $_succeededCountText }}
    {{- include "base.field" (list "succeededCount" $succeededCount "base.int") }}
  {{- end }}
  {{- if $succeededIndexes }}
    {{- include "base.field" (list "succeededIndexes" $succeededIndexes "quote") }}
  {{- end }}
{{- end }}
