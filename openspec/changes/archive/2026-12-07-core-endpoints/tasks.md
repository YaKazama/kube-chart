# core.endpoints 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `NET` 下新增 `IPV4_LOOPBACK`、`IPV4_LINK_LOCAL`、`IPV4_LINK_LOCAL_MULTICAST`、`IPV6_LOOPBACK`、`IPV6_LINK_LOCAL`、`IPV6_LINK_LOCAL_MULTICAST`，在 `K8S` 下新增 `ENDPOINT_ADDRESS`、`ENDPOINT_PORT`、`APP_PROTOCOL`；对应 `正则与 IP 常量归属`。

- [x] T2 `templates/api-resources/Definitions/_ObjectReference.tpl`：新增 `definitions.objectReference`，按 `apiVersion`、`fieldPath`、`kind`、`name`、`namespace`、`resourceVersion`、`uid` 输出非空可选字段；对应 `ObjectReference 渲染`。

- [x] T3 `templates/api-resources/Definitions/_EndpointAddress.tpl`：新增 `definitions.endpointAddress`，按 `hostname`、`ip`、`nodeName`、`targetRef` 顺序输出，校验 `ip`（含 loopback、link-local、link-local multicast），将 `targetRef` 委托 `definitions.objectReference`；对应 `地址字符串与 target`、`地址与端口校验`。

- [x] T4 `templates/api-resources/Definitions/_EndpointPort.tpl`：新增 `definitions.endpointPort`，按 `appProtocol`、`name`、`port`、`protocol` 顺序输出，校验 `port`、`protocol`、`name`（DNS_LABEL）、`appProtocol`（label 语法）；对应 `端口字符串与校验`、`地址与端口校验`。

- [x] T5 `templates/api-resources/Definitions/_EndpointSubset.tpl`：新增 `definitions.endpointSubset`、`definitions.endpointSubset.array`、`definitions.endpointSubset.normalize`，读取并清洗 `addresses`、`notReadyAddresses`、`ports`，按该顺序输出，逐元素支持 map/string 混排，并将地址交给 `definitions.endpointAddress`、端口交给 `definitions.endpointPort`；对应 `subset 字段归一化`、`地址字符串与 target`、`端口字符串与校验`。

- [x] T6 `templates/api-resources/Core/_Endpoints.tpl`：新增 `core.endpoints`，渲染 `apiVersion`、`kind`、`metadata`、`subsets`，metadata 委托 `definitions.objectMeta`、subsets 委托 `definitions.endpointSubset`，在注释中记录 `metadata.name` 必须与 Service 同名，并回收子模板内容使用 `mustCompact`/`mustUniq` 去重去空；对应 `顶层资源与 metadata 委托`、`subsets 收集与去重`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/`：最小与原生 subsets 场景（含 `subsets` 缺失、null、空数组），`helm template` 输出 `v1/Endpoints`、metadata（含 labels、annotations）、addresses、notReadyAddresses、ports 与原生 targetRef；对应验证设计“最小有效场景”“较完整有效场景”。

- [x] V2 `/tmp/sd-kube-chart/`：地址/端口简写与对象/字符串混排，覆盖 target 完整、部分、缺省、协议缺省与大小写、端口 name/appProtocol；`helm template` 输出预期字段；对应验证设计“字符串与混排场景”。

- [x] V3 `/tmp/sd-kube-chart/`：非法 IP、loopback、link-local、link-local multicast、端口越界、未知协议、未知分隔符、非法 name/appProtocol、字段与简写不匹配、`subsets` 非数组或元素非对象、`addresses`/`notReadyAddresses`/`ports` 非数组；`helm template` 中断；对应验证设计“关键失败场景”。

- [x] V4 `/tmp/sd-kube-chart/`：重复 subset 与空 subset；`helm template` 只保留首次出现且不输出空 subset；对应验证设计“去重去空场景”。
