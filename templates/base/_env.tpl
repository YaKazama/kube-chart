{{- /*
  提供基础模板共用的常量集合。

  行为: 输出空字符串、分隔符、类型、网络、RFC、Kubernetes 与应用相关的正则常量。

  入参: 任意占位值；不读取其内容。

  边界: 仅声明静态 YAML 常量；不读取上下文、不执行校验，也不负责具体业务规则。

  返回值: 可由 fromYaml 解析的常量 Map。

  示例:
    {{- $const := include "base.env" "" | fromYaml }}
*/ -}}
{{- define "base.env" -}}
EMPTY_STR: ""
SPLIT:
  ALL: "\\s*[\\s:,./|*^@#-]+\\s*"
  COMMA: "\\s*,\\s*"
  SPACE_COMMA: "\\s*[,\\s]+\\s*"
  SPACE: " +"
TYPES:
  INT: "^[+-]?\\d+$"
  POSITIVE_INT: "^\\d+$"
  ZERO: "^([+-]?)0+(\\d*)$"
  OCTAL_HEX: "^0(x|X|o|O)"
  PERCENT: "^\\d+(\\%)?$"
SYS:
  FILE_MODE: "^(0[0-7]{3}|0|[1-9]\\d?|[1-4]\\d{2}|50\\d|51[0-1])$"
NET:
  IP: "^((0|25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9][0-9]?)\\.){3}(0|25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9][0-9]?)(\\/\\d{1,2})?$"
  # 标准点分十进制 IPv4，四段各 0-255 且不含前导零，不接受 CIDR 后缀
  IPV4: "^((25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])$"
  # 标准 IPv6，覆盖压缩与非压缩形式、IPv4-mapped、无压缩 IPv4 混合式与 %zone 后缀，不接受 CIDR
  IPV6: "^(([0-9A-Fa-f]{1,4}:){6}((25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])|([0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}|([0-9A-Fa-f]{1,4}:){1,7}:|([0-9A-Fa-f]{1,4}:){1,6}:[0-9A-Fa-f]{1,4}|([0-9A-Fa-f]{1,4}:){1,5}(:[0-9A-Fa-f]{1,4}){1,2}|([0-9A-Fa-f]{1,4}:){1,4}(:[0-9A-Fa-f]{1,4}){1,3}|([0-9A-Fa-f]{1,4}:){1,3}(:[0-9A-Fa-f]{1,4}){1,4}|([0-9A-Fa-f]{1,4}:){1,2}(:[0-9A-Fa-f]{1,4}){1,5}|[0-9A-Fa-f]{1,4}:((:[0-9A-Fa-f]{1,4}){1,6})|:((:[0-9A-Fa-f]{1,4}){1,7}|:)|::(ffff(:0{1,4}){0,1}:){0,1}((25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])|([0-9A-Fa-f]{1,4}:){1,4}:((25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9]))(%[0-9A-Za-z._-]{1,})?$"
  # IPv4 loopback 127.0.0.0/8
  IPV4_LOOPBACK: "^127\\."
  # IPv4 link-local 169.254.0.0/16
  IPV4_LINK_LOCAL: "^169\\.254\\."
  # IPv4 link-local multicast 224.0.0.0/24
  IPV4_LINK_LOCAL_MULTICAST: "^224\\.0\\.0\\."
  # IPv6 loopback ::1，覆盖压缩/非压缩、前导零与可选 zone 形式
  IPV6_LOOPBACK: "(?i)^(?:(?:(?:0{1,4}:){0,6}0{1,4})?::(?:0{1,4}:){0,6}0{0,3}1|(?:0{1,4}:){7}0{0,3}1)(?:%[0-9A-Za-z._-]+)?$"
  # IPv6 link-local fe80::/10，首段为 4 位 hextet fe80-febf
  IPV6_LINK_LOCAL: "(?i)^fe[89ab][0-9a-f]:"
  # IPv6 link-local multicast ff02::/16
  IPV6_LINK_LOCAL_MULTICAST: "(?i)^ff02:"
  DOMAIN_NAME: "(?i)^([a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(\\.|$))*[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$"
RFC:
  RFC1035: "^[a-z]([-a-z0-9]{0,61}[a-z0-9])?$"
  RFC1123: "^[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?$"
  RFC1123_SUBDOMAIN: "^[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?(\\.[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?)*$"
  RFC1035_RBAC: "^[a-zA-Z0-9]([a-zA-Z0-9._:-]{0,251}[a-zA-Z0-9])?$|^[a-zA-Z0-9]$"
  APISERVICE: "^[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?\\.([a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?(\\.[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?)*)?$"
  # ClusterTrustBundle 名称：冒号分隔的 RFC 1123 子域名序列；总长 253 由调用方校验
  CLUSTER_TRUST_BUNDLE: "^[a-z0-9]([-a-z0-9]*[a-z0-9])?(\\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*(:[a-z0-9]([-a-z0-9]*[a-z0-9])?(\\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*)*$"
  LABEL_VALUE: "^([a-zA-Z0-9]([-a-zA-Z0-9_.]{0,61}[a-zA-Z0-9])?)?$"
K8S:
  # Kubernetes 版本：可选 v 前缀、MAJOR.MINOR 或 MAJOR.MINOR.PATCH，允许 + 构建元数据
  VERSION: "^v?[0-9]+\\.[0-9]+(?:\\.[0-9]+)?(?:\\+[0-9A-Za-z-]+(?:\\.[0-9A-Za-z-]+)*)?$"
  # APIService ServiceReference 字符串简写，依次捕获 name、可选 namespace 与可选 port；分隔符为空白或逗号，允许首尾空白
  SERVICE_REFERENCE: "^\\s*([^,\\s]+)(?:[,\\s]+([^,\\s]+))?(?:[,\\s]+([^,\\s]+))?\\s*$"
  # IPAddress ParentReference 字符串简写，固定四段 group/resource/namespace/name；group 与 namespace 允许空段，resource 与 name 非空，段内不含 / 与空白
  PARENT_REFERENCE: "^([^/\\s]*)/([^/\\s]+)/([^/\\s]*)/([^/\\s]+)$"
  # Ingress 后端简写，依次捕获 resource.apiGroup（可空）、resource.kind、resource.name、service.name、service.port
  INGRESS_BACKEND: "^(?:([^/\\s:]*)/([^/\\s:]+)/([^/\\s:]+)|([^/\\s:]+):([^/\\s:]+))$"
  # 依次捕获 pathType（可空）、path 和完整后端。仅当右侧符合 INGRESS_BACKEND 时才把 -> 视为分隔符，避免截断 /a->b/c->web:80 中的路径。
  INGRESS_RULE: "^(?i)\\s*(?:(Exact|Prefix|ImplementationSpecific):)?(/\\S*?)\\s*->\\s*([^/\\s:]*/[^/\\s:]+/[^/\\s:]+|[^/\\s:]+:[^/\\s:]+)\\s*$"
  # EndpointAddress 字符串简写，依次捕获 ip、hostname、nodeName 与 target 内 apiVersion、kind、namespace、name、uid、resourceVersion、fieldPath；地址内部仅 , 与 @，target 内可选段依次为 [apiVersion][:kind][:namespace][/name]（apiVersion 支持 group/version，单段时整个 token 视为 apiVersion），随后 uid、resourceVersion、fieldPath 以逗号或空白逐槽位分隔
  ENDPOINT_ADDRESS: "^([^,()\\s@]+)(?:,([^,()\\s@]+))?(?:@([^,()\\s]+))?(?:[,\\s]+target[,\\s]*\\(([^:,()\\s/]+(?:/v[0-9][^:,()\\s/]*)?)?(?::([^:,()\\s/]*))?(?::([^:,()\\s/]*))?(?:/([^:,()\\s/]+))?(?:(?:\\s*,\\s*|\\s+)([^,()\\s]*))?(?:(?:\\s*,\\s*|\\s+)([^,()\\s]*))?(?:(?:\\s*,\\s*|\\s+)([^,()\\s]*))?\\))?$"
  # EndpointPort 字符串简写，依次捕获 port、protocol、name、appProtocol；分隔符 / # @ 两侧不允许空白
  ENDPOINT_PORT: "^(\\d+)(?:/((?i:tcp|udp|sctp)))?(?:#([^@\\s]+))?(?:@([^\\s]+))?$"
  # ServicePort 字符串简写，依次捕获 port、nodePort、targetPort、protocol、appProtocol、name；端口限 1-65535 且无前导零，targetPort 为端口号或端口名，分隔符 : = / @ # 两侧不允许空白
  SERVICE_PORT: "^((?:[1-9][0-9]{0,3}|[1-5][0-9]{4}|6[0-4][0-9]{3}|65[0-4][0-9]{2}|655[0-2][0-9]|6553[0-5]))(?::((?:[1-9][0-9]{0,3}|[1-5][0-9]{4}|6[0-4][0-9]{3}|65[0-4][0-9]{2}|655[0-2][0-9]|6553[0-5])))?(?:=((?:[1-9][0-9]{0,3}|[1-5][0-9]{4}|6[0-4][0-9]{3}|65[0-4][0-9]{2}|655[0-2][0-9]|6553[0-5])|[^@#/\\s=:]+))?(?:/((?i:tcp|udp|sctp)))?(?:@([^\\s#@=:]+))?(?:#([^\\s#@/=:]+))?$"
  # appProtocol 的 Kubernetes label 语法：可选 DNS 子域前缀 + 标签值
  APP_PROTOCOL: "^(?:[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?(\\.[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?)*/)?[A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?$"
  # CPU Quantity：非负整数或整数毫核，依次捕获整数与可选 m 后缀
  QUANTITY_CPU: "^(\\d+)(m)?$"
  # 内存 Quantity：非负整数 + binarySI/decimalSI 单位，依次捕获整数与单位
  QUANTITY_MEMORY: "^(\\d+)((?:K|M|G|T|P|E)i|[kMGTPE])$"
  # 通用 Kubernetes Quantity：按官方语法 `<signedNumber><suffix>`，可选符号、任意小数位数值与可选 binarySI/decimalSI 单位或有符号十进制指数
  QUANTITY_GENERIC: "^[+-]?(?:\\d+(?:\\.\\d*)?|\\.\\d+)(?:(?:Ki|Mi|Gi|Ti|Pi|Ei)|[mkMGTPE]|[eE][+-]?(?:\\d+(?:\\.\\d*)?|\\.\\d+))?$"
  # IANA_SVC_NAME 的字符、首尾与连续连字符约束；长度与字母要求由调用方校验
  IANA_SVC_NAME: "^[a-z0-9]+(-[a-z0-9]+)*$"
  # IANA_SVC_NAME 至少包含一个字母
  IANA_SVC_NAME_LETTER: "[a-z]"
  # ObjectFieldSelector.fieldPath 在 EnvVarSource 与 DownwardAPIVolumeFile 中的官方支持路径并集
  FIELD_REF: "^(metadata\\.(name|namespace|uid)|metadata\\.(labels|annotations)\\['[^']+'\\]|spec\\.(nodeName|serviceAccountName)|status\\.(hostIP|podIP|podIPs))$"
  # ResourceFieldSelector.resource 在 EnvVarSource 中的官方支持资源名
  RESOURCE_FIELD: "^(limits|requests)\\.(cpu|memory|ephemeral-storage)$"
  # Secret.data 与 ConfigMap.data 的键字符集，不限首尾字符与长度
  DATA_KEY: "^[-._a-zA-Z0-9]+$"
  # ConfigMap.data / binaryData 的完整键规则：非空、字符集为 [-._a-zA-Z0-9]，且不得以 .. 开头
  CONFIG_MAP_KEY: "^(?:\\.?[-_a-zA-Z0-9][-._a-zA-Z0-9]*|\\.)$"
  # Linux capability 名称：可选 CAP_ 前缀，大小写不敏感；只校验字符形态，不校验已知集合
  CAPABILITY_NAME: "^(?i:cap_)?[A-Za-z][A-Za-z0-9_]*$"
  # ContainerPort 字符串简写，依次捕获 hostIP、hostPort、containerPort、protocol 与 name；分隔符 , / # 两侧不允许空白，hostIP 段必须含 . 或 :
  CONTAINER_PORT: "^(?:([^,\\s/#]*[.:][^,\\s/#]*),)?(?:(\\d+),)?(\\d+)(?:/([^,\\s/#]+))?(?:#([^,\\s/#]+))?$"
  # ContainerRestartRule 字符串简写，依次捕获 action、operator 与括号内 values 原文；action 大小写不敏感，operator 为非空 token 且由子模板校验，段间分隔符为空白或逗号
  CONTAINER_RESTART_RULE: "^((?i:restart))[,\\s]+([^,\\s()]+)[,\\s]+\\(([^()]+)\\)$"
  # envFrom 字符串简写，依次捕获关键字、name、可选 prefix、可选 optional
  ENV_FROM: "^((?i:cm|configmap|secret))[,\\s]+([^,\\s]+)(?:[,\\s]+([^,\\s]+))?(?:[,\\s]+([^,\\s]+))?$"
  # Probe grpc 字符串简写，依次捕获可选 service 与必填 port，分隔符为空白或逗号
  GRPC_ACTION: "^\\s*(?:([^,\\s]+)[,\\s]+)?([^,\\s]+)\\s*$"
  HORIZONTAL_POD_AUTOSCALER:
    # CrossVersionObjectReference 字符串简写，依次捕获 name、kind 与可选 apiVersion；分隔符为空白或逗号
    CROSS_VERSION_OBJECT_REFERENCE: "^([^,\\s]+)[,\\s]+([^,\\s]+)(?:[,\\s]+([^,\\s]+))?$"
    # HorizontalPodAutoscalerBehavior 扩缩容规则字符串简写，依次捕获 stabilizationWindowSeconds、selectPolicy、可选 tolerance 与括号内 policies 原文；外层分隔符为空白或逗号，policies 大小写不敏感且括号内容允许为空
    SCALING_RULES: "^([^,\\s]+)[,\\s]+([^,\\s]+)(?:[,\\s]+([^,\\s()]+))?[,\\s]+(?i:policies)[,\\s]*\\(([^()]*)\\)$"
    # HPAScalingPolicy 字符串简写，依次捕获 type、value 与 periodSeconds；type 大小写不敏感，段间分隔符为空白或逗号
    SCALING_POLICY: "^((?i:Pods|Percent))[,\\s]+(\\d+)[,\\s]+(\\d+)$"
    # MetricTarget 字符串简写，依次捕获 type 与值；type 大小写不敏感，分隔符为空白或逗号
    METRIC_TARGET: "^((?i:Utilization|Value|AverageValue))[,\\s]+([^,\\s]+)$"
    # MetricSpec resource 字符串简写，依次捕获 name、type 与值；target 关键字与 type 大小写不敏感，分隔符为空白或逗号
    METRIC_SPEC_RESOURCE: "^([^,\\s]+)[,\\s]+(?i:target)[,\\s]+((?i:Utilization|Value|AverageValue))[,\\s]+([^,\\s]+)$"
    # MetricSpec containerResource 字符串简写，依次捕获 container、name、type 与值；type 大小写不敏感，分隔符为空白或逗号
    METRIC_SPEC_CONTAINER_RESOURCE: "^([^,\\s]+)[,\\s]+([^,\\s]+)[,\\s]+((?i:Utilization|Value|AverageValue))[,\\s]+([^,\\s]+)$"
  LIFECYCLE_HANDLER:
    # LifecycleHandler httpGet 字符串简写，依次捕获 schema、host、port、path 与 headers 括号内容
    HTTP_GET: "^\\s*([^,\\s]*?)(?:[,\\s]+([^,\\s]*?))?(?:[,\\s]+([^,\\s]*?))?(?:[,\\s]+([^,\\s]*?))?(?:[,\\s]+headers[,\\s]*\\((.*)\\))?\\s*$"
    # LifecycleHandler tcpSocket 字符串简写，依次捕获可选 host 与 port
    TCP_SOCKET: "^\\s*(?:([^,\\s]+)[,\\s]+)?([^,\\s]+)\\s*$"
  RESOURCE:
    # 资源简写中的括注，只匹配一对不含嵌套括号的分组
    HUGE_PAGES_PAIR: "\\([^()]*\\)"
  # Kubernetes Time（RFC3339 时间戳），支持可选小数秒与 UTC/偏移时区
  TIME: "^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])T([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9](\\.[0-9]+)?(Z|[+-]([01][0-9]|2[0-3]):[0-5][0-9])$"
  # Kubernetes Duration（Go duration 语法），可选符号、小数数值与 ns/us/µs/μs/ms/s/m/h 单位序列
  DURATION: "^[-+]?(?:\\d+(?:\\.\\d*)?|\\.\\d+)(?:ns|us|µs|μs|ms|s|m|h)(?:(?:\\d+(?:\\.\\d*)?|\\.\\d+)(?:ns|us|µs|μs|ms|s|m|h))*$"
  FIELDS_V1: "^(\\.|f\\:[^\\:]+|i\\:\\d+|v\\:.+|k\\:.+)$"
  # VolumeDevice 字符串简写，依次捕获 name 与 devicePath；分隔符为空白或逗号，允许首尾与连续分隔符，最多两个非空段
  VOLUME_DEVICE: "^[,\\s]*([^,\\s]*)(?:[,\\s]+([^,\\s]*))?[,\\s]*$"
  # VolumeMount 字符串简写，依次捕获 name、mountPath、subPath/subPathExpr、readOnly、recursiveReadOnly 与 mountPropagation；分隔符为空白或逗号，格式匹配不区分大小写
  VOLUME_MOUNT: "(?i)^([^,\\s]+)[,\\s]+([^,\\s]+)(?:[,\\s]+([^,\\s]+))?(?:[,\\s]+(true|false))?(?:[,\\s]+(Disabled|IfPossible|Enabled))?(?:[,\\s]+(Bidirectional|HostToContainer|None))?$"
  # VolumeMount 字符串简写第 3 段是否为完整变量形式
  VOLUME_MOUNT_SUB_PATH_LIKE: "^\\$\\([^)]+\\)$"
  VOLUME:
    # Volume 字符串简写，依次捕获 type、name 与余下原文；顶层分隔符只使用空白
    SHORT: "^((?i:cm|configMap|secret|pvc|persistentVolumeClaim|emptyDir|hostPath|nfs|image|fc|iscsi|csi|api|downwardAPI))(?:\\s+([^\\s]+))(?:\\s+(.*))?$"
    # 只接受原生 map 的 volume source 短写前缀
    UNSUPPORTED_SHORT: "^(?i:ephemeral|projected)(?:\\s|$)"
    # configMap/secret 简写，依次捕获 name、optional、defaultMode、items 关键字与内容
    KEY_TO_PATH_SOURCE: "^\\s*([^,\\s]+)(?:\\s+((?i:true|false)))?(?:\\s+(\\d+))?(?:\\s+(?i:(items))\\s*\\((.*)\\))?\\s*$"
    # configMap/secret items 元素，依次捕获 key、path 与可选 mode
    KEY_TO_PATH_ITEM: "^\\s*([^,\\s]+)\\s+([^,\\s]+)(?:\\s+([^,\\s]+))?\\s*$"
    # csi 简写，依次捕获 driver、nodePublishSecretRef、fsType、readOnly、属性关键字与内容
    CSI: "^\\s*([^,\\s]+)(?:\\s+(\\S+))?(?:\\s+((?i:ext4|xfs|ntfs)))?(?:\\s+((?i:true|false)))?(?:\\s+(?i:(attr|volumeAttributes))\\s*\\((.*)\\))?\\s*$"
    # csi 属性段，依次捕获 key 与 value，分隔符为空白或冒号
    CSI_ATTRIBUTE: "^\\s*([^:\\s]+)\\s*[: ]+\\s*(.*?)\\s*$"
    # downwardAPI 简写，捕获 defaultMode 或 items 的两种组合及内容
    DOWNWARD_API: "^\\s*(?:(\\d+)(?:\\s+(?i:(items))\\s*\\((.*)\\))?|(?i:(items))\\s*\\((.*)\\))?\\s*$"
    # downwardAPI field 元素，依次捕获 path、可选 mode、fieldPath 与可选 apiVersion
    DOWNWARD_API_FIELD_ITEM: "^\\s*([^,\\s]+)(?:\\s+([^,\\s]+))?\\s+(?i:field)\\s+(\\S+)(?:\\s+([^,\\s]+))?\\s*$"
    # downwardAPI resource 元素，依次捕获 path、可选 mode、resource、containerName 与 divisor
    DOWNWARD_API_RESOURCE_ITEM: "^\\s*([^,\\s]+)(?:\\s+([^,\\s]+))?\\s+(?i:resource)\\s+(\\S+)(?:\\s+(\\S+))?(?:\\s+(\\S+))?\\s*$"
    # emptyDir 简写，依次捕获 medium 与 sizeLimit
    EMPTY_DIR: "^\\s*(?:(?i:(memory))(?:\\s+|$))?(\\S+)?\\s*$"
    # fc 简写，依次捕获 lun、fsType、readOnly、targetWWNs 关键字与内容、wwids 关键字与内容
    FC: "^\\s*(?:(\\d+)\\s+)?((?i:ext4|xfs|ntfs))(?:\\s+((?i:true|false)))?(?:\\s+(?i:(targetWWNs))\\s*\\((.*?)\\))?(?:\\s+(?i:(wwids))\\s*\\((.*?)\\))?\\s*$"
    # hostPath 简写，依次捕获绝对路径与可选 type
    HOST_PATH: "^\\s*(/\\S*)(?:\\s+((?i:\"\"|DirectoryOrCreate|Directory|FileOrCreate|File|Socket|CharDevice|BlockDevice)))?\\s*$"
    # local 简写，依次捕获绝对路径与可选 fsType
    LOCAL: "^\\s*(/\\S+)(?:\\s+((?i:ext4|xfs|ntfs)))?\\s*$"
    # image 简写，依次捕获 reference 与可选 pullPolicy
    IMAGE: "^\\s*(\\S+)(?:\\s+((?i:Always|IfNotPresent|Never)))?\\s*$"
    # iscsi 简写，依次捕获 iqn、lun、5 个位置段、chap/portals 关键字与内容、secretRef.name
    ISCSI: "^\\s*(\\S+)\\s+([0-9]+)\\s+(\\S+)(?:\\s+((?i:ext4|xfs|ntfs)))?(?:\\s+((?i:true|false)))?(?:\\s+(\\S+))?(?:\\s+(\\S+))?(?:\\s+(?i:(chap))\\s*\\(\\s*((?i:true|false))\\s*,\\s*((?i:true|false))\\s*\\))?(?:\\s+(?i:(portals))\\s*\\((.*?)\\))?(?:\\s+(\\S+))?\\s*$"
    # iscsi targetPortal 与 portals 元素：IPv4/IPv6 地址，可带可选 :port
    ISCSI_PORTAL: "^(?:\\[[0-9A-Fa-f:.%]+\\](?::[0-9]+)?|[0-9]{1,3}(?:\\.[0-9]{1,3}){3}(?::[0-9]+)?|[0-9A-Fa-f]*[:.][0-9A-Fa-f:.%]*)$"
    # nfs 简写，依次捕获 server、绝对路径与可选 readOnly
    NFS: "^\\s*(\\S+)\\s+(/\\S*)(?:\\s+((?i:true|false)))?\\s*$"
    # persistentVolumeClaim 简写，依次捕获 claimName 与可选 readOnly
    PERSISTENT_VOLUME_CLAIM: "^\\s*(\\S+)(?:\\s+((?i:true|false)))?\\s*$"
  SELECTOR:
    EQUALITY_FOR_APPS: "^([A-Za-z0-9._-]+(?:/[A-Za-z0-9._-]+)?)(?:\\s*([=]{1,2}|!=)\\s*)([A-Za-z0-9._-]+)$"
    # 集合选择器 (In/NotIn, 操作符大小写不敏感, 捕获 key/op/values)
    SET_FOR_APPS: "^([A-Za-z0-9._-]+(?:/[A-Za-z0-9._-]+)?)(?:\\s+((?i)in|(?i)notin))(?:\\s+\\((.*?)\\))$"
    # 存在性选择器 (key / !key, 捕获 not 前缀和 key)
    EXISTS_FOR_APPS: "^(!)?([A-Za-z0-9._-]+(?:/[A-Za-z0-9._-]+)?)$"
    # NodeSelectorTerm 条目, 依次捕获 ! 前缀、key、运算符、values 原文; 运算符大小写不敏感, 裸 key 与 !key 无运算符段, key 语法由 KEY_NAME_FOR_APPS / KEY_PREFIX_FOR_APPS 校验
    NODE_TERM_FOR_APPS: "(?i)^(!?)([^\\s()!]+)(?:\\s+(notin|in|!=|==|=|>|<)\\s+(.+))?$"
    # NodeSelectorTerm values 原文, 仅允许括号列表或单个不含空白、逗号与括号的 token
    NODE_TERM_VALUES_FOR_APPS: "^(\\([^()]*\\)|[^,\\s()]+)$"
    # 标签键名称段 (1-63 字符, 首尾字母数字, 中间允许 -_.)
    KEY_NAME_FOR_APPS: "^[A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?$"
    # 标签键前缀段 (点分隔 DNS 标签序列, 每段 1-63 字符, 仅小写字母数字和 -)
    KEY_PREFIX_FOR_APPS: "^[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?(\\.[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?)*$"
  NETWORK_POLICY:
    # NetworkPolicyPort 字符串简写, 依次捕获 port、可选 endPort 与可选 protocol; 分隔符 - 与 / 两侧不允许空白
    PORT: "^(\\d+)(?:-(\\d+))?(?:/([^/]+))?$"
APPS:
  DAEMON_SET:
    # DaemonSet 更新策略简写, 依次捕获必填 type、可选 maxSurge、可选 maxUnavailable; 分隔符仅空白与逗号且不可省略, type 大小写不敏感
    UPDATE_STRATEGY: "^((?i:rollingupdate|ondelete))(?:[,\\s]+(\"\"|''|\\d+%?))?(?:[,\\s]+(\"\"|''|\\d+%?))?$"
  DEPLOYMENT:
    # 部署策略简写, 依次捕获必填 type、可选 maxSurge、可选 maxUnavailable; 分隔符仅空白与逗号且不可省略, type 大小写不敏感
    STRATEGY: "^((?i:recreate|rollingupdate))(?:[,\\s]+(\"\"|''|\\d+%?))?(?:[,\\s]+(\"\"|''|\\d+%?))?$"
  ROLLING_UPDATE:
    MAX_SURGE: "^\\d+(?:%)?$"
    MAX_UNAVAILABLE: "^(?:\\d+|0*(?:100|\\d{1,2})%)$"
  STATEFUL_SET:
    # StatefulSet 更新策略简写, 依次捕获必填 type、可选 maxUnavailable、可选 partition; 分隔符仅空白与逗号且不可省略, type 大小写不敏感, 可选段可用空引号占位
    UPDATE_STRATEGY: "^((?i:rollingupdate|ondelete))(?:[,\\s]+(\"\"|''|\\d+%?))?(?:[,\\s]+(\"\"|''|\\d+))?$"
    # StatefulSet PVC 保留策略简写, 依次捕获可选 whenDeleted 与可选 whenScaled; 分隔符仅空白与逗号且不可省略, 值大小写不敏感, 空引号占位视为未设置
    PERSISTENT_VOLUME_CLAIM_RETENTION_POLICY: "^((?i:retain|delete)|\"\"|'')?(?:[,\\s]+((?i:retain|delete)|\"\"|''))?$"
BATCH:
  CRON_JOB:
    # 7 个时间宏与 @reboot，或 5 字段 Linux crontab；名称支持范围、列表与步长，步长为正整数
    SCHEDULE: "^[ \\t]*(?:@(?:yearly|annually|monthly|weekly|daily|midnight|hourly|reboot)|(?:(?:\\*|[0-5]?[0-9](?:-[0-5]?[0-9])?)(?:/[1-9][0-9]*)?)(?:,(?:\\*|[0-5]?[0-9](?:-[0-5]?[0-9])?)(?:/[1-9][0-9]*)?)*[ \\t]+(?:(?:\\*|(?:[01]?[0-9]|2[0-3])(?:-(?:[01]?[0-9]|2[0-3]))?)(?:/[1-9][0-9]*)?)(?:,(?:\\*|(?:[01]?[0-9]|2[0-3])(?:-(?:[01]?[0-9]|2[0-3]))?)(?:/[1-9][0-9]*)?)*[ \\t]+(?:(?:\\*|(?:0?[1-9]|[12][0-9]|3[01])(?:-(?:0?[1-9]|[12][0-9]|3[01]))?)(?:/[1-9][0-9]*)?)(?:,(?:\\*|(?:0?[1-9]|[12][0-9]|3[01])(?:-(?:0?[1-9]|[12][0-9]|3[01]))?)(?:/[1-9][0-9]*)?)*[ \\t]+(?:(?:\\*|(?:0?[1-9]|1[0-2]|(?i:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec))(?:-(?:0?[1-9]|1[0-2]|(?i:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)))?)(?:/[1-9][0-9]*)?)(?:,(?:\\*|(?:0?[1-9]|1[0-2]|(?i:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec))(?:-(?:0?[1-9]|1[0-2]|(?i:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)))?)(?:/[1-9][0-9]*)?)*[ \\t]+(?:(?:\\*|(?:0?[0-7]|(?i:sun|mon|tue|wed|thu|fri|sat))(?:-(?:0?[0-7]|(?i:sun|mon|tue|wed|thu|fri|sat)))?)(?:/[1-9][0-9]*)?)(?:,(?:\\*|(?:0?[0-7]|(?i:sun|mon|tue|wed|thu|fri|sat))(?:-(?:0?[0-7]|(?i:sun|mon|tue|wed|thu|fri|sat)))?)(?:/[1-9][0-9]*)?)*)[ \\t]*$"
  JOB:
    # managedBy 官方 domain-prefixed path：首段 RFC 1123 子域，斜杠后为非空 RFC 3986 HTTP 路径字符；总长 63 由调用方校验
    MANAGED_BY: "^[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?(\\.[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?)*/(?:[-A-Za-z0-9._~!$&'()*+,;=:@/]|%[0-9A-Fa-f]{2})+$"
GATEWAY:
  UDP_ROUTE:
    # 可选规则名和完整后端串。后端由 BackendRef 逐项解析。
    RULE: '^(?i:(?:([a-z0-9.-]+)\s*->\s*)?([^>]+))$'
  TCP_ROUTE:
    # 可选规则名和完整后端串。后端由 BackendRef 逐项解析。
    RULE: '^(?i:(?:([a-z0-9.-]+)\s*->\s*)?([^>]+))$'
  TLS_ROUTE:
    # 可选规则名和完整后端串。后端由 BackendRef 逐项解析。
    RULE: '^(?i:(?:([a-z0-9.-]+)\s*->\s*)?([^>]+))$'
  # 两种引用依次捕获名称、命名空间、端口、分区名或权重、类型、组分隔符和组名。
  # 第六组保留第二个斜杠，区分 group 缺省和显式空字符串。
  PARENT_REFERENCE: '^(?i:([^\s@:#/,=>]{1,253})(?:@([a-z0-9-]{1,63}))?(?::(0*(?:[1-9][0-9]{0,3}|[1-5][0-9]{4}|6[0-4][0-9]{3}|65[0-4][0-9]{2}|655[0-2][0-9]|6553[0-5])))?(?:#([a-z0-9.-]{1,253}))?(?:/([a-z][a-z0-9-]{0,62})?(?:(/)([a-z0-9.-]{0,253}))?)?)$'
  BACKEND_REF: '^(?i:([^\s@:#/,=>]{1,253})(?:@([a-z0-9-]{1,63}))?(?::(0*(?:[1-9][0-9]{0,3}|[1-5][0-9]{4}|6[0-4][0-9]{3}|65[0-4][0-9]{2}|655[0-2][0-9]|6553[0-5])))?(?:#(0*(?:[0-9]{1,6}|1000000)))?(?:/([a-z][a-z0-9-]{0,62})?(?:(/)([a-z0-9.-]{0,253}))?)?)$'
  # Gateway API v1.7 的示例按单个字段判定，简写先拆出各字段。以下示例不限制扩展值。
  # SectionName 允许 example、foo-example、example.com、foo.example.com，拒绝 example.com/bar。
  # 非空 Group 共用该格式，允许 gateway.networking.k8s.io、foo.example.com，拒绝 example.com/bar。
  # Group 还允许空字符串表示核心组，由引用模板单独保留。
  SECTION_NAME: '^(?i:[a-z0-9](?:[-a-z0-9]*[a-z0-9])?(?:\.[a-z0-9](?:[-a-z0-9]*[a-z0-9])?)*)$'
  # Hostname 允许精确域名或单个通配符首标签，标签只含小写字母数字与连字符。
  HOSTNAME: '^(\*\.)?[a-z0-9]([-a-z0-9]*[a-z0-9])?(\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*$'
  # Kind 允许 Service、HTTPRoute 等类型，拒绝 invalid/kind。
  KIND: '^(?i:[a-z](?:[a-z0-9-]{0,61}[a-z0-9])?)$'
  # Namespace 允许 example，拒绝含点的 example.com。
  NAMESPACE: '^(?i:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)$'
  GATEWAY:
    # ProtocolType：核心单值协议或自定义 <dns-subdomain>/<path>；总长 255 由调用方校验。
    PROTOCOL: '^(?:[a-zA-Z0-9](?:[-a-zA-Z0-9]*[a-zA-Z0-9])?|[a-z0-9](?:[-a-z0-9]*[a-z0-9])?(?:\.[a-z0-9](?:[-a-z0-9]*[a-z0-9])?)*\/[A-Za-z0-9]+)$'
    # AddressType：预定义类型或自定义 <dns-subdomain>/<path>；总长 253 由调用方校验。
    ADDRESS_TYPE: '^(?:Hostname|IPAddress|NamedAddress|[a-z0-9](?:[-a-z0-9]*[a-z0-9])?(?:\.[a-z0-9](?:[-a-z0-9]*[a-z0-9])?)*\/[A-Za-z0-9\/\-._~%!$&''()*+,;=:]+)$'
    # LabelValue：空字符串或首尾字母数字、内部允许 - _ .，最长 63 字符。
    LABEL_VALUE: '^(([A-Za-z0-9][-A-Za-z0-9_.]*)?[A-Za-z0-9])?$'
  # ReferenceGrant 简写：from 捕获 group、kind、namespace，to 捕获 group、kind 和可选 name；group 允许空首段。
  REFERENCE_GRANT:
    FROM: '^(?i:([a-z0-9.-]{0,253})/([a-z][a-z0-9-]{0,62})/([a-z0-9-]{1,63}))$'
    TO: '^(?i:([a-z0-9.-]{0,253})/([a-z][a-z0-9-]{0,62})(?:/([^\s/]{1,253}))?)$'
  BACKEND_TLS_POLICY:
    # targetRefs 字符串简写：<name>[#sectionName]/<kind>/<group>，依次捕获 name、可选 sectionName、kind 与 group；group 允许尾随空段。
    TARGET_REF: '^(?i:([^\s/#,]{1,253})(?:#([^\s/#,]{1,253}))?/([^/\s]{1,63})/([^/\s]*))$'
    # validation 字符串简写：<hostname>[@wellKnownCACertificates|@(<group>/<kind>/<name>, ...)][ subject (<type>:<hostname|uri>, ...)]，依次捕获 hostname、caCertificateRefs 列表、wellKnownCACertificates 与 subject 列表。
    VALIDATION: '^(?i:([^\s@]+))(?:@(?:\(([^)]*)\)|([^\s()]+)))?(?:\s+subject\s+\(([^)]*)\))?$'
    # LocalObjectReference 字符串简写：<group>/<kind>/<name>，依次捕获 group、kind 与 name；group 允许空首段。
    LOCAL_OBJECT_REFERENCE: '^(?i:([a-z0-9.-]{0,253})/([a-z][a-z0-9-]{0,62})/([^\s/]{1,253}))$'
    # SubjectAltName 字符串简写：<type>:<hostname|uri>，按首个冒号依次捕获 type 与值。
    SUBJECT_ALT_NAME: '^([^:\s]+):(.+)$'
    # BackendTLSPolicyValidation.hostname 的 PreciseHostname 格式，拒绝 IP 地址与通配符。
    PRECISE_HOSTNAME: '^[a-z0-9]([-a-z0-9]*[a-z0-9])?(\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*$'
    # SubjectAltName.uri 的 AbsoluteURI 格式，要求 scheme 与 scheme-specific-part。
    ABSOLUTE_URI: '^(([^:/?#]+):)(//([^/?#]*))([^?#]*)(\?([^#]*))?(#(.*))?$'
    # BackendTLSPolicySpec.options 键的 AnnotationKey 格式：可选 DNS 子域前缀与 1～63 字符标签。
    ANNOTATION_KEY: '^([a-z0-9]([-a-z0-9]*[a-z0-9])?(\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*/)?([A-Za-z0-9][-A-Za-z0-9_.]{0,61})?[A-Za-z0-9]$'
  GATEWAY_CLASS:
    # GatewayController 域名前缀路径：首段 DNS 子域名，斜杠后为允许的路径字符；总长 253 由调用方校验。
    CONTROLLER: '^[a-z0-9]([-a-z0-9]*[a-z0-9])?(\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*\/[A-Za-z0-9\/\-._~%!$&''()*+,;=:]+$'
    # parametersRef 字符串简写：<name>[#namespace]/<kind>/<group>，依次捕获 name、可选 namespace、kind 与 group；group 允许尾随空段。
    PARAMETERS_REF: '^(?i:([^\s/#,]{1,253})(?:#([a-z0-9-]{1,63}))?/([a-z][a-z0-9-]{0,62})/([a-z0-9.-]{0,253}))$'
  GRPC_ROUTE:
    # HeaderMatch 字符串简写：可选 type 与 <name=value>，分隔符为空白或逗号；依次捕获 type、name 与 value。
    HEADER_MATCH: '^(?:(?i:(Exact|RegularExpression))[\s,]+)?([^=,\s]+)=([^,\s]+)$'
    # GRPCRouteFilter 字符串简写：捕获 type 与 -> 后的完整配置；type 不区分大小写。
    FILTER_ARROW: '^\s*(?i:(RequestHeaderModifier|ResponseHeaderModifier|RequestMirror|ExtensionRef))\s*->\s*(.+?)\s*$'
    # HTTPHeaderFilter 字符串简写：捕获动作与括号内条目原文。
    FILTER_ACTION: '^\s*(?i:(set|add|remove))\s*\((.*)\)\s*$'
    # RequestMirror 字符串简写：捕获基础引用与可选 #percent 或 #numerator/denominator 后缀。
    FILTER_MIRROR: '^([^\s#]+)(?:#([0-9]+(?:/[0-9]+)?))?$'
    # GRPCBackendRef 字符串简写：捕获 filters 前的基础引用与括号内过滤器原文；filters 不区分大小写。
    BACKEND_REF_FILTERS: '^(\S+)\s+(?i:filters)\s*\((.*)\)\s*$'
    # HTTPHeaderFilter 动作条目：<name=value>，依次捕获 name 与 value。
    HEADER_PAIR: '^([^=,\s]+)=([^,\s]*)$'
    # SessionPersistence cookie 简写：捕获类型、可选 lifetime/name/path 段与可选 #absoluteTimeout。
    SESSION_PERSISTENCE_COOKIE: '^\s*(?i:(Cookie))\s*->\s*([^#]*)(?:#([^#]*))?\s*$'
    # SessionPersistence header 简写：捕获类型、header 名称与可选 #absoluteTimeout。
    SESSION_PERSISTENCE_HEADER: '^\s*(?i:(Header))\s*->\s*([^#]*)(?:#([^#]*))?\s*$'
    # Gateway API HeaderName / CookieName / HTTPHeaderName：合法 header 名称字符集；长度与用途由调用方校验。
    HEADER_NAME: '^[A-Za-z0-9!#$%&''*+\-.^_\x60|~]+$'
    # Gateway API SessionPersistence Duration：1～4 段数字+单位（h/m/s/ms），每段数字 1～5 位。
    DURATION: '^([0-9]{1,5}(ms|h|m|s)){1,4}$'
  HTTP_ROUTE:
    # HTTPRouteFilter 字符串简写：捕获 type 与 -> 后的完整配置；type 不区分大小写。
    FILTER_ARROW: '^\s*(?i:(RequestHeaderModifier|ResponseHeaderModifier|RequestMirror|RequestRedirect|URLRewrite|CORS|ExternalAuth|ExtensionRef))\s*->\s*(.+?)\s*$'
    # HTTPPathModifier 路径段简写：捕获 @ 后 type 与方括号内替换值；type 不区分大小写。
    PATH_MODIFIER: '^\s*@(?i:(ReplaceFullPath|ReplacePrefixMatch))\[([^\]]*)\]\s*$'
    # HTTPRequestRedirectFilter 字符串简写：依次捕获 scheme、hostname、路径段、port 与 statusCode。
    REDIRECT: '^\s*(?:(?i:(https?)):)?([^@\[\]#:\s]*)(@[A-Za-z]+\[[^\]]*\])?(?::([0-9]+))?(?:#([0-9]+))?\s*$'
    # HTTPURLRewriteFilter 字符串简写：依次捕获 hostname 与路径段。
    URL_REWRITE: '^\s*([^@\[\]\s:]*)(@[A-Za-z]+\[[^\]]*\])?\s*$'
    # HTTPRouteRetry 字符串简写：依次捕获可选 attempts/backoff 与 codes 括号内容。
    RETRY: '^\s*(?:([^,\s()]+)[,\s]+)?(?:([^,\s()]+)[,\s]+)?(?i:codes)[,\s]*\(([^()]*)\)\s*$'
    # Gateway API CORSOrigin：* 或 http(s)://host[:port]，host 允许前导通配符或单个 *。
    CORS_ORIGIN: '(^\*$)|(^(http(s)?):\/\/(((\*\.)?([a-zA-Z0-9\-]+\.)*[a-zA-Z0-9-]+|\*)(:([0-9]{1,5}))?)$)'
    # HTTPAuthConfig.path：RFC 3986 路径字符或百分号转义，长度由调用方校验。
    AUTH_PATH: '^(?:[-A-Za-z0-9/._~!$&''()*+,;=:@]|[%][0-9a-fA-F]{2})+$'
METALLB:
  BGP:
    # BGPPeer connectTime 整数秒 duration：捕获可选小时、分钟与秒数字段，拒绝毫秒、小数与其他单位。
    CONNECT_TIME: '^(?:([0-9]+)h)?(?:([0-9]+)m)?(?:([0-9]+)s)?$'
CILIUM:
  LB_IP_POOL:
    # blocks 简写，依次捕获必填 cidr、可选 start 与可选 stop；分隔符为空格或逗号，允许首尾空白
    BLOCK: '^\s*([^,\s]+)(?:[\s,]+([^,\s]+))?(?:[\s,]+([^,\s]+))?\s*$'
  BGP:
    # bgpInstances 简写，依次捕获 name、可选 localPort、可选 localASN 与小括号内 peers 原文
    INSTANCE: '^([^:()\s#@,]+)(?::([0-9]+))?(?:#([0-9]+))?\s+peers\s+\(([^()]+)\)\s*$'
    # peers 元素简写，依次捕获 -> 左侧身份段与右侧目标段；-> 两侧允许任意数量空白
    PEER: '^(\S+)\s*->\s*(\S+)$'
    # peer 身份段，依次捕获 name、可选 peerConfigRef.name 与可选 peerASN
    PEER_ID: '^([^@#\s]+)(?:@([^#\s]+))?(?:#([0-9]+))?$'
    # 行内完整 peer 条目：身份段与目标段不含空白与逗号，-> 两侧允许任意数量空白
    PEER_ITEM: '[^\s,]+\s*->\s*[^\s,]+'
    # autoDiscovery 简写，依次捕获大小写不敏感的 mode 与可选 - 后缀
    AUTO_DISCOVERY: '^((?i:defaultgateway|unnumbered))(?:-(.*))?$'
    COMMUNITY:
      # large 社区，依次捕获三段无符号数字；段范围由调用方校验
      LARGE: '^([0-9]+):([0-9]+):([0-9]+)$'
      # standard 社区，捕获必填首段与可选第二段；段数判定与范围由调用方校验
      STANDARD: '^([0-9]+)(?::([0-9]+))?$'
LOXILB:
  JWT_AUTH_PROFILE:
    # JWTAuthProfile issuer：必须以 http:// 或 https:// 开头
    ISSUER: '^https?://'
TRAEFIK:
  # Traefik CRD 时长字段 pattern：数字段可带 ns/us/µs/ms/s/m/h 单位，无单位视为秒
  DURATION: '^([0-9]+(ns|us|µs|ms|s|m|h)?)+$'
  # 从合法时长文本中逐段切分数字与可选单位，供 CEL 时长比较求和
  DURATION_PART: '([0-9]+)(ns|us|µs|ms|s|m|h)?'
  # Traefik CRD 状态码数组元素 pattern：三位状态码，可用逗号或连字符分隔组合
  STATUS: '^([1-5][0-9]{2}[,-]?)+$'
NGINX:
  # nginx 时间值：数字+单位组合，支持 ms/s/m/h/d/w/M/y
  TIME: '^([0-9]+(ms|s|m|h|d|w|M|y))+$'
  # nginx 空间大小：数字+可选 k/K/m/M/g/G
  SIZE: '^[0-9]+[kKmMgG]?$'
  # limit_req_zone rate：<n>r/s 或 <n>r/m
  RATE: '^[0-9]+r/(s|m)$'
  # 共享内存 zone：<name>:<size>
  ZONE: '^[A-Za-z_][A-Za-z0-9_]*:[0-9]+[kKmMgG]?$'
  # nginx 变量：$name 或 ${name}
  VARIABLE: '^\$([A-Za-z_][A-Za-z0-9_]*|\{[A-Za-z_][A-Za-z0-9_]*\})$'
  # HTTP 头名：token 字符集合
  HEADER_NAME: '^[A-Za-z0-9!#$%&''*+-.^_`|~]+$'
  # nginx 标识符：字母或下划线开头
  IDENT: '^[A-Za-z_][A-Za-z0-9_]*$'
  # nginx 对象名：字母、数字、点、下划线、连字符
  NAME: '^[A-Za-z0-9._-]+$'
  # 路径或地址等无需空白的简单配置值
  TOKEN: '^[^\s;{}]+$'
  # proxy_cache_path levels：1 至 3 段数字，以冒号分隔
  LEVELS: '^[0-9]+(:[0-9]+){1,2}$'
API_GROUP:
  GROUP_VERSION_DISCOVERY: "^(\\S+\\/\\S+) +([a-z0-9][a-z0-9.]*)$"
  SERVER_ADDRESS_BY_CLIENT_CIDR: "^((?:[0-9]{1,3}\\.){3}[0-9]{1,3}(?:/\\d{1,2})?)\\s+(\\S+)$"
{{- end }}
