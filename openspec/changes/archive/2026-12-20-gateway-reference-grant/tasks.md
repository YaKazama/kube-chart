# Gateway API ReferenceGrant 任务

## 实施

- [x] T1 `templates/extensions/gateway-api/PolicySecurity/_ReferenceGrant.tpl`：新增 `gateway-api.policySecurity.referenceGrant`，固定 `apiVersion: gateway.networking.k8s.io/v1` 与 `kind: ReferenceGrant`，按 `apiVersion`、`kind`、`metadata`、`spec` 顺序渲染；`metadata` 以 `.` 委托 `definitions.objectMeta`，`spec` 以 `.` 委托 `gateway-api.policySecurity.referenceGrantSpec`，空输出或非法 YAML 时中断；对应 `ReferenceGrant 资源渲染`、`顶层资源标识与字段顺序`、`metadata 渲染`、`spec 委托`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/gateway-reference-grant/evidence/` 最小有效输入：最小 application Chart 提供同名 `gateway-api.policySecurity.referenceGrantSpec` fixture 与含 `name` 的上下文，执行 `helm template`；预期输出只含一个 `ReferenceGrant`，字段依次为 `apiVersion: gateway.networking.k8s.io/v1`、`kind: ReferenceGrant`、`metadata`、`spec`，且 fixture 收到顶层 `.` 上下文。
- [x] V2 `/tmp/sd-kube-chart/gateway-reference-grant/evidence/` 较完整有效输入：输入 `name`、`namespace`、`labels`、`annotations`、`status` 与冲突的 `apiVersion`、`kind`、`_pkind`，执行 `helm template`；预期 `metadata` 由真实 `definitions.objectMeta` 渲染并包含对应字段，`apiVersion` 与 `kind` 保持固定值，输出不含 `status` 与内部私有控制键。
- [x] V3 `/tmp/sd-kube-chart/gateway-reference-grant/evidence/` 关键失败输入：fixture 分别返回空内容与非法 YAML，执行 `helm template`；预期渲染中断且错误信息包含 `[gateway-api.policySecurity.referenceGrant] spec`。
