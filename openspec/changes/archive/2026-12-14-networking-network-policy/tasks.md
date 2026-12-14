# networking.networkPolicy 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `K8S` 下新增 `NETWORK_POLICY.PORT` 常量，值为 `^(\d+)(?:-(\d+))?(?:/([^/]+))?$`；对应 `Decision: 常量归属` 与 `Dependency: base.env`。
- [x] T2 `templates/base/_validate.tpl`：新增 `base.net.cidr`，按最后一个 `/` 拆分并复用 `NET.IPV4` / `NET.IPV6` 与 `TYPES.POSITIVE_INT`，校验前缀上限并拒绝 `%zone`；对应 `Decision: CIDR 能力拆分` 与 `Dependency: base.net.cidr`。
- [x] T3 `templates/base/_validate.tpl`：新增 `base.net.cidr.contains`，仅接受 IPv4 CIDR，要求 `value` 前缀不小于 `cidr` 前缀且前 `cidr` 前缀位相同，用 `printf "%032b"` 与 `substr` 比较后返回 `"true"` / `"false"`；对应 `Decision: CIDR 能力拆分` 与 `Dependency: base.net.cidr.contains`。
- [x] T4 `templates/api-resources/Definitions/_IPBlock.tpl`：新建 `definitions.ipBlock`，按 `cidr`、`except` 顺序渲染，`cidr` 必填并委托 `base.net.cidr`，`except` 先按 `SPLIT.SPACE_COMMA` 拆分再逐项校验，IPv4 越界与跨地址族时 `fail`；对应 `Decision: except 归属校验` 与 `Requirement: IPBlock`。
- [x] T5 `templates/api-resources/Definitions/_NetworkPolicyPeer.tpl`：新建 `definitions.networkPolicyPeer`，三字段互斥与全缺 `fail`，空 map selector 直出、非空委托 `definitions.labelSelector`；对应 `Decision: peer 互斥与空值`、`Decision: 原生空对象拒绝` 与 `Requirement: NetworkPolicyPeer`。
- [x] T6 `templates/api-resources/Definitions/_NetworkPolicyPort.tpl`：新建 `definitions.networkPolicyPort`，按 `endPort`、`port`、`protocol` 顺序渲染，区分命名端口与数字端口并完成范围、共存、协议归一化与三字段全缺 `fail`；对应 `Decision: 端口归一化`、`Decision: 协议归一化`、`Decision: 原生空对象拒绝` 与 `Requirement: 原生端口规则`。
- [x] T7 `templates/api-resources/Definitions/_NetworkPolicyEgressRule.tpl`：新建 `definitions.networkPolicyEgressRule`，按 `ports`、`to` 顺序渲染并去重去空，规则对象既无 `ports` 也无 `to` 时 `fail`；对应 `Decision: 数组清洗`、`Decision: 原生空对象拒绝` 与 `Requirement: 数组字段清洗`。
- [x] T8 `templates/api-resources/Definitions/_NetworkPolicyIngressRule.tpl`：新建 `definitions.networkPolicyIngressRule`，按 `from`、`ports` 顺序渲染并去重去空，规则对象既无 `from` 也无 `ports` 时 `fail`；对应 `Decision: 数组清洗`、`Decision: 原生空对象拒绝` 与 `Requirement: 数组字段清洗`。
- [x] T9 `templates/api-resources/Networking/_NetworkPolicySpec.tpl`：新建 `networking.networkPolicySpec`，实现 `egress` / `ingress` 的形态判别、抽象行与抽象端口归一化、`podSelector` 可选并在空值时省略、`policyTypes` 归一化与固定顺序、规则级去重；对应 `Decision: 数组元素形态判别`、`Decision: 抽象行到原生结构的归一化`、`Decision: 两条抽象规则边界`、`Decision: selector 委托与空 map 处理` 与 `Requirement: policyTypes`。
- [x] T10 `templates/api-resources/Networking/_NetworkPolicy.tpl`：新建 `networking.networkPolicy`，写入资源身份并固定输出 `apiVersion`、`kind`，委托 `definitions.objectMeta` 与 `networking.networkPolicySpec`；对应 `Decision: 顶层资源身份与透传` 与 `Requirement: 顶层 NetworkPolicy 资源`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/`：以 `file://` 依赖加载本 Chart，`helm template` 渲染 `name` + `podSelector: {}`，断言只输出 `apiVersion`、`kind`、`metadata`，且不输出 `spec`。
- [x] V2 `/tmp/sd-kube-chart/`：渲染原生 map 的 `ingress` 与 `egress`（含 `ports` 范围、命名端口、`ipBlock.except`、`namespaceSelector` + `podSelector` 组合与协议小写），断言字段顺序、协议归一化与 `except` 去重去空；同一语义改用抽象行输入，断言两种形态渲染结果一致。
- [x] V3 `/tmp/sd-kube-chart/`：渲染抽象行 `10.0.0.0/8 -> 80/TCP 443`、`-> 53/UDP`、`10.0.0.0/8 10.1.0.0/16 ->` 与 `->`，断言前三条生成对应规则、第四条被丢弃，且 `port` 为整数、`endPort` 与 `protocol` 位置正确。
- [x] V4 `/tmp/sd-kube-chart/`：渲染 `policyTypes: ["egress", "INGRESS", "ingress"]` 与 `["Ingress, Egress"]`，断言输出均为 `["Ingress", "Egress"]`；渲染 `except: ["10.1.0.0/16, 10.2.0.0/16"]`，断言拆分生效；渲染重复 `egress` 规则，断言规则级去重生效。
- [x] V5 `/tmp/sd-kube-chart/`：逐一构造失败输入（`podSelector` 非 map、`policyTypes` 非法值、抽象行缺 `->`、端口越界、`90-80`、`http/foo`、非法命名端口、裸 IP CIDR、IPv4 `except` 越界、跨地址族 `except`、`ipBlock` 与 selector 并存、原生空规则对象、原生空端口对象、原生空 peer），断言 `helm template` 非零退出且失败信息含对应字段名。
- [x] V6 `/tmp/sd-kube-chart/`：渲染 `cidr` 为 IPv4 与 IPv6、`except` 含合法 IPv4 子网与非法 IPv6 跨界项，断言 IPv4 越界 `fail`、IPv6 归属不校验；渲染含 `%eth0` 的 CIDR，断言 `fail`。
- [x] V7 `templates/base/_env.tpl` 与 `templates/base/_validate.tpl` 静态检查：确认 `NETWORK_POLICY.PORT` 为新增键、既有常量键未改动，且 `base.net.cidr` 与 `base.net.cidr.contains` 的 `define` 名称无重复、文件末尾单一换行。
