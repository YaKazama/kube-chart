{{- /*
  渲染 Kubernetes Container 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - args                 (string array, 可选): 非空数组时按数组输出。
    - command              (string array, 可选): 同 args。
    - env                  (EnvVar array, 可选): envFileRefs 与 env 合并，原生条目优先，逐项委托 definitions.envVar。
    - envFrom              (EnvFromSource array, 可选): envFromFileRefs 与 envFrom 合并，原生条目优先；map 与 string 元素原样逐项委托 definitions.envFromSource，字符串简写由该子模板解析。
    - image                (string, 必填): imageFileRefs 与 image 按 string coalesce 合并，原生非空值优先；最终为空时中断。
    - imagePullPolicy      (string, 可选): 按 Always、Never、IfNotPresent 枚举校验后以带引号标量输出。
    - lifecycle            (Lifecycle, 可选): 非空 map 时注入同源 os 后委托 definitions.lifecycle。
    - livenessProbe        (Probe, 可选): 非空 map 时委托 definitions.probe。
    - name                 (string, 必填): 按 DNS_LABEL 校验后以带引号标量输出。
    - ports                (ContainerPort array, 可选): 元素可为简写 string 或 map，逐项委托 definitions.containerPort。
    - readinessProbe       (Probe, 可选): 非空 map 时委托 definitions.probe。
    - resizePolicy         (ContainerResizePolicy array, 可选): 元素可为简写 string 或 map，逐项委托 definitions.containerResizePolicy。
    - resources            (ResourceRequirements, 可选): resourcesFileRefs 与 resources 按 map 规则递归合并，原生键优先；非空 map 时委托 definitions.resourceRequirements。
    - restartPolicy        (string, 可选): 按 Always、OnFailure、Never 枚举校验后以带引号标量输出。
    - restartPolicyRules   (ContainerRestartRule array, 可选): 元素可为简写 string 或 map，逐项委托 definitions.containerRestartRule。
    - securityContext      (SecurityContext, 可选): 非空 map 时注入同源 os 后委托 definitions.securityContext。
    - startupProbe         (Probe, 可选): 非空 map 时委托 definitions.probe。
    - stdin                (boolean, 可选): 大小写不敏感归一化为小写布尔值；空值、null、空字符串与仅空白视为未设置并省略，显式 false 也输出。
    - stdinOnce            (boolean, 可选): 同 stdin。
    - terminationMessagePath (string, 可选): 非空时以带引号标量输出。
    - terminationMessagePolicy (string, 可选): 按 File、FallbackToLogsOnError 枚举校验后以带引号标量输出。
    - tty                  (boolean, 可选): 同 stdin。
    - volumeDevices        (VolumeDevice array, 可选): 元素可为简写 string 或 map，string 归一化后逐项委托 definitions.volumeDevice；完全重复项去重。
    - volumeMounts         (VolumeMount array, 可选): 元素可为简写 string 或 map，逐项委托 definitions.volumeMount。
    - workingDir           (string, 可选): 非空时以带引号标量输出。

  引用字段合并:
    - imageFileRefs、envFileRefs、envFromFileRefs、resourcesFileRefs 为 slice。
    - 同类 *FileRefs 作为低优先级来源向对应原生字段合并，原生字段优先；map 递归合并，array 原生条目在前并去重，string 使用 coalesce。
    - imageFileRefs 的解析结果只接受 string；解析结果为 map 或其他非 string 值时中断。

  边界:
    - 只输出当前层字段，不输出 containers 父键、apiVersion 或 kind；name 与 image 必填，模板恒有输出。
    - 上下文为展开后的单个容器字段 map，与 os、Files、Values、Context 同层，不要求 containers 包装键。
    - os 只注入给 definitions.securityContext 和 definitions.lifecycle，本模板不解析其内容。
    - 字符串字段缺失、为 null、为空字符串或只含空白时按未提供处理，跳过输出。
    - 字符串字段不是 string 时由 base.string.normalize 中断，不做类型归一化。
    - 枚举输入大小写不敏感，统一归一化为官方值后由 base.field 按大小写敏感校验并输出；未命中时由 base.string.enum 中断并给出合法范围。
    - *FileRefs 的 filePath 必填、必须是 Chart 内相对路径且不得逃逸根目录；字段值为 null 或 ~ 时中断，由 base.fileRefs 负责。
    - 数组字段非 array 时中断；元素除 ports、resizePolicy、restartPolicyRules、volumeDevices 与 volumeMounts 允许 string 简写外必须为对象；委托结果为空时剔除该项，全部为空时不输出该字段。
    - base.get 默认开启别名识别，因此各字段同级 <字段>Alias 隐式生效；除上述字段及其同级别名以外的入参字段静默忽略，不输出 status。

  入参: 上下文 map，由 core.podSpec 传入容器字段并注入同源 os 与 Files、Values、Context。

  返回值: 可嵌入 containers 或 initContainers 元素下的 Container YAML 字段片段。

  示例:
    {{- include "definitions.container" (dict "name" "app" "image" "nginx:1.27") }}
      // image: "nginx:1.27"
      // name: "app"
*/ -}}
{{- define "definitions.container" -}}

  {{- /* args（string array, 可选）: 非空数组时按数组输出。 */ -}}
  {{- $_args := include "base.get" (list . "args") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_args) "true" }}
    {{- fail "[definitions.container] args: must be array type" }}
  {{- end }}
  {{- if $_args }}
    {{- include "base.field" (list "args" $_args "base.slice") }}
  {{- end }}

  {{- /* command（string array, 可选）: 非空数组时按数组输出。 */ -}}
  {{- $_command := include "base.get" (list . "command") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_command) "true" }}
    {{- fail "[definitions.container] command: must be array type" }}
  {{- end }}
  {{- if $_command }}
    {{- include "base.field" (list "command" $_command "base.slice") }}
  {{- end }}

  {{- /* env（EnvVar array, 可选）: envFileRefs 与 env 合并，原生条目优先，逐项委托 definitions.envVar。 */ -}}
  {{- $_envSource := include "base.fileRefs" (dict "files" .Files "fileRefs" (include "base.get" (list . "envFileRefs")) "native" (include "base.get" (list . "env")) "type" "slice" "owner" "definitions.container" "key" "env") }}
  {{- $_envRaw := include "definitions.container.array" (dict "key" "env" "define" "definitions.envVar" "raw" $_envSource) | trim }}
  {{- if $_envRaw }}
    {{- $_env := $_envRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_env) "true" }}
      {{- fail "[definitions.container] env: definitions.container.array returned invalid YAML" }}
    {{- end }}
    {{- if $_env }}
      {{- include "base.field" (list "env" $_env "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* envFrom（EnvFromSource array, 可选）: envFromFileRefs 与 envFrom 合并，原生条目优先；map 与 string 元素原样委托 definitions.envFromSource，字符串简写由该子模板解析。 */ -}}
  {{- $_envFromSource := include "base.fileRefs" (dict "files" .Files "fileRefs" (include "base.get" (list . "envFromFileRefs")) "native" (include "base.get" (list . "envFrom")) "type" "slice" "owner" "definitions.container" "key" "envFrom") }}
  {{- $_envFromRaw := include "definitions.container.array" (dict "key" "envFrom" "define" "definitions.envFromSource" "raw" $_envFromSource "allowString" true) | trim }}
  {{- if $_envFromRaw }}
    {{- $_envFrom := $_envFromRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_envFrom) "true" }}
      {{- fail "[definitions.container] envFrom: definitions.container.array returned invalid YAML" }}
    {{- end }}
    {{- if $_envFrom }}
      {{- include "base.field" (list "envFrom" $_envFrom "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* image（string, 必填）: imageFileRefs 与 image 按 string coalesce 合并，原生非空值优先；最终为空时中断。 */ -}}
  {{- $image := include "base.fileRefs" (dict "files" .Files "fileRefs" (include "base.get" (list . "imageFileRefs")) "native" (include "base.get" (list . "image")) "type" "string" "owner" "definitions.container" "key" "image") }}
  {{- if not $image }}
    {{- fail "[definitions.container] image: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "image" $image "quote") }}

  {{- /* imagePullPolicy（string, 可选）: 大小写不敏感归一化为官方值后按枚举校验，并以带引号标量输出。 */ -}}
  {{- $imagePullPolicy := include "base.string.normalize" (include "base.get" (list . "imagePullPolicy")) | trim }}
  {{- if $imagePullPolicy }}
    {{- $allows := list "Always" "Never" "IfNotPresent" }}
    {{- $imagePullPolicy = include "base.string.enum" (list $imagePullPolicy $allows) }}
    {{- include "base.field" (list "imagePullPolicy" $imagePullPolicy "quote" $allows) }}
  {{- end }}

  {{- /* lifecycle（Lifecycle, 可选）: 非空 map 时注入同源 os 后委托 definitions.lifecycle。 */ -}}
  {{- $_lifecycleExtra := dict }}
  {{- if hasKey $ "os" }}
    {{- $_lifecycleExtra = dict "os" (get $ "os") }}
  {{- end }}
  {{- $_lifecycleRaw := include "definitions.container.struct" (dict "key" "lifecycle" "define" "definitions.lifecycle" "raw" (include "base.get" (list . "lifecycle")) "extra" $_lifecycleExtra) | trim }}
  {{- if $_lifecycleRaw }}
    {{- $_lifecycle := $_lifecycleRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_lifecycle) "true" }}
      {{- fail "[definitions.container] lifecycle: definitions.container.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_lifecycle }}
      {{- include "base.field" (list "lifecycle" $_lifecycle "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* livenessProbe（Probe, 可选）: 非空 map 时委托 definitions.probe。 */ -}}
  {{- $_livenessProbeRaw := include "definitions.container.struct" (dict "key" "livenessProbe" "define" "definitions.probe" "raw" (include "base.get" (list . "livenessProbe"))) | trim }}
  {{- if $_livenessProbeRaw }}
    {{- $_livenessProbe := $_livenessProbeRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_livenessProbe) "true" }}
      {{- fail "[definitions.container] livenessProbe: definitions.container.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_livenessProbe }}
      {{- include "base.field" (list "livenessProbe" $_livenessProbe "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* name（string, 必填）: 必填取值并按 DNS_LABEL 校验，以带引号标量输出。 */ -}}
  {{- $name := include "base.string.normalize" (include "base.get" (list . "name" (dict "required" true))) | trim }}
  {{- if not $name }}
    {{- fail "[definitions.container] name: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "name" (include "base.rfc" (list $name "1123")) "quote") }}

  {{- /* ports（ContainerPort array, 可选）: 元素可为简写 string 或 map，逐项委托 definitions.containerPort。 */ -}}
  {{- $_portsRaw := include "definitions.container.array" (dict "key" "ports" "define" "definitions.containerPort" "raw" (include "base.get" (list . "ports")) "allowString" true) | trim }}
  {{- if $_portsRaw }}
    {{- $_ports := $_portsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_ports) "true" }}
      {{- fail "[definitions.container] ports: definitions.container.array returned invalid YAML" }}
    {{- end }}
    {{- if $_ports }}
      {{- include "base.field" (list "ports" $_ports "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* readinessProbe（Probe, 可选）: 非空 map 时委托 definitions.probe。 */ -}}
  {{- $_readinessProbeRaw := include "definitions.container.struct" (dict "key" "readinessProbe" "define" "definitions.probe" "raw" (include "base.get" (list . "readinessProbe"))) | trim }}
  {{- if $_readinessProbeRaw }}
    {{- $_readinessProbe := $_readinessProbeRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_readinessProbe) "true" }}
      {{- fail "[definitions.container] readinessProbe: definitions.container.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_readinessProbe }}
      {{- include "base.field" (list "readinessProbe" $_readinessProbe "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* resizePolicy（ContainerResizePolicy array, 可选）: 元素可为简写 string 或 map，逐项委托 definitions.containerResizePolicy。 */ -}}
  {{- $_resizePolicyRaw := include "definitions.container.array" (dict "key" "resizePolicy" "define" "definitions.containerResizePolicy" "raw" (include "base.get" (list . "resizePolicy")) "allowString" true) | trim }}
  {{- if $_resizePolicyRaw }}
    {{- $_resizePolicy := $_resizePolicyRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_resizePolicy) "true" }}
      {{- fail "[definitions.container] resizePolicy: definitions.container.array returned invalid YAML" }}
    {{- end }}
    {{- if $_resizePolicy }}
      {{- include "base.field" (list "resizePolicy" $_resizePolicy "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* resources（ResourceRequirements, 可选）: resourcesFileRefs 与 resources 按 map 规则递归合并，原生键优先；非空 map 时委托 definitions.resourceRequirements。 */ -}}
  {{- $_resourcesSource := include "base.fileRefs" (dict "files" .Files "fileRefs" (include "base.get" (list . "resourcesFileRefs")) "native" (include "base.get" (list . "resources")) "type" "map" "owner" "definitions.container" "key" "resources") }}
  {{- $_resourcesRaw := include "definitions.container.struct" (dict "key" "resources" "define" "definitions.resourceRequirements" "raw" $_resourcesSource) | trim }}
  {{- if $_resourcesRaw }}
    {{- $_resources := $_resourcesRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_resources) "true" }}
      {{- fail "[definitions.container] resources: definitions.container.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_resources }}
      {{- include "base.field" (list "resources" $_resources "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* restartPolicy（string, 可选）: 大小写不敏感归一化为官方值后按枚举校验，并以带引号标量输出。 */ -}}
  {{- $restartPolicy := include "base.string.normalize" (include "base.get" (list . "restartPolicy")) | trim }}
  {{- if $restartPolicy }}
    {{- $allows := list "Always" "OnFailure" "Never" }}
    {{- $restartPolicy = include "base.string.enum" (list $restartPolicy $allows) }}
    {{- include "base.field" (list "restartPolicy" $restartPolicy "quote" $allows) }}
  {{- end }}

  {{- /* restartPolicyRules（ContainerRestartRule array, 可选）: 元素可为简写 string 或 map，逐项委托 definitions.containerRestartRule。 */ -}}
  {{- $_restartPolicyRulesRaw := include "definitions.container.array" (dict "key" "restartPolicyRules" "define" "definitions.containerRestartRule" "raw" (include "base.get" (list . "restartPolicyRules")) "allowString" true) | trim }}
  {{- if $_restartPolicyRulesRaw }}
    {{- $_restartPolicyRules := $_restartPolicyRulesRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_restartPolicyRules) "true" }}
      {{- fail "[definitions.container] restartPolicyRules: definitions.container.array returned invalid YAML" }}
    {{- end }}
    {{- if $_restartPolicyRules }}
      {{- include "base.field" (list "restartPolicyRules" $_restartPolicyRules "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* securityContext（SecurityContext, 可选）: 非空 map 时注入同源 os 后委托 definitions.securityContext。 */ -}}
  {{- $_securityContextRaw := include "base.get" (list . "securityContext") | trim }}
  {{- if $_securityContextRaw }}
    {{- $_securityContextParsed := $_securityContextRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_securityContextParsed) "true" }}
      {{- fail "[definitions.container] securityContext: must be object type" }}
    {{- end }}
    {{- if $_securityContextParsed }}
      {{- $_securityContext := $_securityContextParsed }}
      {{- if hasKey $ "os" }}
        {{- $_securityContext = mustMergeOverwrite (mustDeepCopy $_securityContextParsed) (dict "os" (get $ "os")) }}
      {{- end }}
      {{- $_rendered := include "definitions.securityContext" $_securityContext | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail "[definitions.container] securityContext: definitions.securityContext returned invalid YAML" }}
      {{- end }}
      {{- if $_rendered }}
        {{- include "base.field" (list "securityContext" $_rendered "base.map") }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* startupProbe（Probe, 可选）: 非空 map 时委托 definitions.probe。 */ -}}
  {{- $_startupProbeRaw := include "definitions.container.struct" (dict "key" "startupProbe" "define" "definitions.probe" "raw" (include "base.get" (list . "startupProbe"))) | trim }}
  {{- if $_startupProbeRaw }}
    {{- $_startupProbe := $_startupProbeRaw | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_startupProbe) "true" }}
      {{- fail "[definitions.container] startupProbe: definitions.container.struct returned invalid YAML" }}
    {{- end }}
    {{- if $_startupProbe }}
      {{- include "base.field" (list "startupProbe" $_startupProbe "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* stdin（boolean, 可选）: 大小写不敏感归一化为小写布尔值，空值跳过，非空时以布尔输出，显式 false 也输出。 */ -}}
  {{- $stdin := include "base.scalar.bool" (include "base.get" (list . "stdin") | trim) }}
  {{- if $stdin }}
    {{- include "base.field" (list "stdin" $stdin "base.bool") }}
  {{- end }}

  {{- /* stdinOnce（boolean, 可选）: 同 stdin。 */ -}}
  {{- $stdinOnce := include "base.scalar.bool" (include "base.get" (list . "stdinOnce") | trim) }}
  {{- if $stdinOnce }}
    {{- include "base.field" (list "stdinOnce" $stdinOnce "base.bool") }}
  {{- end }}

  {{- /* terminationMessagePath（string, 可选）: 非空时以带引号标量输出。 */ -}}
  {{- $terminationMessagePath := include "base.string.normalize" (include "base.get" (list . "terminationMessagePath")) | trim }}
  {{- if $terminationMessagePath }}
    {{- include "base.field" (list "terminationMessagePath" $terminationMessagePath "quote") }}
  {{- end }}

  {{- /* terminationMessagePolicy（string, 可选）: 大小写不敏感归一化为官方值后按枚举校验，并以带引号标量输出。 */ -}}
  {{- $terminationMessagePolicy := include "base.string.normalize" (include "base.get" (list . "terminationMessagePolicy")) | trim }}
  {{- if $terminationMessagePolicy }}
    {{- $allows := list "File" "FallbackToLogsOnError" }}
    {{- $terminationMessagePolicy = include "base.string.enum" (list $terminationMessagePolicy $allows) }}
    {{- include "base.field" (list "terminationMessagePolicy" $terminationMessagePolicy "quote" $allows) }}
  {{- end }}

  {{- /* tty（boolean, 可选）: 同 stdin。 */ -}}
  {{- $tty := include "base.scalar.bool" (include "base.get" (list . "tty") | trim) }}
  {{- if $tty }}
    {{- include "base.field" (list "tty" $tty "base.bool") }}
  {{- end }}

  {{- /* volumeDevices（VolumeDevice array, 可选）: 元素可为简写 string 或 map，string 归一化后逐项委托 definitions.volumeDevice；完全重复项去重。 */ -}}
  {{- $_volumeDevicesRaw := include "definitions.container.array" (dict "key" "volumeDevices" "define" "definitions.volumeDevice" "normalize" "definitions.container.array.normalize" "dedupe" true "raw" (include "base.get" (list . "volumeDevices"))) | trim }}
  {{- if $_volumeDevicesRaw }}
    {{- $_volumeDevices := $_volumeDevicesRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_volumeDevices) "true" }}
      {{- fail "[definitions.container] volumeDevices: definitions.container.array returned invalid YAML" }}
    {{- end }}
    {{- if $_volumeDevices }}
      {{- include "base.field" (list "volumeDevices" $_volumeDevices "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* volumeMounts（VolumeMount array, 可选）: 元素可为简写 string 或 map，逐项委托 definitions.volumeMount。 */ -}}
  {{- $_volumeMountsRaw := include "definitions.container.array" (dict "key" "volumeMounts" "define" "definitions.volumeMount" "allowString" true "raw" (include "base.get" (list . "volumeMounts"))) | trim }}
  {{- if $_volumeMountsRaw }}
    {{- $_volumeMounts := $_volumeMountsRaw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_volumeMounts) "true" }}
      {{- fail "[definitions.container] volumeMounts: definitions.container.array returned invalid YAML" }}
    {{- end }}
    {{- if $_volumeMounts }}
      {{- include "base.field" (list "volumeMounts" $_volumeMounts "base.slice") }}
    {{- end }}
  {{- end }}

  {{- /* workingDir（string, 可选）: 非空时以带引号标量输出。 */ -}}
  {{- $workingDir := include "base.string.normalize" (include "base.get" (list . "workingDir")) | trim }}
  {{- if $workingDir }}
    {{- include "base.field" (list "workingDir" $workingDir "quote") }}
  {{- end }}
{{- end }}


{{- /*
  处理 Container 的数组字段数据。

  行为:
    - 原始输出为空时跳过；非空时按 YAML 数组解析，解析错误或非数组时中断。
    - 逐项要求为 map；allowString 为真时 string 可原样传递，normalize 非空时 string 先经归一化模板转为 map；以该项为上下文调用指定子模板，回收非空结果。
    - 子模板返回非法 YAML 时中断；全部结果为空时返回空字符串。
    - dedupe 为真时对渲染结果执行 mustUniq，保留首个完全重复项。

  边界:
    - 只处理单个数组字段数据，不调用 base.field，不输出字段，不负责取值来源选择与别名识别；FileRefs 与内联字段的优先级由调用方决定。
    - allowString 默认关闭；normalize 只作用于 string 元素，非 string 元素不经过归一化；归一化后仍不是 map 且不满足 allowString 时中断。
    - 失败消息使用 [definitions.container] 前缀并携带字段名，子模板失败消息保留其自身前缀。

  入参: 上下文 map，恒含以下字段:
    - key         (string, 必填)  字段名
    - define      (string, 必填)  子模板名
    - raw         (string, 可选)  数组字段的原始 YAML 字符串
    - allowString (boolean, 可选) 是否允许 string 元素直接传给子模板，默认 false
    - normalize   (string, 可选)  string 元素的归一化模板名；设置后 string 先转为 map
    - dedupe      (boolean, 可选) 是否对渲染结果去重，默认 false

  返回值: 数组元素的 YAML 文本；无有效内容时为空字符串。

  示例:
    {{- include "definitions.container.array" (dict "key" "ports" "define" "definitions.containerPort" "raw" (include "base.get" (list . "ports")) "allowString" true) }}
    {{- include "definitions.container.array" (dict "key" "volumeDevices" "define" "definitions.volumeDevice" "normalize" "definitions.container.array.normalize" "dedupe" true "raw" (include "base.get" (list . "volumeDevices"))) }}
*/ -}}
{{- define "definitions.container.array" -}}
  {{- $key := .key }}
  {{- $define := .define }}
  {{- $allowString := default false .allowString }}
  {{- $normalize := .normalize | default "" }}
  {{- $dedupe := default false .dedupe }}
  {{- $_raw := .raw | trim }}

  {{- if $_raw }}
    {{- $_parsed := $_raw | fromYamlArray }}
    {{- if eq (include "base.isFromYamlArrayError" $_parsed) "true" }}
      {{- fail (printf "[definitions.container] %s: must be array type" $key) }}
    {{- end }}

    {{- $items := list }}
    {{- range $_item := $_parsed }}
      {{- if and $normalize (kindIs "string" $_item) }}
        {{- $_normalizedRaw := include $normalize $_item | trim }}
        {{- $_normalized := $_normalizedRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_normalized) "true" }}
          {{- fail (printf "[definitions.container] %s: invalid YAML output from %s" $key $normalize) }}
        {{- end }}
        {{- $_item = $_normalized }}
      {{- end }}
      {{- if not (or (kindIs "map" $_item) (and $allowString (kindIs "string" $_item))) }}
        {{- fail (printf "[definitions.container] %s: each item must be %s type" $key (ternary "object or string" "object" $allowString)) }}
      {{- end }}
      {{- $_rendered := include $define $_item | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_rendered) "true" }}
        {{- fail (printf "[definitions.container] %s: invalid YAML output from %s" $key $define) }}
      {{- end }}
      {{- if $_rendered }}
        {{- $items = mustAppend $items $_rendered }}
      {{- end }}
    {{- end }}

    {{- if $dedupe }}
      {{- $items = mustUniq $items }}
    {{- end }}

    {{- if $items }}
      {{- include "base.slice" $items }}
    {{- end }}
  {{- end }}
{{- end }}


{{- /*
  把 VolumeDevice 的字符串简写归一化为字段 map。

  行为:
    - trim 后使用 base.env 的 K8S.VOLUME_DEVICE 按捕获组提取 name 与 devicePath。
    - 正则允许首尾与连续分隔符；0 段返回两个字段均为空的 map，1 段保留 devicePath 为空，2 段按位置赋值。
    - 超过 2 个非空段时不匹配，以 [definitions.container] 前缀中断。

  边界:
    - 只解析字符串简写，不校验 name 的 RFC1123 Label 格式，也不校验 devicePath 是否为绝对路径；两者由 definitions.volumeDevice 负责。
    - 只接受 string 输入；调用方保证元素类型。
    - 输出是含 name、devicePath 的 YAML map，供父模板通过 fromYaml 恢复。

  入参: <name> <devicePath> 形式的 string。

  返回值: 含 name、devicePath 的 YAML map；空或仅分隔符输入返回两个字段均为空的 map。

  示例:
    {{- include "definitions.container.array.normalize" "data /dev/xvda" }}
      // devicePath: /dev/xvda
      // name: data
*/ -}}
{{- define "definitions.container.array.normalize" -}}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- $_text := trim . }}
  {{- if not (mustRegexMatch $const.K8S.VOLUME_DEVICE $_text) }}
    {{- fail (printf "[definitions.container] volumeDevices: '%s' does not match '<name> <devicePath>' with at most two items" $_text) }}
  {{- end }}

  {{- $name := mustRegexReplaceAll $const.K8S.VOLUME_DEVICE $_text "$1" | trim }}
  {{- $devicePath := mustRegexReplaceAll $const.K8S.VOLUME_DEVICE $_text "$2" | trim }}
  {{- toYaml (dict "name" $name "devicePath" $devicePath) }}
{{- end }}


{{- /*
  处理 Container 的对象字段数据。

  行为:
    - 委托 base.structField 完成原始输出解析、空 map 跳过、可选 extra 合并、子模板委托与非空数据判定；固定 owner 为 definitions.container、类型错误文案为 must be object type，并原样转发 key、define、raw、extra。
    - 返回数据非空时返回其 YAML 文本。

  边界:
    - 只处理单个对象字段数据，不调用 base.field，不输出字段，不负责取值来源选择与别名识别；FileRefs 与内联字段的优先级由调用方决定。
    - extra 只用于调用方明确要求注入的上下文，不改变字段取值来源或字段生效判断。
    - 失败消息来自 base.structField，使用 [definitions.container] 前缀并携带字段名，子模板失败消息保留其自身前缀。

  入参: 上下文 map，恒含以下字段:
    - key    (string, 必填) 字段名
    - define (string, 必填) 子模板名
    - raw    (string, 可选) 对象字段的原始 YAML 字符串
    - extra  (map, 可选)    合并到解析结果的覆盖层，extra 优先

  返回值: 对象字段数据 YAML 文本；无有效内容时为空字符串。

  示例:
    {{- include "definitions.container.struct" (dict "key" "lifecycle" "define" "definitions.lifecycle" "raw" (include "base.get" (list . "lifecycle")) "extra" (dict "os" (dict "name" "linux"))) }}
*/ -}}
{{- define "definitions.container.struct" -}}
  {{- $_rendered := include "base.structField" (dict "owner" "definitions.container" "key" .key "define" .define "raw" .raw "extra" .extra "typeError" "must be object type") | fromYaml }}
  {{- if $_rendered }}
    {{- include "base.map" $_rendered }}
  {{- end }}
{{- end }}
