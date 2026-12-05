{{- /*
  渲染 Kubernetes certificates.k8s.io/v1beta1 PodCertificateRequestSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - maxExpirationSeconds (integer, 可选): 合法区间 3600–7862400；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - nodeName (string, 必填): 非空且不能仅为空白。
    - nodeUID (string, 必填): 非空且不能仅为空白；不校验 UUID 格式。
    - podName (string, 必填): 非空且不能仅为空白。
    - podUID (string, 必填): 非空且不能仅为空白；不校验 UUID 格式。
    - serviceAccountName (string, 必填): 非空且不能仅为空白。
    - serviceAccountUID (string, 必填): 非空且不能仅为空白；不校验 UUID 格式。
    - signerName (string, 必填): 按 CertificateSigningRequest 的 domain-prefixed path 规则校验。
    - stubPKCS10Request (string, 必填): 非空且不能仅为空白；原样透传，不解析 DER/ASN.1。
    - unverifiedUserAnnotations (object, 可选): key 必须为 domain-prefixed，value 必须为 string；空对象不输出。

  边界:
    - 以调用方传入的上下文为根，通过 base.get 直接解析字段，不要求嵌套 spec 键。
    - 不输出 pkixPublicKey、proofOfPossession、status 或 spec 父键。
    - 所有必填缺失与字段非法均中断；可选字段缺失或 null 不输出。
    - 子模板自身失败原样向上传播；本模板自身失败消息使用 [certificates.podCertificateRequestSpec] 前缀。

  入参: 当前上下文，PodCertificateRequestSpec 字段由 base.get 直接解析。

  返回值: 可嵌入 spec 下的 PodCertificateRequestSpec YAML 字段片段。

  示例:
    {{- include "certificates.podCertificateRequestSpec" (dict "nodeName" "node-a" "podName" "pod-a") }}
*/ -}}
{{- define "certificates.podCertificateRequestSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* maxExpirationSeconds（integer）: 缺失或 null 时不输出，显式空字符串与仅空白字符串中断；合法区间 3600–7862400。 */ -}}
  {{- $_maxExpirationSecondsRaw := include "base.get" (list . "maxExpirationSeconds" (dict "allowEmpty" false)) }}
  {{- if $_maxExpirationSecondsRaw }}
    {{- $_maxExpirationSecondsText := include "base.scalar.int" (list $_maxExpirationSecondsRaw true) }}
    {{- include "base.field" (list "maxExpirationSeconds" (int (include "base.int.range" (list (int (include "base.int" $_maxExpirationSecondsText)) 3600 7862400))) "base.int") }}
  {{- end }}

  {{- /* nodeName（string）: 必填、非空且不能仅为空白。 */ -}}
  {{- $nodeName := include "base.string.normalize" (include "base.get" (list . "nodeName" (dict "required" true))) }}
  {{- if not (trim $nodeName) }}
    {{- fail "[certificates.podCertificateRequestSpec] nodeName: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "nodeName" (quote $nodeName) "base.rawString") }}

  {{- /* nodeUID（string）: 必填、非空且不能仅为空白；不校验 UUID 格式。 */ -}}
  {{- $nodeUID := include "base.string.normalize" (include "base.get" (list . "nodeUID" (dict "required" true))) }}
  {{- if not (trim $nodeUID) }}
    {{- fail "[certificates.podCertificateRequestSpec] nodeUID: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "nodeUID" (quote $nodeUID) "base.rawString") }}

  {{- /* podName（string）: 必填、非空且不能仅为空白。 */ -}}
  {{- $podName := include "base.string.normalize" (include "base.get" (list . "podName" (dict "required" true))) }}
  {{- if not (trim $podName) }}
    {{- fail "[certificates.podCertificateRequestSpec] podName: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "podName" (quote $podName) "base.rawString") }}

  {{- /* podUID（string）: 必填、非空且不能仅为空白；不校验 UUID 格式。 */ -}}
  {{- $podUID := include "base.string.normalize" (include "base.get" (list . "podUID" (dict "required" true))) }}
  {{- if not (trim $podUID) }}
    {{- fail "[certificates.podCertificateRequestSpec] podUID: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "podUID" (quote $podUID) "base.rawString") }}

  {{- /* serviceAccountName（string）: 必填、非空且不能仅为空白。 */ -}}
  {{- $serviceAccountName := include "base.string.normalize" (include "base.get" (list . "serviceAccountName" (dict "required" true))) }}
  {{- if not (trim $serviceAccountName) }}
    {{- fail "[certificates.podCertificateRequestSpec] serviceAccountName: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "serviceAccountName" (quote $serviceAccountName) "base.rawString") }}

  {{- /* serviceAccountUID（string）: 必填、非空且不能仅为空白；不校验 UUID 格式。 */ -}}
  {{- $serviceAccountUID := include "base.string.normalize" (include "base.get" (list . "serviceAccountUID" (dict "required" true))) }}
  {{- if not (trim $serviceAccountUID) }}
    {{- fail "[certificates.podCertificateRequestSpec] serviceAccountUID: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "serviceAccountUID" (quote $serviceAccountUID) "base.rawString") }}

  {{- /* signerName（string）: 必填；按 CSR domain-prefixed path 规则校验后以带引号标量渲染。 */ -}}
  {{- $signerName := include "base.string.normalize" (include "base.get" (list . "signerName" (dict "required" true))) | trim }}
  {{- if not $signerName }}
    {{- fail "[certificates.podCertificateRequestSpec] signerName: required field is missing or empty" }}
  {{- end }}
  {{- if gt (len $signerName) 571 }}
    {{- fail (printf "[certificates.podCertificateRequestSpec] signerName: exceeds 571 characters, got '%d'" (len $signerName)) }}
  {{- end }}
  {{- if not (mustRegexMatch $_const.BATCH.JOB.MANAGED_BY $signerName) }}
    {{- fail (printf "[certificates.podCertificateRequestSpec] signerName: must be a domain-prefixed path, got '%s'" $signerName) }}
  {{- end }}
  {{- $signerParts := splitList "/" $signerName }}
  {{- $domain := index $signerParts 0 }}
  {{- $name := join "/" (rest $signerParts) }}
  {{- if gt (len $domain) 253 }}
    {{- fail (printf "[certificates.podCertificateRequestSpec] signerName: domain exceeds 253 characters, got '%d'" (len $domain)) }}
  {{- end }}
  {{- if gt (len $name) 317 }}
    {{- fail (printf "[certificates.podCertificateRequestSpec] signerName: name exceeds 317 characters, got '%d'" (len $name)) }}
  {{- end }}
  {{- include "base.field" (list "signerName" (quote $signerName) "base.rawString") }}

  {{- /* stubPKCS10Request（string）: 必填、非空且不能仅为空白；原样透传，不解析 DER/ASN.1。 */ -}}
  {{- $stubPKCS10Request := include "base.string.normalize" (include "base.get" (list . "stubPKCS10Request" (dict "required" true))) }}
  {{- if not (trim $stubPKCS10Request) }}
    {{- fail "[certificates.podCertificateRequestSpec] stubPKCS10Request: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "stubPKCS10Request" (quote $stubPKCS10Request) "base.rawString") }}

  {{- /* unverifiedUserAnnotations（object）: 可选；key 必须为 domain-prefixed，value 必须为 string；空对象不输出。 */ -}}
  {{- $unverifiedUserAnnotations := include "base.get" (list . "unverifiedUserAnnotations") | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $unverifiedUserAnnotations) "true" }}
    {{- fail "[certificates.podCertificateRequestSpec] unverifiedUserAnnotations: must be object type" }}
  {{- end }}
  {{- if $unverifiedUserAnnotations }}
    {{- range $key, $value := $unverifiedUserAnnotations }}
      {{- if not (kindIs "string" $value) }}
        {{- fail (printf "[certificates.podCertificateRequestSpec] unverifiedUserAnnotations.%s: expected string type, got '%s'" $key (kindOf $value)) }}
      {{- end }}
      {{- $_key := include "base.labelKey" (list $key "certificates.podCertificateRequestSpec" (printf "unverifiedUserAnnotations.%s" $key)) }}
      {{- if not (contains "/" $_key) }}
        {{- fail (printf "[certificates.podCertificateRequestSpec] unverifiedUserAnnotations.%s: must be a domain-prefixed key" $key) }}
      {{- end }}
    {{- end }}
    {{- include "base.field" (list "unverifiedUserAnnotations" $unverifiedUserAnnotations "base.map") }}
  {{- end }}
{{- end }}
