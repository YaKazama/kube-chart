# Gateway API v1.7 UDPRoute 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：仅给 `base.env` 增加设计表中 9 个 GATEWAY 正则键及注释，覆盖大小写、全量匹配、可选捕获、枚举及端口和权重范围。
- [x] T2 `templates/extensions/gateway-api/Definitions/_ParentReference.tpl`：新增 `gateway-api.definitions.parentReference`，归一化对象及简写，区分六种后缀，按序输出父引用并校验名称、分区和端口。
- [x] T3 `templates/extensions/gateway-api/Definitions/_BackendRef.tpl`：新增 `gateway-api.definitions.backendRef`，归一化对象及简写，区分六种后缀，校验 Service 端口与权重，按序保留空组及零权重。
- [x] T4 `templates/extensions/gateway-api/Routing/_UDPRouteSpec.tpl`：新增 `gateway-api.routing.udpRouteSpec`，按序处理父引用及选择组合、默认网关枚举、规则数组或字符串和后端列表，校验数量，向两个引用模板委托独立元素并保留顺序。
- [x] T5 `templates/extensions/gateway-api/Routing/_UDPRoute.tpl`：新增 `gateway-api.routing.udpRoute`，固定资源头和身份，隔离私有键，委托 ObjectMeta，透传当前上下文给规格模板，保持嵌套字段顺序。

## 验证

在最小 application Chart 中执行 `helm template`，每组装载真实模板、`base.env` 和实际依赖，不用同名 fixture。按 [验证设计](design.md#验证设计) 核对完整场景，成功时比较 YAML 顺序及解析值，失败时核对非零退出与具体原因。

- [x] V1 `gateway-api.routing.udpRoute`：执行 A 组，检查四个完整模板名的调用、最小与完整资源、字段顺序、上下文隔离，命名来源或规格缺失时失败。
- [x] V2 `gateway-api.routing.udpRouteSpec`：执行 B 组，两种规则输入输出等价，非法集合、简写和类型均失败。
- [x] V3 `gateway-api.routing.udpRouteSpec`：执行 C 组，校验父引用数量、选择集合与组合唯一性、枚举归一化及相应失败边界。
- [x] V4 `gateway-api.definitions.parentReference`、`gateway-api.definitions.backendRef`：执行 D 组，用真实正则对照对象与简写，检查典型和边界匹配、空捕获与显式空组，不匹配及类型错误时失败。
- [x] V5 `gateway-api.definitions.parentReference`、`gateway-api.definitions.backendRef`：执行 E 组，检查条件必填、十进制整数、极值和零权重，缺必填端口、越界及非法数值时失败。
