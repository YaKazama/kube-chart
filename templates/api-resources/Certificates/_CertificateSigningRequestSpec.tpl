{{- /*
  渲染 Kubernetes certificates.k8s.io/v1 CertificateSigningRequestSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - expirationSeconds (integer, 可选): 非负整数，最小值 600；缺失或 null 时不输出，显式空字符串与仅空白字符串中断。
    - request (string, 必填): 非空且不能仅为空白；按 YAML 标量解码后原样渲染，不解析 base64、PEM 或 ASN.1。
    - signerName (string, 必填): 官方 domain-prefixed path；总长不超过 571，domain 为 RFC 1123 子域名 1–253，name 为 RFC 3986 path 1–317。
    - usages (string array, 可选): 非空时逐项按 23 个官方 KeyUsage 值校验并归一化；空数组不输出。

  边界:
    - 以调用方传入的上下文为根，通过 base.get 直接解析字段，不要求嵌套 spec 键。
    - 不输出 username、uid、groups、extra、status、spec 父键或控制字段。
    - 所有必填缺失与字段非法均中断；可选字段缺失或 null 不输出，由 Kubernetes API 默认值生效。
    - 子模板自身失败原样向上传播；本模板自身失败消息使用 [certificates.certificateSigningRequestSpec] 前缀。

  入参: 当前上下文，CertificateSigningRequestSpec 字段由 base.get 直接解析。

  返回值: 可嵌入 spec 下的 CertificateSigningRequestSpec YAML 字段片段。

  示例:
    {{- include "certificates.certificateSigningRequestSpec" (dict "request" "..." "signerName" "example.com/signer") }}
*/ -}}
{{- define "certificates.certificateSigningRequestSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* expirationSeconds（integer）: 缺失或 null 时不输出，显式空字符串与仅空白字符串中断；最小值 600。 */ -}}
  {{- $_expirationSecondsRaw := include "base.get" (list . "expirationSeconds" (dict "allowEmpty" false)) }}
  {{- if $_expirationSecondsRaw }}
    {{- $_expirationSecondsText := include "base.scalar.int" (list $_expirationSecondsRaw true) }}
    {{- include "base.field" (list "expirationSeconds" (int (include "base.int.range" (list (int (include "base.int" $_expirationSecondsText)) 600))) "base.int") }}
  {{- end }}

  {{- /* request（string）: 必填、非空且不能仅为空白；解码后原样渲染，不解析 base64/PEM/ASN.1。 */ -}}
  {{- $request := include "base.string.normalize" (include "base.get" (list . "request" (dict "required" true))) }}
  {{- if not (trim $request) }}
    {{- fail "[certificates.certificateSigningRequestSpec] request: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "request" (quote $request) "base.rawString") }}

  {{- /* signerName（string）: 必填；校验官方 domain-prefixed path 结构与分段长度后以带引号标量渲染。 */ -}}
  {{- $signerName := include "base.string.normalize" (include "base.get" (list . "signerName" (dict "required" true))) | trim }}
  {{- if not $signerName }}
    {{- fail "[certificates.certificateSigningRequestSpec] signerName: required field is missing or empty" }}
  {{- end }}
  {{- if gt (len $signerName) 571 }}
    {{- fail (printf "[certificates.certificateSigningRequestSpec] signerName: exceeds 571 characters, got '%d'" (len $signerName)) }}
  {{- end }}
  {{- if not (mustRegexMatch $_const.BATCH.JOB.MANAGED_BY $signerName) }}
    {{- fail (printf "[certificates.certificateSigningRequestSpec] signerName: must be a domain-prefixed path, got '%s'" $signerName) }}
  {{- end }}
  {{- $signerParts := splitList "/" $signerName }}
  {{- $domain := index $signerParts 0 }}
  {{- $name := join "/" (rest $signerParts) }}
  {{- if gt (len $domain) 253 }}
    {{- fail (printf "[certificates.certificateSigningRequestSpec] signerName: domain exceeds 253 characters, got '%d'" (len $domain)) }}
  {{- end }}
  {{- if gt (len $name) 317 }}
    {{- fail (printf "[certificates.certificateSigningRequestSpec] signerName: name exceeds 317 characters, got '%d'" (len $name)) }}
  {{- end }}
  {{- include "base.field" (list "signerName" (quote $signerName) "base.rawString") }}

  {{- /* usages（string array）: 非空时逐项要求 string，按 23 个官方 KeyUsage 值归一化；空数组不输出。 */ -}}
  {{- $usageAllows := list "signing" "digital signature" "content commitment" "key encipherment" "key agreement" "data encipherment" "cert sign" "crl sign" "encipher only" "decipher only" "any" "server auth" "client auth" "code signing" "email protection" "s/mime" "ipsec end system" "ipsec tunnel" "ipsec user" "timestamping" "ocsp signing" "microsoft sgc" "netscape sgc" }}
  {{- $_usagesParsed := include "base.get" (list . "usages") | fromYamlArray }}
  {{- if eq (include "base.isFromYamlArrayError" $_usagesParsed) "true" }}
    {{- fail "[certificates.certificateSigningRequestSpec] usages: must be array type" }}
  {{- end }}
  {{- $usages := list }}
  {{- range $_usage := $_usagesParsed }}
    {{- if not (kindIs "string" $_usage) }}
      {{- fail (printf "[certificates.certificateSigningRequestSpec] usages: items must be string type, got '%s'" (kindOf $_usage)) }}
    {{- end }}
    {{- $usages = mustAppend $usages (include "base.string.enum" (list (trim $_usage) $usageAllows)) }}
  {{- end }}
  {{- if $usages }}
    {{- include "base.field" (list "usages" $usages "base.slice") }}
  {{- end }}
{{- end }}
