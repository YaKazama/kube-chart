{{- /*
  渲染 Kubernetes APIServiceSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - caBundle (string, 可选): 按 YAML 标量语义解码并 trim，缺失或为空时不输出；非空时以带引号标量输出。
    - group (string, 必填): 按 YAML 标量语义解码并 trim，缺失或为空时中断；以带引号标量输出。
    - groupPriorityMinimum (integer, 必填): 经 base.get 取值并剥离 YAML 引号后由 base.int 归一化，缺失或为空时中断。
    - insecureSkipTLSVerify (boolean, 可选): 缺失或为空时不输出；非空时剥离 YAML 引号后由 base.bool 校验并渲染。
    - service (ServiceReference, 可选): 缺失时不输出；map 直接委托 old.serviceReference；非 map 输入按字符串简写处理，经 base.string.normalize 确认 string 后按 K8S.SERVICE_REFERENCE 捕获 name、namespace、port 并归一化为 map；非 string 标量或其他类型中断。
    - version (string, 必填): 按 YAML 标量语义解码并 trim，缺失或为空时中断；以带引号标量输出。
    - versionPriority (integer, 必填): 经 base.get 取值并剥离 YAML 引号后由 base.int 归一化，必须大于 0，否则中断。

  边界:
    - 只输出 APIServiceSpec 当前层字段，不包含 spec 父键；不解析 ServiceReference 的内部结构。
    - service 字符串简写由本模板完成形态分派、全量匹配、捕获值引号剥离与 map 构造，结构校验与渲染由 old.serviceReference 收口。
    - fromYaml 的解析错误进入 string 简写分支；非 string 标量由 base.string.normalize 中断；其他非 map 结果中断。
    - service 空字符串按 base.get 语义视为缺失；空 map 委托后由 old.serviceReference 的必填 name 中断。
    - 除上述字段及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含上述 APIServiceSpec 字段。

  返回值: 可嵌入 APIService 的 spec 下的 APIServiceSpec YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "apiregistration.apiServiceSpec" (dict "group" "metrics.k8s.io" "groupPriorityMinimum" 100 "version" "v1beta1" "versionPriority" 100) }}
*/ -}}
{{- define "apiregistration.apiServiceSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* caBundle（string, 可选）: 缺失或为空时不输出；非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $caBundle := include "base.string.normalize" (include "base.get" (list . "caBundle")) | trim }}
  {{- if $caBundle }}
    {{- include "base.field" (list "caBundle" $caBundle "quote") }}
  {{- end }}

  {{- /* group（string, 必填）: 缺失或为空时中断；非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $group := include "base.string.normalize" (include "base.get" (list . "group")) | trim }}
  {{- if not $group }}
    {{- fail "[apiregistration.apiServiceSpec] group: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "group" $group "quote") }}

  {{- /* groupPriorityMinimum（integer, 必填）: 缺失或为空时中断；非空时剥离 YAML 引号后经 base.int 归一化并渲染。 */ -}}
  {{- $_groupPriorityMinimumRaw := include "base.get" (list . "groupPriorityMinimum") | trim }}
  {{- if not $_groupPriorityMinimumRaw }}
    {{- fail "[apiregistration.apiServiceSpec] groupPriorityMinimum: required field is missing or empty" }}
  {{- end }}
  {{- $groupPriorityMinimum := int (include "base.int" (mustRegexReplaceAll $_const.SYS.YAML_QUOTED $_groupPriorityMinimumRaw "$1" | trim)) }}
  {{- include "base.field" (list "groupPriorityMinimum" $groupPriorityMinimum "base.int") }}

  {{- /* insecureSkipTLSVerify（boolean, 可选）: 缺失或为空时不输出；非空时剥离 YAML 引号后由 base.bool 校验并渲染。 */ -}}
  {{- $_insecureSkipTLSVerifyRaw := include "base.get" (list . "insecureSkipTLSVerify") | trim }}
  {{- if $_insecureSkipTLSVerifyRaw }}
    {{- $_insecureSkipTLSVerifyText := mustRegexReplaceAll $_const.SYS.YAML_QUOTED $_insecureSkipTLSVerifyRaw "$1" | trim }}
    {{- include "base.field" (list "insecureSkipTLSVerify" $_insecureSkipTLSVerifyText "base.bool") }}
  {{- end }}

  {{- /* service（ServiceReference, 可选）: 缺失时不输出；fromYaml 解析错误进入 string 简写分支，map 直接委托；非 string 标量或其他类型中断。 */ -}}
  {{- $_serviceRaw := include "base.get" (list . "service") | trim }}
  {{- if $_serviceRaw }}
    {{- $_serviceParsed := $_serviceRaw | fromYaml }}
    {{- $service := dict }}
    {{- if eq (include "base.isFromYamlError" $_serviceParsed) "true" }}
      {{- $_serviceText := include "base.string.normalize" $_serviceRaw | trim }}
      {{- $pattern := $_const.K8S.SERVICE_REFERENCE }}
      {{- if not (mustRegexMatch $pattern $_serviceText) }}
        {{- fail (printf "[apiregistration.apiServiceSpec] service: does not match %s, got '%s'" $pattern $_serviceText) }}
      {{- end }}
      {{- $_name := mustRegexReplaceAll $_const.SYS.YAML_QUOTED (mustRegexReplaceAll $pattern $_serviceText "$1") "$1" | trim }}
      {{- $_namespace := mustRegexReplaceAll $_const.SYS.YAML_QUOTED (mustRegexReplaceAll $pattern $_serviceText "$2") "$1" | trim }}
      {{- $_port := mustRegexReplaceAll $_const.SYS.YAML_QUOTED (mustRegexReplaceAll $pattern $_serviceText "$3") "$1" | trim }}
      {{- $_ := set $service "name" $_name }}
      {{- if $_namespace }}
        {{- $_ := set $service "namespace" $_namespace }}
      {{- end }}
      {{- if $_port }}
        {{- $_ := set $service "port" $_port }}
      {{- end }}

    {{- else if kindIs "map" $_serviceParsed }}
      {{- $service = $_serviceParsed }}

    {{- else }}
      {{- fail (printf "[apiregistration.apiServiceSpec] service: expected map or string, got %s" (kindOf $_serviceParsed)) }}
    {{- end }}
    {{- $_serviceOutput := include "old.serviceReference" $service | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_serviceOutput) "true" }}
      {{- fail "[apiregistration.apiServiceSpec] service: old.serviceReference returned invalid YAML" }}
    {{- end }}
    {{- if $_serviceOutput }}
      {{- include "base.field" (list "service" $_serviceOutput "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* version（string, 必填）: 缺失或为空时中断；非空时按 YAML 标量语义解码并以带引号标量输出。 */ -}}
  {{- $version := include "base.string.normalize" (include "base.get" (list . "version")) | trim }}
  {{- if not $version }}
    {{- fail "[apiregistration.apiServiceSpec] version: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "version" $version "quote") }}

  {{- /* versionPriority（integer, 必填）: 缺失或为空时中断；非空时剥离 YAML 引号后由 base.int 归一化并校验大于 0。 */ -}}
  {{- $_versionPriorityRaw := include "base.get" (list . "versionPriority") | trim }}
  {{- if not $_versionPriorityRaw }}
    {{- fail "[apiregistration.apiServiceSpec] versionPriority: required field is missing or empty" }}
  {{- end }}
  {{- $_versionPriorityText := mustRegexReplaceAll $_const.SYS.YAML_QUOTED $_versionPriorityRaw "$1" | trim }}
  {{- $_versionPriorityValue := int (include "base.int" $_versionPriorityText) }}
  {{- $versionPriority := int (include "base.int.range" (list $_versionPriorityValue 1)) }}
  {{- include "base.field" (list "versionPriority" $versionPriority "base.int") }}
{{- end }}
