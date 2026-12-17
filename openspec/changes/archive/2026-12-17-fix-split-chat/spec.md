---
updated_at: "2026-12-17T15:03:09Z"
---

# 收束正则分隔符为逗号或空格规格

## ADDED Requirements

### Requirement: A 族简写分隔符拼写统一

系统 MUST 将 A 族简写正则中同时含逗号与空白的正负字符类统一采用逗号在前拼写（`[,\s]` / `[^,\s]`）；该统一 MUST NOT 改变任何匹配接受性与捕获结果。

#### Scenario: 行为等价

- **WHEN** 任一 A 族简写（如 `SERVICE_REFERENCE`、`METRIC_TARGET`、`DEPLOYMENT.STRATEGY`、`GRPC_ACTION`、`KEY_TO_PATH_SOURCE`、`NODE_TERM_VALUES_FOR_APPS` 等）被解析
- **THEN** 匹配接受性与捕获分组结果与统一前完全一致

### Requirement: ENDPOINT_ADDRESS target 紧凑引用格式

系统 MUST 将 `ENDPOINT_ADDRESS` target 括号内容改为 `[apiVersion][:kind][:namespace][/name][<逗号或空格>uid][<逗号或空格>resourceVersion][<逗号或空格>fieldPath]` 格式，外层 `target` 前分隔符统一为 `[,\s]` 拼写；`apiVersion`、`kind`、`namespace`、`name` 以 `:` 与 `/` 紧凑连接且均可省略，后三段依次以逗号或空白逐槽位分隔，连续分隔符 MUST NOT 折叠，以免中间空字段右移。

#### Scenario: 紧凑段捕获

- **WHEN** 输入为 `target(v1:Service:default/web)` 或 `target(apps/v1:Deployment:default/web)`
- **THEN** 依次捕获 apiVersion、kind、namespace、name 为 `v1`、`Service`、`default`、`web` 或 `apps/v1`、`Deployment`、`default`、`web`

#### Scenario: 部分省略

- **WHEN** 输入为 `target(/web)`、`target(:Service:default/web)` 等部分省略形态
- **THEN** 省略段的捕获为空字符串，其余段落入对应位置

#### Scenario: 尾段逐槽位与空占位保留

- **WHEN** target 内末尾三段以逗号或空白分隔（如 `target(v1:Kind:ns/name, 12, 34, metadata.name)`），或以连续分隔符保留空字段（如 `target(v1:Kind:ns/name, , rv)`）
- **THEN** `12`、`34`、`metadata.name` 依次落入 uid、resourceVersion、fieldPath；空占位保留，`rv` 落入 resourceVersion 位

#### Scenario: 消费者同步

- **WHEN** `EndpointSubset` 地址字符串、`Endpoint` 的 `targetRef` 或 `PersistentVolumeSpec` 的 `claimRef` 以新格式书写
- **THEN** 三个消费方按新格式取值，并渲染出对应的 ObjectReference 字段

### Requirement: SCALING_RULES 分隔符收窄

系统 MUST 将 `K8S.HORIZONTAL_POD_AUTOSCALER.SCALING_RULES` 的段间分隔符收窄为逗号或空格，并同步从 token 负类移除分号；分号 MUST NOT 再作为分隔符，依赖分号分隔的输入 MUST 匹配失败并按既有非法输入路径中断。

#### Scenario: 逗号或空格分隔

- **WHEN** 各段以逗号或空格分隔
- **THEN** 匹配成功，`$1-$4` 捕获与渲染结果与收窄前一致

#### Scenario: 分号分隔中断

- **WHEN** 输入以分号作为段间分隔符（如 `0;MAX;policies (...)`）
- **THEN** 匹配失败，渲染中断并报错

#### Scenario: token 内嵌分号由下游校验中断

- **WHEN** 分号出现在 token 内部（如 `310 Min;0.1 policies (...)`）
- **THEN** 匹配成功，随后由下游字段校验（selectPolicy 枚举或 Quantity 校验）中断报错

### Requirement: capabilities 列表分隔符收窄

系统 MUST 将 capabilities `add`/`drop` 列表的拆分分隔符收窄为逗号或空格；分号 MUST NOT 再作为拆分分隔符。

#### Scenario: 逗号或空格拆分

- **WHEN** capabilities 元素以逗号或空格分隔
- **THEN** 拆分、名称校验、大写归一与去重结果与收窄前一致

#### Scenario: 分号不再拆分

- **WHEN** 单个 capabilities 元素内含分号（如 `NET_ADMIN;SYS_TIME`）
- **THEN** 该元素不按分号拆分，整体作为名称校验并因非法名称中断渲染

## 非目标

- 不改变 B 族 Volume 家族仅空白分隔、C 族 `/` 紧凑记法（`PARENT_REFERENCE`、`ENDPOINT_PORT`、`CONTAINER_PORT`、`NETWORK_POLICY.PORT`、`GROUP_VERSION_DISCOVERY`）与 D 族 `#`、`@`、`:`、`-` 等紧凑符的分隔语义。
- 不改动 `SPLIT.ALL`、`SPLIT.COMMA`、`SPLIT.SPACE` 及 crontab、selector 等既有分隔语义。
- 不保留 `ENDPOINT_ADDRESS` target 内旧的位置槽位写法 `<name>[,namespace][,kind][,apiVersion]`；新格式只保证 `$1-$10` 的捕获数量与紧凑段解析，不新增其他分隔符。
