# core-service-spec 任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `K8S` 下新增 `SERVICE_PORT` 常量，全量锚定 `<port>[:nodePort][=targetPort][/protocol][@appProtocol][#name]`，内联端口 1-65535 范围与协议枚举 `TCP`/`UDP`/`SCTP`。
- [x] T2 `templates/api-resources/Definitions/_ClientIPConfig.tpl`：新增 `definitions.clientIPConfig`，接受 map 或 `timeoutSeconds` 标量，按 1-86400 校验并渲染 `timeoutSeconds`。
- [x] T3 `templates/api-resources/Definitions/_SessionAffinityConfig.tpl`：新增 `definitions.sessionAffinityConfig`，接受 map 或整数/纯数字 string，标量归一为 `clientIP.timeoutSeconds` 后委托 `definitions.clientIPConfig`。
- [x] T4 `templates/api-resources/Definitions/_ServicePort.tpl`：新增 `definitions.servicePort`，接受 map 或 string 简写，使用 `K8S.SERVICE_PORT` 解析并渲染 `appProtocol`、`name`、`nodePort`、`port`、`protocol`、`targetPort`。
- [x] T5 `templates/api-resources/Core/_ServiceSpec.tpl`：新增 `core.serviceSpec`，按官方字段顺序渲染 20 个 ServiceSpec 字段，`ports` 元素委托 `definitions.servicePort`，`sessionAffinityConfig` 委托 `definitions.sessionAffinityConfig`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/core-service-spec/evidence/`：最小 application Chart 调用 `core.serviceSpec` 渲染完整字段，核对输出顺序为 `ports`、`selector`、`sessionAffinity`、`type`，空输入输出空内容，`allocateLoadBalancerNodePorts: false` 输出；预期通过。
- [x] V2 `/tmp/sd-kube-chart/core-service-spec/evidence/`：覆盖 `ports` 的 `80`、`80:30080`、`80=8080`、`80:30080=8080/tcp@kubernetes.io/h2c#http`、`53/UDP`、`80=http`、map 元素及混排；预期输出与原生 map 一致且大小写归一为官方枚举。
- [x] V3 `/tmp/sd-kube-chart/core-service-spec/evidence/`：覆盖 `ports` 失败边界 `80/icmp`、缺 `port`、字符串 `70000`、map `70000` 与 `0`、分隔符含空白、非数组与非法元素类型；预期字符串端口越界给出格式说明、map 端口越界给出 1-65535 范围，其余以对应模板前缀中断。
- [x] V4 `/tmp/sd-kube-chart/core-service-spec/evidence/`：覆盖 `sessionAffinityConfig` 的 map、整数、纯数字 string 及失败边界空字符串、非整数、`0`、`86401`；预期一致渲染或中断。
- [x] V5 `/tmp/sd-kube-chart/core-service-spec/evidence/`：覆盖 ServiceSpec 枚举归一化（小写输入）与非法枚举、`healthCheckNodePort` 越界、IP/CIDR、RFC-1123、`appProtocol` 与 `name` 格式校验；预期按规格输出或中断。
