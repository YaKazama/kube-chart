# core.node 任务

## 实施

- [x] T1 `templates/api-resources/Core/_Node.tpl`：新增 `core.node`，固定 Node 资源封装、按官方字段顺序委托 metadata 与 spec，并过滤 `namespace`；对应 `固定 Node 资源封装`、`委托并收口 Node metadata` 和 `透传 NodeSpec 委托`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart：使用真实基础依赖和 `core.nodeSpec` 有效 fixture 执行 `helm template`，验证最小有效输入的字段顺序与 Node 资源身份；对应 `Node 资源输出`。
- [x] V2 `/tmp/sd-kube-chart/` 最小 application Chart：执行 `helm template` 验证较完整输入不输出 `metadata.namespace`、`status`，并确认 `core.nodeSpec` fixture 可见透传上下文；对应 `Node 元数据范围` 和 `NodeSpec 上下文委托`。
- [x] V3 `/tmp/sd-kube-chart/` 隔离 fixture：让 `core.nodeSpec` 返回非法 YAML 或空 map，执行 `helm template` 并验证以 `[core.node] spec` 失败；对应 `NodeSpec 上下文委托`。
- [x] V4 `/tmp/sd-kube-chart/` 隔离 fixture：让 metadata 依赖返回非法 YAML，执行 `helm template` 并验证以 `[core.node] metadata` 失败；对应 `Node 元数据范围`。
