---
change-id: fix-split-chat
updated_at: "2026-12-17T15:03:09Z"
---

# 收束正则分隔符为逗号或空格

## 目标

- 消除字符串简写正则与切分常量的分隔符不一致，受影响位置统一采用逗号或空格作为分隔符。

## 需求

- A 族简写正则中同时含逗号与空白的正负字符类统一拼写为逗号在前的 `[,\s]` / `[^,\s]`：覆盖 `ENDPOINT_ADDRESS`、`CONTAINER_RESTART_RULE`、`GRPC_ACTION`、`HORIZONTAL_POD_AUTOSCALER` 全系、`KEY_TO_PATH_SOURCE`、`KEY_TO_PATH_ITEM`、`CSI`、`DOWNWARD_API_FIELD_ITEM`、`DOWNWARD_API_RESOURCE_ITEM`、`NODE_TERM_VALUES_FOR_APPS` 与 `APPS` 策略全系中现存的 `[\s,]` 与 `[^\s,]` 拼写漂移。字符类顺序调整不改变可观察行为。
- `K8S.ENDPOINT_ADDRESS` 外层 `target` 前分隔符统一为 `[,\s]+` / `[,\s]*`；target 括号内容改为 `[apiVersion][:kind][:namespace][/name][<逗号或空格>uid][<逗号或空格>resourceVersion][<逗号或空格>fieldPath]`，其中 `apiVersion` 支持 `group/version`，`kind`、`namespace`、`name` 以 `:` 与 `/` 紧凑连接且均可省略，`uid`、`resourceVersion`、`fieldPath` 依次以逗号或空白逐槽位分隔。
- `K8S.HORIZONTAL_POD_AUTOSCALER.SCALING_RULES` 的段间分隔符由空白、逗号或分号收窄为逗号或空格，token 负类同步移除分号；分号不再作为分隔符，依赖分号分隔的输入匹配失败，token 内嵌分号由下游字段校验中断。
- 删除 `SPLIT.SPACE_COMMA_SEMICOLON` 常量；`_Capabilities.tpl` 的 capabilities 切分改用 `SPLIT.SPACE_COMMA`，分号不再作为 capabilities 列表分隔符。

## 约束

- `ENDPOINT_ADDRESS` 优先保障格式 `<ip>[,hostname][@nodeName] [target ([apiVersion][:kind][:namespace][/name][<逗号或空格>uid][<逗号或空格>resourceVersion][<逗号或空格>fieldPath])]`；该格式同时用于 `core.endpoints` subsets 的 address、`definitions.endpoint` 的 `targetRef` 与 `core.persistentVolumeSpec` 的 `claimRef`。
- `ENDPOINT_ADDRESS` target 内末尾三段保持逐槽位捕获语义，连续逗号保留空字段占位，不套用列表拆分的折叠规则。

## 非目标

- 不做全域分隔符统一：B 族 Volume 家族的仅空白分隔、C 族 `/` 紧凑记法（`PARENT_REFERENCE`、`ENDPOINT_PORT`、`CONTAINER_PORT`、`NETWORK_POLICY.PORT`、`GROUP_VERSION_DISCOVERY`）与 D 族 `#`、`@`、`:`、`-` 等紧凑符均保持不变。
- 不改动 `SPLIT.ALL`、`SPLIT.COMMA`、`SPLIT.SPACE` 及 crontab、selector 等既有分隔语义。

## 验收

- `helm lint` 通过。
- 受影响的简写在逗号或空格分隔下渲染行为与现状一致。
- `ENDPOINT_ADDRESS` 按新格式捕获 `$4-$10`：`target(v1:Service:default/web, 12, 34, metadata.name)` 依次得到 apiVersion、kind、namespace、name、uid、resourceVersion、fieldPath；`target(/web)` 等部分省略形态与 `apps/v1` 形式均正确；`target(v1:Kind:ns/name, , rv)` 保留空 uid 占位且 `rv` 落入 resourceVersion 位。
- `EndpointSubset` 地址字符串、`Endpoint` 的 `targetRef` 与 `PersistentVolumeSpec` 的 `claimRef` 均按新格式解析与渲染；旧逗号位置槽位写法不再保留 name、namespace、kind 语义。
- `SCALING_RULES` 简写依赖分号分隔时匹配失败并中断报错；capabilities 列表以分号分隔时因非法名称中断报错。

## 开放问题

- 无
