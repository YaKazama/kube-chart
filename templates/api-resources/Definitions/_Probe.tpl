{{- /*
  渲染 Kubernetes Probe 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - exec (ExecAction, 四选一): 生效时委托 definitions.execAction 渲染。
    - failureThreshold (integer, 可选): 生效时以十进制整数输出。
    - grpc (GRPCAction, 四选一): 生效时委托 definitions.grpcAction 渲染。
    - httpGet (HTTPGetAction, 四选一): 生效时委托 definitions.httpGetAction 渲染。
    - initialDelaySeconds (integer, 可选): 生效时以十进制整数输出。
    - periodSeconds (integer, 可选): 生效时以十进制整数输出。
    - successThreshold (integer, 可选): 生效时以十进制整数输出。
    - tcpSocket (TCPSocketAction, 四选一): 生效时委托 definitions.tcpSocketAction 渲染。
    - terminationGracePeriodSeconds (integer, 可选): 生效时以十进制整数输出。
    - timeoutSeconds (integer, 可选): 生效时以十进制整数输出。

  边界:
    - 只输出上述字段，不包含 livenessProbe、readinessProbe、startupProbe 父键或 apiVersion/kind。
    - exec、grpc、httpGet、tcpSocket 按键是否存在判定互斥，最多一个；多个时中断。
    - 动作识别与取值经 base.get：同级 `<字段>Alias` 非空时优先于规范键，空别名回退规范键；非空别名与规范键共同参与互斥计数，规范键的 null 仍视为已提供。
    - 生效动作的值为 null 或空 map 时中断；类型既非 map 又非约定简写时中断。
    - exec 简写必须是 string array；grpc、httpGet、tcpSocket 简写必须是 string。
    - httpGet/tcpSocket 简化由 definitions.httpGetAction.fromString / definitions.tcpSocketAction.fromString 解析；httpGet 的 headers 括号内容作为单个原始字符串放入 httpHeaders，由 definitions.httpGetAction 拆分与校验。
    - integer 字段接受 int、int64、无小数 float64 与无符号十进制整数字符串；bool、带小数 float64、非整数文本、map 与 slice 中断；显式空字符串与仅空白字符串中断。
    - 子模板输出非法 YAML 时中断；子模板无输出时不产生对应字段。

  入参: 上下文 map，可包含以下字段:
    - exec                            (ExecAction, 四选一)           原生 map 或 string array
    - failureThreshold                (integer, 可选)                连续失败阈值
    - grpc                            (GRPCAction, 四选一)           原生 map 或 "[service] <port>"
    - httpGet                         (HTTPGetAction, 四选一)        原生 map 或位置化简写
    - initialDelaySeconds             (integer, 可选)                首次探测前等待秒数
    - periodSeconds                   (integer, 可选)                探测间隔秒数
    - successThreshold                (integer, 可选)                连续成功阈值
    - tcpSocket                       (TCPSocketAction, 四选一)      原生 map 或 "<host> <port>"
    - terminationGracePeriodSeconds   (integer, 可选)                探测失败后的优雅终止秒数
    - timeoutSeconds                  (integer, 可选)                探测超时秒数

  返回值: 可嵌入 Probe 位置的 YAML 字段片段；全部字段缺失时为空内容。

  示例:
    {{- include "definitions.probe" (dict "httpGet" "HTTPS example.com 8443 /health" "initialDelaySeconds" 5 "periodSeconds" 10) }}
*/ -}}
{{- define "definitions.probe" -}}
  {{- /* exec、grpc、httpGet、tcpSocket（四选一）: 经 base.get 按规范键存在或非空别名收集动作，再中断多动作，保留唯一生效动作。 */ -}}
  {{- $present := list }}
  {{- $values := dict }}
  {{- range $_action := list "exec" "grpc" "httpGet" "tcpSocket" }}
    {{- $_rawYaml := include "base.get" (list $ $_action) }}
    {{- if or (hasKey $ $_action) (ne (trim $_rawYaml) "") }}
      {{- $present = mustAppend $present $_action }}
      {{- $_ := set $values $_action $_rawYaml }}
    {{- end }}
  {{- end }}
  {{- if gt (len $present) 1 }}
    {{- fail (printf "[definitions.probe] fields: at most one of 'exec', 'grpc', 'httpGet' or 'tcpSocket' is allowed, got '%s'" (join ", " $present)) }}
  {{- end }}

  {{- /* 生效动作归一: 排除 null 与空 map 后，把 map 原样或简写解析结果作为子模板上下文。 */ -}}
  {{- $action := "" }}
  {{- $context := dict }}
  {{- if $present }}
    {{- $action = index $present 0 }}
    {{- $raw := get . $action }}
    {{- if ne (trim (get $values $action)) "" }}
      {{- $_wrapped := printf "v:\n%s" (indent 2 (get $values $action)) | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_wrapped) "true" }}
        {{- fail (printf "[definitions.probe] %s: base.get returned invalid YAML" $action) }}
      {{- end }}
      {{- $raw = index $_wrapped "v" }}
    {{- end }}
    {{- if kindIs "invalid" $raw }}
      {{- fail (printf "[definitions.probe] %s: must not be null" $action) }}
    {{- end }}

    {{- if kindIs "map" $raw }}
      {{- if not $raw }}
        {{- fail (printf "[definitions.probe] %s: must not be empty" $action) }}
      {{- end }}
      {{- $context = $raw }}

    {{- else if eq $action "exec" }}
      {{- if not (kindIs "slice" $raw) }}
        {{- fail (printf "[definitions.probe] exec: must be object or string array, got '%s'" (kindOf $raw)) }}
      {{- end }}
      {{- range $_command := $raw }}
        {{- if not (kindIs "string" $_command) }}
          {{- fail "[definitions.probe] exec: array elements must be strings" }}
        {{- end }}
      {{- end }}
      {{- $context = dict "command" $raw }}

    {{- else if eq $action "grpc" }}
      {{- $const := include "base.env" "" | fromYaml }}
      {{- if not (kindIs "string" $raw) }}
        {{- fail (printf "[definitions.probe] grpc: must be object or string, got '%s'" (kindOf $raw)) }}
      {{- end }}
      {{- $_grpc := trim $raw }}
      {{- if not (mustRegexMatch $const.K8S.GRPC_ACTION $_grpc) }}
        {{- fail "[definitions.probe] grpc: string does not match the supported format" }}
      {{- end }}
      {{- $_service := mustRegexReplaceAll $const.K8S.GRPC_ACTION $_grpc "$1" | trim }}
      {{- $_port := mustRegexReplaceAll $const.K8S.GRPC_ACTION $_grpc "$2" | trim }}
      {{- $context = dict "service" $_service "port" $_port }}

    {{- else if eq $action "httpGet" }}
      {{- $_httpGetContext := include "definitions.httpGetAction.fromString" (list $raw "definitions.probe") | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_httpGetContext) "true" }}
        {{- fail "[definitions.probe] httpGet: definitions.httpGetAction.fromString returned invalid YAML" }}
      {{- end }}
      {{- $context = $_httpGetContext }}

    {{- else }}
      {{- $_tcpSocketContext := include "definitions.tcpSocketAction.fromString" (list $raw "definitions.probe") | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_tcpSocketContext) "true" }}
        {{- fail "[definitions.probe] tcpSocket: definitions.tcpSocketAction.fromString returned invalid YAML" }}
      {{- end }}
      {{- $context = $_tcpSocketContext }}
    {{- end }}
  {{- end }}

  {{- /* 动作子模板委托: 生效动作映射到子模板并提前取得字段数据，输出位置由官方字段顺序决定。 */ -}}
  {{- $defines := dict "exec" "definitions.execAction" "grpc" "definitions.grpcAction" "httpGet" "definitions.httpGetAction" "tcpSocket" "definitions.tcpSocketAction" }}
  {{- $actionData := "" }}
  {{- if $action }}
    {{- $actionData = include "definitions.probe.render" (dict "key" $action "define" (get $defines $action) "context" $context) }}
  {{- end }}

  {{- /* exec（ExecAction）: 生效时恢复动作数据并在 exec 位置渲染。 */ -}}
  {{- if eq $action "exec" }}
    {{- $_exec := $actionData | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_exec) "true" }}
      {{- fail "[definitions.probe] exec: definitions.probe.render returned invalid YAML" }}
    {{- end }}
    {{- if $_exec }}
      {{- include "base.field" (list "exec" $_exec "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* failureThreshold（integer）: 恢复整数字段数据，非空时在 failureThreshold 位置渲染。 */ -}}
  {{- $_failureThreshold := include "definitions.probe.integer" (dict "context" . "key" "failureThreshold") }}
  {{- if $_failureThreshold }}
    {{- include "base.field" (list "failureThreshold" $_failureThreshold "base.int") }}
  {{- end }}

  {{- /* grpc（GRPCAction）: 生效时恢复动作数据并在 grpc 位置渲染。 */ -}}
  {{- if eq $action "grpc" }}
    {{- $_grpc := $actionData | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_grpc) "true" }}
      {{- fail "[definitions.probe] grpc: definitions.probe.render returned invalid YAML" }}
    {{- end }}
    {{- if $_grpc }}
      {{- include "base.field" (list "grpc" $_grpc "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* httpGet（HTTPGetAction）: 生效时恢复动作数据并在 httpGet 位置渲染。 */ -}}
  {{- if eq $action "httpGet" }}
    {{- $_httpGet := $actionData | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_httpGet) "true" }}
      {{- fail "[definitions.probe] httpGet: definitions.probe.render returned invalid YAML" }}
    {{- end }}
    {{- if $_httpGet }}
      {{- include "base.field" (list "httpGet" $_httpGet "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* initialDelaySeconds（integer）: 恢复整数字段数据，非空时在 initialDelaySeconds 位置渲染。 */ -}}
  {{- $_initialDelaySeconds := include "definitions.probe.integer" (dict "context" . "key" "initialDelaySeconds") }}
  {{- if $_initialDelaySeconds }}
    {{- include "base.field" (list "initialDelaySeconds" $_initialDelaySeconds "base.int") }}
  {{- end }}

  {{- /* periodSeconds（integer）: 恢复整数字段数据，非空时在 periodSeconds 位置渲染。 */ -}}
  {{- $_periodSeconds := include "definitions.probe.integer" (dict "context" . "key" "periodSeconds") }}
  {{- if $_periodSeconds }}
    {{- include "base.field" (list "periodSeconds" $_periodSeconds "base.int") }}
  {{- end }}

  {{- /* successThreshold（integer）: 恢复整数字段数据，非空时在 successThreshold 位置渲染。 */ -}}
  {{- $_successThreshold := include "definitions.probe.integer" (dict "context" . "key" "successThreshold") }}
  {{- if $_successThreshold }}
    {{- include "base.field" (list "successThreshold" $_successThreshold "base.int") }}
  {{- end }}

  {{- /* tcpSocket（TCPSocketAction）: 生效时恢复动作数据并在 tcpSocket 位置渲染。 */ -}}
  {{- if eq $action "tcpSocket" }}
    {{- $_tcpSocket := $actionData | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_tcpSocket) "true" }}
      {{- fail "[definitions.probe] tcpSocket: definitions.probe.render returned invalid YAML" }}
    {{- end }}
    {{- if $_tcpSocket }}
      {{- include "base.field" (list "tcpSocket" $_tcpSocket "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* terminationGracePeriodSeconds（integer）: 恢复整数字段数据，非空时在 terminationGracePeriodSeconds 位置渲染。 */ -}}
  {{- $_terminationGracePeriodSeconds := include "definitions.probe.integer" (dict "context" . "key" "terminationGracePeriodSeconds") }}
  {{- if $_terminationGracePeriodSeconds }}
    {{- include "base.field" (list "terminationGracePeriodSeconds" $_terminationGracePeriodSeconds "base.int") }}
  {{- end }}

  {{- /* timeoutSeconds（integer）: 恢复整数字段数据，非空时在 timeoutSeconds 位置渲染。 */ -}}
  {{- $_timeoutSeconds := include "definitions.probe.integer" (dict "context" . "key" "timeoutSeconds") }}
  {{- if $_timeoutSeconds }}
    {{- include "base.field" (list "timeoutSeconds" $_timeoutSeconds "base.int") }}
  {{- end }}
{{- end }}


{{- /*
  处理单个动作子模板数据。

  行为:
    - 以给定上下文调用子模板，恢复 YAML 后排除解析错误。
    - 子模板结果非空时返回其 YAML 文本。

  边界:
    - 只处理单个动作的委托数据，不调用 base.field，不输出字段，不负责互斥判定、形态归一或字段生效条件。
    - 子模板输出非法 YAML 时中断；空结果返回空字符串。

  入参: 上下文 map，恒含以下字段:
    - key     (string, 必填) 动作键名，仅用于失败路径
    - define  (string, 必填) 子模板名
    - context (map, 必填)    子模板上下文

  返回值: 动作字段数据 YAML 文本；子模板无输出时为空字符串。

  示例:
    {{- include "definitions.probe.render" (dict "key" "tcpSocket" "define" "definitions.tcpSocketAction" "context" (dict "port" 8080)) }}
*/ -}}
{{- define "definitions.probe.render" -}}
  {{- $raw := include .define .context }}
  {{- $_rendered := $raw | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
    {{- fail (printf "[definitions.probe] %s: invalid YAML output from %s" .key .define) }}
  {{- end }}
  {{- if $_rendered }}
    {{- $raw }}
  {{- end }}
{{- end }}


{{- /*
  处理 Probe 的单个 integer 字段数据。

  行为:
    - 通过 base.get 取值并 trim；缺失或 null 时返回空字符串，显式空字符串与仅空白字符串中断。
    - 回读原生 YAML 标量，接受 int、int64、无小数 float64 与无符号十进制整数字符串，交由 base.int 归一化并返回十进制整数文本。

  边界:
    - 只处理单个阈值字段数据，不调用 base.field，不输出字段，不负责字段顺序或默认值。
    - bool、带小数 float64、非整数文本、map 与 slice 中断。

  入参: 上下文 map，恒含以下字段:
    - context (map, 必填)    字段来源上下文
    - key     (string, 必填) 字段名，仅用于失败路径

  返回值: 十进制整数字符串；字段缺失或为空时为空字符串。

  示例:
    {{- include "definitions.probe.integer" (dict "context" . "key" "periodSeconds") }}
*/ -}}
{{- define "definitions.probe.integer" -}}
  {{- $_raw := include "base.get" (list .context .key (dict "allowEmpty" false)) | trim }}
  {{- if $_raw }}
    {{- $_parsed := fromYaml (printf "v: %s" $_raw) }}
    {{- if eq (include "base.isFromYamlError" $_parsed) "true" }}
      {{- fail (printf "[definitions.probe] %s: must be integer, got '%s'" .key $_raw) }}
    {{- end }}

    {{- $_value := $_parsed.v }}
    {{- $_kind := kindOf $_value }}
    {{- if not (has $_kind (list "int" "int64" "float64" "string")) }}
      {{- fail (printf "[definitions.probe] %s: must be integer, got '%v' (kind: %s)" .key $_value $_kind) }}
    {{- end }}

    {{- include "base.int" $_value }}
  {{- end }}
{{- end }}
