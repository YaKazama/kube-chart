{{- /*
  从多层上下文按点分路径安全取值。

  行为:
    - 按 上下文自身 > .Context > .Values > .Values.global 的优先级取值。
    - 每个数据源内部，按 _alias 映射表项 > 非空同级 <叶子>Alias > 规范键的顺序取值；_alias 表项候选全部为空或缺失时回退 <叶子>Alias，再回退规范键；别名不跨数据源。
    - _alias 是数据源根上的保留键（读取其自身或其内部路径时不派生隐式别名），键为相对该数据源的规范点分路径，值为候选路径 string 或 string 列表；候选按顺序单跳解析，不再套用 _alias 或派生 <叶子>Alias。
    - 映射表或表项非法（非 map、非 string/list、空字符串、空列表、非法路径）时立即中断；_alias 仅作用于当前数据源，不跨调用链透传。
    - 标量取首个非空值（显式 null 视为空）；Map 和 slice 按合并模式跨数据源合并，并支持必填校验与类型转换。
    - basic 分支的整数值 float64 以十进制整数文本序列化，避免科学计数法；其他标量保持 YAML 序列化。
    - allowEmpty 为 false 时，去除首尾空白后为空的 string 叶子值按未命中处理并记录；遍历结束后仅记录到显式空字符串而最终无值时中断。
    - 调试模式输出取值过程，包含 _alias 命中项、候选序号与最终命中数据源。

  合并模式:
    - Map: "left"(默认) 保留高优先级值并由低优先级补缺；"right" 由低优先级覆盖高优先级。
    - List: "concat"(默认) 按数据源顺序拼接并去重；"replace" 用后命中的非空 list 替换累计结果。
    - 合并模式为空时按目标类型选择默认值；非空时必须是目标类型的合法值，否则中断。

  入参: list [上下文, 点分路径, (dict 选项)]；前两项必填，选项 dict 可省略，省略等价于空 dict。
    - 选项键严格为 type、allowEmpty、required、alias、mergeMode、debug，大小写敏感；出现未知键时中断。
    - type: 空字符串或 int、int64、float64、atoi、toString、toStrings、toDecimal、quote、squote。
    - allowEmpty、required、alias、debug: bool，默认分别为 true、false、true、false。
    - mergeMode: 空字符串或 map 的 left/right、list 的 concat/replace。
    - 业务模板必须对规格定义为必填的字段传 required=true，对可选字段使用默认 false；不得用 false 规避必填语义。

  边界: 只处理取值、合并与序列化；不定义字段默认值或业务校验规则；allowEmpty 只影响显式空字符串的追踪与失败，不改变其他字段类型的空值语义。

  返回值: 可由 fromYaml 解析的 YAML 字符串。

  示例:
    {{- $val := include "base.get" (list . "image.repository") | fromYaml }}
    {{- $repo := include "base.get" (list . "image.repository" (dict "type" "toString")) | fromYaml }}
    {{- $labels := include "base.get" (list . "labels" (dict "mergeMode" "right")) | fromYaml }}
    {{- $replicas := include "base.get" (list . "replicas" (dict "allowEmpty" false)) | fromYaml }}
    {{- $name := include "base.get" (list . "name" (dict "required" true)) | fromYaml }}
    {{- $internal := include "base.get" (list . "_kind" (dict "alias" false)) | fromYaml }}
*/ -}}
{{- define "base.get" -}}
  {{- /* Step 1: 参数校验 */}}
  {{- if not (kindIs "slice" .) }}
    {{- fail "[base.get] parameter must be slice type" }}
  {{- end }}
  {{- if lt (len .) 2 }}
    {{- fail (printf "[base.get] at least 2 parameters required (context, dot-path), got '%d'" (len .)) }}
  {{- end }}
  {{- if gt (len .) 3 }}
    {{- fail (printf "[base.get] at most 3 parameters allowed, got '%d'" (len .)) }}
  {{- end }}

  {{- /* Step 2: 解析选项 dict */}}
  {{- $root := index . 0 }}
  {{- $keyPath := index . 1 }}
  {{- $opts := dict "type" "" "allowEmpty" true "required" false "alias" true "mergeMode" "" "debug" false }}

  {{- if ge (len .) 3 }}
    {{- $input := index . 2 }}
    {{- if not (kindIs "map" $input) }}
      {{- fail (printf "[base.get] options: expected dict type, got '%v' (kind: %s)" $input (kindOf $input)) }}
    {{- end }}
    {{- range $k, $v := $input }}
      {{- if not (hasKey $opts $k) }}
        {{- fail (printf "[base.get] options: unknown key '%s' with value '%v' (kind: %s)" $k $v (kindOf $v)) }}
      {{- end }}
      {{- $_ := set $opts $k $v }}
    {{- end }}
  {{- end }}

  {{- $type := get $opts "type" }}
  {{- $allowEmpty := get $opts "allowEmpty" }}
  {{- $required := get $opts "required" }}
  {{- $alias := get $opts "alias" }}
  {{- $mergeMode := get $opts "mergeMode" }}
  {{- $debug := get $opts "debug" }}
  {{- $empty := not $allowEmpty }}

  {{- if not (kindIs "string" $keyPath) }}
    {{- fail (printf "[base.get] dot-path: expected string type, got '%v' (kind: %s)" $keyPath (kindOf $keyPath)) }}
  {{- end }}
  {{- if eq $keyPath "" }}
    {{- fail "[base.get] dot-path: must not be empty" }}
  {{- end }}
  {{- if not (kindIs "string" $type) }}
    {{- fail (printf "[base.get] type: expected string type, got '%v' (kind: %s)" $type (kindOf $type)) }}
  {{- end }}
  {{- if and $type (not (has $type (list "int" "int64" "float64" "atoi" "toString" "toStrings" "toDecimal" "quote" "squote"))) }}
    {{- fail (printf "[base.get] type: unknown type '%s', expected one of: int, int64, float64, atoi, toString, toStrings, toDecimal, quote, squote" $type) }}
  {{- end }}
  {{- if not (kindIs "bool" $allowEmpty) }}
    {{- fail (printf "[base.get] allowEmpty: expected bool type, got '%v' (kind: %s)" $allowEmpty (kindOf $allowEmpty)) }}
  {{- end }}
  {{- if not (kindIs "bool" $required) }}
    {{- fail (printf "[base.get] required: expected bool type, got '%v' (kind: %s)" $required (kindOf $required)) }}
  {{- end }}
  {{- if not (kindIs "bool" $alias) }}
    {{- fail (printf "[base.get] alias: expected bool type, got '%v' (kind: %s)" $alias (kindOf $alias)) }}
  {{- end }}
  {{- if not (kindIs "string" $mergeMode) }}
    {{- fail (printf "[base.get] mergeMode: expected string type, got '%v' (kind: %s)" $mergeMode (kindOf $mergeMode)) }}
  {{- end }}
  {{- if and $mergeMode (not (has $mergeMode (list "left" "right" "concat" "replace"))) }}
    {{- fail (printf "[base.get] mergeMode: '%s' is not valid, expected one of: left, right, concat, replace" $mergeMode) }}
  {{- end }}
  {{- if not (kindIs "bool" $debug) }}
    {{- fail (printf "[base.get] debug: expected bool type, got '%v' (kind: %s)" $debug (kindOf $debug)) }}
  {{- end }}

  {{- /* Step 3: 点分路径拆解，别名只作用于叶子同级键 */ -}}
  {{- $keys := splitList "." $keyPath }}
  {{- $leaf := mustLast $keys }}
  {{- $parentKeys := mustInitial $keys }}
  {{- $aliasKey := printf "%sAlias" $leaf }}
  {{- $aliasEnabled := and $alias (not (hasSuffix "Alias" $leaf)) (not (has "_alias" $keys)) }}

  {{- if $debug }}
    {{- printf "DEBUG[base.get]: keyPath='%s', keys='%v', aliasKey='%s', aliasEnabled='%v', type='%s', empty='%v', required='%v', alias='%v', mergeMode='%s'\n" $keyPath $keys $aliasKey $aliasEnabled $type $empty $required $alias $mergeMode }}
  {{- end }}

  {{- /* Step 4: 初始化状态变量 */}}
  {{- $res := "" }}
  {{- $slices := list }}
  {{- $maps := dict }}
  {{- $firstType := "" }}
  {{- $done := false }}
  {{- $emptyStringSeen := false }}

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
    {{- $source := . }}
    {{- $aliasTableSeen := and $aliasEnabled (kindIs "map" $source) (hasKey $source "_alias") }}
    {{- $explicitAliasHit := false }}
    {{- $explicitAliasVal := "" }}
    {{- $explicitAliasIndex := 0 }}

    {{- /* 6.0 解析数据源根上的 _alias 映射表项（先于同级 <叶子>Alias） */}}
    {{- if $aliasTableSeen }}
      {{- $aliasTable := get $source "_alias" }}
      {{- if not (kindIs "map" $aliasTable) }}
        {{- fail (printf "[base.get] _alias: expected map type, got '%v' (kind: %s)" $aliasTable (kindOf $aliasTable)) }}
      {{- end }}
      {{- if hasKey $aliasTable $keyPath }}
        {{- $entry := get $aliasTable $keyPath }}
        {{- if not (or (kindIs "string" $entry) (kindIs "slice" $entry)) }}
          {{- fail (printf "[base.get] _alias['%s']: expected string or string list, got '%v' (kind: %s)" $keyPath $entry (kindOf $entry)) }}
        {{- end }}
        {{- $candidates := ternary (list $entry) $entry (kindIs "string" $entry) }}
        {{- if eq (len $candidates) 0 }}
          {{- fail (printf "[base.get] _alias['%s']: candidate list must not be empty" $keyPath) }}
        {{- end }}
        {{- range $i, $candidate := $candidates }}
          {{- if not (kindIs "string" $candidate) }}
            {{- fail (printf "[base.get] _alias['%s']: candidate must be string, got '%v' (kind: %s)" $keyPath $candidate (kindOf $candidate)) }}
          {{- end }}
          {{- $candidateKeys := splitList "." $candidate }}
          {{- if or (ne (trim $candidate) $candidate) (has "" $candidateKeys) }}
            {{- fail (printf "[base.get] _alias['%s']: invalid candidate path '%s'" $keyPath $candidate) }}
          {{- end }}
          {{- if $explicitAliasHit }}
            {{- continue }}
          {{- end }}
          {{- $candidateParent := $source }}
          {{- range $ck := mustInitial $candidateKeys }}
            {{- if kindIs "map" $candidateParent }}
              {{- $candidateParent = get $candidateParent $ck }}
            {{- else }}
              {{- $candidateParent = dict }}
            {{- end }}
          {{- end }}
          {{- $candidateLeaf := mustLast $candidateKeys }}
          {{- if and (kindIs "map" $candidateParent) (hasKey $candidateParent $candidateLeaf) }}
            {{- $cv := get $candidateParent $candidateLeaf }}
            {{- if and $empty (kindIs "string" $cv) (eq (trim $cv) "") }}
              {{- $emptyStringSeen = true }}
            {{- else if not (or (kindIs "invalid" $cv) (and (kindIs "string" $cv) (eq $cv "")) (and (or (kindIs "map" $cv) (kindIs "slice" $cv)) (eq (len $cv) 0))) }}
              {{- $explicitAliasHit = true }}
              {{- $explicitAliasVal = $cv }}
              {{- $explicitAliasIndex = add $i 1 }}
            {{- end }}
          {{- end }}
        {{- end }}
      {{- end }}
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

    {{- /* 6.2 取同级有效值: _alias 表项优先，其次非空 <叶子>Alias，否则规范键 */}}
    {{- $canonicalVal := "" }}
    {{- $aliasVal := "" }}
    {{- $val := "" }}
    {{- $found := false }}
    {{- if $explicitAliasHit }}
      {{- $found = true }}
      {{- $val = $explicitAliasVal }}
    {{- else if and (not $isMissing) (kindIs "map" $parent) }}
      {{- if and $aliasEnabled (hasKey $parent $aliasKey) }}
        {{- $aliasVal = get $parent $aliasKey }}
        {{- if and $empty (kindIs "string" $aliasVal) (eq (trim $aliasVal) "") }}
          {{- $emptyStringSeen = true }}
        {{- else if kindIs "string" $aliasVal }}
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
        {{- if and $empty (kindIs "string" $canonicalVal) (eq (trim $canonicalVal) "") }}
          {{- $emptyStringSeen = true }}
        {{- else }}
          {{- $val = $canonicalVal }}
          {{- $found = true }}
        {{- end }}
      {{- end }}
    {{- end }}
    {{- if not $found }}
      {{- continue }}
    {{- end }}

    {{- if $debug }}
      {{- if $aliasTableSeen }}
        {{- printf "DEBUG[base.get]: _alias key='%s', hit='%v', candidateIndex='%d', source='%v'\n" $keyPath $explicitAliasHit $explicitAliasIndex $source }}
      {{- end }}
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
        {{- if and $mergeMode (not (has $mergeMode (list "concat" "replace"))) }}
          {{- fail (printf "[base.get] mergeMode: '%s' is not valid for list, expected concat or replace" $mergeMode) }}
        {{- end }}
        {{- $slices = mustDeepCopy $val }}
        {{- $firstType = "slice" }}
        {{- if $debug }}
          {{- printf "DEBUG[base.get]: slice type assigned: slices='%v'\n" $slices }}
        {{- end }}
      {{- else if eq $currentType "map" }}
        {{- if and $mergeMode (not (has $mergeMode (list "left" "right"))) }}
          {{- fail (printf "[base.get] mergeMode: '%s' is not valid for map, expected left or right" $mergeMode) }}
        {{- end }}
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
            {{- $slices = concat $slices (mustDeepCopy $val) | mustUniq }}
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
            {{- /* left: 低优先级值作为基底，已累计的高优先级值作为覆盖方。 */ -}}
            {{- $maps = mustMergeOverwrite (mustDeepCopy $val) (mustDeepCopy $maps) }}
          {{- end }}
          {{- if $debug }}
            {{- printf "DEBUG[base.get]: map merged: maps='%v'\n" $maps }}
          {{- end }}
        {{- end }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* Step 7: 显式空字符串校验 */}}
  {{- if and $empty $emptyStringSeen (eq $firstType "") }}
    {{- fail (printf "[base.get] '%s': explicit empty string is not allowed" $keyPath) }}
  {{- end }}

  {{- /* Step 8: 必填校验 */}}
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

  {{- /* Step 9: 类型转换 */}}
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

  {{- /* Step 10: basic 分支的整数值 float64 输出十进制整数，其他结果使用 toYamlPretty */}}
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
