{{- /*
  渲染 Kubernetes GroupResource 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - group (string, 必填): 经 base.get 按四层来源与别名规则取值，并由 base.string.normalize 按 YAML 标量语义解码后 trim；非空值保留原文并输出双引号标量；读取到值为空白、或全部来源无取值但直接上下文提供非 null 的 group/groupAlias 时输出 ""；缺失、null 或非 string 类型时中断。
    - resource (string, 必填): 经 base.get 按四层来源与别名规则取值，并由 base.string.normalize 按 YAML 标量语义解码后 trim；非空值保留原文并输出双引号标量；读取到值为空白、或全部来源无取值但直接上下文提供非 null 的 resource/resourceAlias 时输出 ""；缺失、null 或非 string 类型时中断。

  边界:
    - 只输出 group 与 resource，不包含父级键、status 或文档分隔符。
    - base.get 默认开启别名识别，同级 groupAlias、resourceAlias 隐式生效；同源内非空别名优先，空别名回退规范键，别名不跨来源。
    - 显式空字符串按 base.get 未命中处理并允许回退到低优先级非空值；低优先级来源的空字符串按未提供处理。
    - 全部来源均未取得值时，直接上下文 map 存在非 null 的规范键或同级别名时渲染为 ""，否则交由 base.get 的 required 选项按必填缺失中断。
    - 直接上下文提供非 null 的规范键或同级别名时以 required=false 调用 base.get，允许显式空值渲染；未提供时以 required=true 调用 base.get 完成必填校验。
    - 非 string 类型由 base.string.normalize 中断；不校验 Kubernetes 名称格式或枚举。
    - 以 quote 预处理后交由 base.field + base.rawString 输出，保留解码并 trim 后的原文，不做前导零折叠。
    - 除 group、resource 及其同级别名以外的入参字段静默忽略。

  入参: 上下文 map，可包含以下字段:
    - group         (string, 必填) API group，允许空字符串
    - groupAlias    (string, 可选) group 同级别名
    - resource      (string, 必填) Kubernetes resource，允许空字符串
    - resourceAlias (string, 可选) resource 同级别名

  返回值: 可嵌入 GroupResource 位置的 YAML 字段片段，始终包含 group 与 resource，均以双引号标量输出；非法入参中断渲染。

  示例:
    {{- include "definitions.groupResource" (dict "group" "apps" "resource" "deployments") }}
      // group: "apps"
      // resource: "deployments"
    {{- include "definitions.groupResource" (dict "group" "" "resource" "pods") }}
      // group: ""
      // resource: "pods"
*/ -}}
{{- define "definitions.groupResource" -}}
  {{- /* group（string, 必填）: 经 base.get 按四层来源与别名规则取值并解码 trim；非空值保留原文；空白值或直接上下文非 null 空值渲染为 ""；直接上下文提供非 null 规范键或别名时 required=false，否则交由 base.get required=true 执行必填校验；非 string 中断。 */ -}}
  {{- $_groupDirect := or (and (hasKey . "group") (ne (kindOf (get . "group")) "invalid")) (and (hasKey . "groupAlias") (ne (kindOf (get . "groupAlias")) "invalid")) }}
  {{- $_groupRaw := include "base.get" (list . "group" (dict "required" (not $_groupDirect))) }}
  {{- if $_groupRaw }}
    {{- $group := include "base.string.normalize" $_groupRaw | trim }}
    {{- include "base.field" (list "group" (quote $group) "base.rawString") }}
  {{- else }}
    {{- include "base.field" (list "group" (quote "") "base.rawString") }}
  {{- end }}

  {{- /* resource（string, 必填）: 经 base.get 按四层来源与别名规则取值并解码 trim；非空值保留原文；空白值或直接上下文非 null 空值渲染为 ""；直接上下文提供非 null 规范键或别名时 required=false，否则交由 base.get required=true 执行必填校验；非 string 中断。 */ -}}
  {{- $_resourceDirect := or (and (hasKey . "resource") (ne (kindOf (get . "resource")) "invalid")) (and (hasKey . "resourceAlias") (ne (kindOf (get . "resourceAlias")) "invalid")) }}
  {{- $_resourceRaw := include "base.get" (list . "resource" (dict "required" (not $_resourceDirect))) }}
  {{- if $_resourceRaw }}
    {{- $resource := include "base.string.normalize" $_resourceRaw | trim }}
    {{- include "base.field" (list "resource" (quote $resource) "base.rawString") }}
  {{- else }}
    {{- include "base.field" (list "resource" (quote "") "base.rawString") }}
  {{- end }}
{{- end }}
