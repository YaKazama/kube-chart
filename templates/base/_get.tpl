{{- /*
  从多层上下文按点分路径安全取值。

  行为:
    - 按 上下文自身 > .Context > .Values > .Values.global 的优先级取值。
    - 每个数据源内部，非空同级 <叶子>Alias 先于规范键生效，空别名回退规范键；别名不跨数据源。
    - 标量取首个非空值（显式 null 视为空）；Map 和 slice 按合并模式跨数据源合并，并支持必填校验与类型转换。
    - basic 分支的整数值 float64 以十进制整数文本序列化，避免科学计数法；其他标量保持 YAML 序列化。
    - 调试模式输出取值过程。

  合并模式:
    - Map: "left"(默认) 保留高优先级值并由低优先级补缺；"right" 由低优先级覆盖高优先级。
    - List: "concat"(默认) 按数据源顺序拼接并去重；"replace" 用后命中的非空 list 替换累计结果。

  入参: list [上下文, 点分路径, 强制类型, 合并模式, 必填校验, 别名, 调试]；前两项必填，后五项可选。

  边界: 只处理取值、合并与序列化；不定义字段默认值或业务校验规则。

  返回值: 可由 fromYaml 解析的 YAML 字符串。

  示例:
    {{- $val := include "base.get" (list . "image.repository") | fromYaml }}
    {{- $repo := include "base.get" (list . "image.repository" "toString" "" true) | fromYaml }}
    {{- $repo := include "base.get" (list . "image.repository" "toString" "" true false) | fromYaml }}
    {{- $labels := include "base.get" (list . "labels" "" "right") | fromYaml }}
*/ -}}
{{- define "base.get" -}}
  {{- /* Step 1: 参数校验 */}}
  {{- if not (kindIs "slice" .) }}
    {{- fail "[base.get] parameter must be slice type" }}
  {{- end }}
  {{- if lt (len .) 2 }}
    {{- fail (printf "[base.get] at least 2 parameters required (context, dot-path), got '%d'" (len .)) }}
  {{- end }}

  {{- /* Step 2: 解析参数 */}}
  {{- $root := index . 0 }}
  {{- $keyPath := index . 1 }}
  {{- $type := "" }}
  {{- $mergeMode := "left" }}
  {{- $required := false }}
  {{- $alias := true }}
  {{- $debug := false }}

  {{- if ge (len .) 3 }}
    {{- $type = index . 2 }}
  {{- end }}
  {{- if ge (len .) 4 }}
    {{- $mergeMode = index . 3 }}
  {{- end }}
  {{- if ge (len .) 5 }}
    {{- $required = index . 4 }}
  {{- end }}
  {{- if ge (len .) 6 }}
    {{- $alias = index . 5 }}
  {{- end }}
  {{- if ge (len .) 7 }}
    {{- $debug = index . 6 }}
  {{- end }}

  {{- if not (kindIs "bool" $alias) }}
    {{- fail (printf "[base.get] alias: expected bool type, got '%v' (kind: %s)" $alias (kindOf $alias)) }}
  {{- end }}

  {{- /* Step 3: 点分路径拆解，别名只作用于叶子同级键 */ -}}
  {{- $keys := splitList "." $keyPath }}
  {{- $leaf := mustLast $keys }}
  {{- $parentKeys := mustInitial $keys }}
  {{- $aliasKey := printf "%sAlias" $leaf }}
  {{- $aliasEnabled := and $alias (not (hasSuffix "Alias" $leaf)) }}

  {{- if $debug }}
    {{- printf "DEBUG[base.get]: keyPath='%s', keys='%v', aliasKey='%s', aliasEnabled='%v', type='%s', mergeMode='%s', required='%v'\n" $keyPath $keys $aliasKey $aliasEnabled $type $mergeMode $required }}
  {{- end }}

  {{- /* Step 4: 初始化状态变量 */}}
  {{- $res := "" }}
  {{- $slices := list }}
  {{- $maps := dict }}
  {{- $firstType := "" }}
  {{- $done := false }}

  {{- /* Step 5: 构建数据源列表（优先级从高到低）。数据源: 上下文自身 > .Context > .Values > .Values.global */}}
  {{- $direct := $root }}
  {{- $ctx := dict }}
  {{- $values := dict }}
  {{- $global := dict }}

  {{- if kindIs "map" $root }}
    {{- $ctx = get $root "Context" | default dict }}
    {{- $values = get $root "Values" | default dict }}
    {{- if kindIs "map" $values }}
      {{- $global = get $values "global" | default dict }}
    {{- end }}
  {{- end }}
  {{- $sources := list $direct $ctx $values $global }}

  {{- /* Step 6: 遍历数据源，按优先级取值并合并 */}}
  {{- range $sources }}
    {{- if $done }}
      {{- continue }}
    {{- end }}

    {{- /* 6.1 定位叶子父级 Map */}}
    {{- $parent := . }}
    {{- $isMissing := false }}
    {{- range $k := $parentKeys }}
      {{- if not $isMissing }}
        {{- if kindIs "map" $parent }}
          {{- if hasKey $parent $k }}
            {{- $parent = get $parent $k }}
          {{- else }}
            {{- $isMissing = true }}
          {{- end }}
        {{- else }}
          {{- $isMissing = true }}
        {{- end }}
      {{- end }}
    {{- end }}

    {{- /* 6.2 取同级有效值: 非空别名优先，否则规范键 */}}
    {{- $canonicalVal := "" }}
    {{- $aliasVal := "" }}
    {{- $val := "" }}
    {{- $found := false }}
    {{- if and (not $isMissing) (kindIs "map" $parent) }}
      {{- if and $aliasEnabled (hasKey $parent $aliasKey) }}
        {{- $aliasVal = get $parent $aliasKey }}
        {{- if kindIs "string" $aliasVal }}
          {{- $found = ne $aliasVal "" }}
        {{- else if or (kindIs "map" $aliasVal) (kindIs "slice" $aliasVal) }}
          {{- $found = gt (len $aliasVal) 0 }}
        {{- else if not (kindIs "invalid" $aliasVal) }}
          {{- $found = true }}
        {{- end }}
        {{- if $found }}
          {{- $val = $aliasVal }}
        {{- end }}
      {{- end }}
      {{- if and (not $found) (hasKey $parent $leaf) }}
        {{- $canonicalVal = get $parent $leaf }}
        {{- $val = $canonicalVal }}
        {{- $found = true }}
      {{- end }}
    {{- end }}
    {{- if not $found }}
      {{- continue }}
    {{- end }}

    {{- if $debug }}
      {{- printf "DEBUG[base.get]: source='%v', alias='%v', canonical='%v', effective='%v' (kind='%s')\n" . $aliasVal $canonicalVal $val (kindOf $val) }}
    {{- end }}

    {{- /* 6.3 类型分类 */}}
    {{- $currentType := "" }}
    {{- if kindIs "map" $val }}
      {{- $currentType = "map" }}
    {{- else if kindIs "slice" $val }}
      {{- $currentType = "slice" }}
    {{- else }}
      {{- $currentType = "basic" }}
    {{- end }}

    {{- /* 6.4 处理第一个有效值 */}}
    {{- if not $firstType }}
      {{- if eq $currentType "basic" }}
        {{- /* 标量空值（包括显式 YAML null）不命中，继续回溯低优先级数据源。 */ -}}
        {{- if or (kindIs "invalid" $val) (and (kindIs "string" $val) (eq $val "")) }}
          {{- continue }}
        {{- end }}
        {{- $res = $val }}
        {{- $firstType = "basic" }}
        {{- $done = true }}
        {{- if $debug }}
          {{- printf "DEBUG[base.get]: basic type assigned: res='%v'\n" $res }}
        {{- end }}
      {{- else if eq $currentType "slice" }}
        {{- $slices = mustDeepCopy $val }}
        {{- $firstType = "slice" }}
        {{- if $debug }}
          {{- printf "DEBUG[base.get]: slice type assigned: slices='%v'\n" $slices }}
        {{- end }}
      {{- else if eq $currentType "map" }}
        {{- $maps = mustDeepCopy $val }}
        {{- $firstType = "map" }}
        {{- if $debug }}
          {{- printf "DEBUG[base.get]: map type assigned: maps='%v'\n" $maps }}
        {{- end }}
      {{- end }}

    {{- /* 6.5 处理后续同类型值（合并模式） */}}
    {{- else if eq $currentType $firstType }}
      {{- if eq $currentType "slice" }}
        {{- if gt (len $val) 0 }}
          {{- if eq $mergeMode "replace" }}
            {{- $slices = mustDeepCopy $val }}
          {{- else }}
            {{- $slices = concat $slices $val | mustUniq }}
          {{- end }}
          {{- if $debug }}
            {{- printf "DEBUG[base.get]: slice merged: slices='%v'\n" $slices }}
          {{- end }}
        {{- end }}
      {{- else if eq $currentType "map" }}
        {{- if gt (len $val) 0 }}
          {{- if eq $mergeMode "right" }}
            {{- $maps = mustMergeOverwrite $maps (mustDeepCopy $val) }}
          {{- else }}
            {{- $maps = mustMerge $maps (mustDeepCopy $val) }}
          {{- end }}
          {{- if $debug }}
            {{- printf "DEBUG[base.get]: map merged: maps='%v'\n" $maps }}
          {{- end }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* Step 7: 必填校验 */}}
  {{- if $required }}
    {{- $isEmpty := true }}
    {{- if eq $firstType "basic" }}
      {{- $isEmpty = false }}
      {{- if and (kindIs "string" $res) (eq $res "") }}
        {{- $isEmpty = true }}
      {{- end }}
    {{- else if eq $firstType "slice" }}
      {{- if gt (len $slices) 0 }}
        {{- $isEmpty = false }}
      {{- end }}
    {{- else if eq $firstType "map" }}
      {{- if gt (len $maps) 0 }}
        {{- $isEmpty = false }}
      {{- end }}
    {{- end }}
    {{- if $isEmpty }}
      {{- fail (printf "[base.get] '%s': required field is missing or empty" $keyPath) }}
    {{- end }}
  {{- end }}

  {{- /* Step 8: 类型转换 */}}
  {{- $finalType := $firstType }}
  {{- if and $type (eq $type "toStrings") }}
    {{- if eq $finalType "basic" }}
      {{- $slices = list (toString $res) }}
      {{- $finalType = "slice" }}
    {{- else if eq $finalType "slice" }}
      {{- $slices = toStrings $slices }}
    {{- end }}
  {{- else if eq $firstType "basic" }}
    {{- if eq $type "int" }}
      {{- $res = int $res }}
    {{- else if eq $type "int64" }}
      {{- $res = int64 $res }}
    {{- else if eq $type "float64" }}
      {{- $res = float64 $res }}
    {{- else if eq $type "atoi" }}
      {{- $res = atoi $res }}
    {{- else if eq $type "toString" }}
      {{- $res = toString $res }}
    {{- else if eq $type "toDecimal" }}
      {{- $res = toDecimal $res }}
    {{- else if eq $type "quote" }}
      {{- $res = quote $res }}
    {{- else if eq $type "squote" }}
      {{- $res = squote $res }}
    {{- end }}
  {{- end }}

  {{- if $debug }}
    {{- printf "DEBUG[base.get]: finalType='%s', res='%v', slices='%v', maps='%v'\n" $finalType $res $slices $maps }}
  {{- end }}

  {{- /* Step 9: basic 分支的整数值 float64 输出十进制整数，其他结果使用 toYamlPretty */}}
  {{- if eq $finalType "basic" }}
    {{- if and (kindIs "float64" $res) (eq $res (floor $res)) (ge $res -9223372036854775808.0) (lt $res 9223372036854775808.0) }}
      {{- printf "%.0f" $res }}
    {{- else }}
      {{- toYamlPretty $res }}
    {{- end }}
  {{- else if eq $finalType "slice" }}
    {{- toYamlPretty $slices }}
  {{- else if eq $finalType "map" }}
    {{- toYamlPretty $maps }}
  {{- else }}
    {{- "" }}
  {{- end }}
{{- end }}
