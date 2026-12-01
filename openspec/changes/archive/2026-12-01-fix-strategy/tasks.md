# 更新策略双零校验修复任务

## 实施

- [x] T1 `templates/api-resources/Apps/_RollingUpdateDeployment.tpl`：在 `writable-scopes` 内删除包住 `maxSurge`、`maxUnavailable` 渲染的双零判断，改为各自对非空取值直接调用 `base.field`；同步文件级契约注释的行为与边界条目及字段注释；对应 `Decision: 滚动更新模板移除双零省略`、`Decision: 契约注释同步`。
- [x] T2 `templates/api-resources/Apps/_RollingUpdateDaemonSet.tpl`：在 `writable-scopes` 内删除包住 `maxSurge`、`maxUnavailable` 渲染的双零判断，改为各自对非空取值直接调用 `base.field`；同步文件级契约注释的行为与边界条目及字段注释；对应 `Decision: 滚动更新模板移除双零省略`、`Decision: 契约注释同步`。
- [x] T3 `templates/api-resources/Apps/_DeploymentStrategy.tpl`：在 `writable-scopes` 内新增定义体顶部的 `base.env` 常量读取，并在 `ne $type "Recreate"` 分支的 `rollingUpdate` 非空 map 中、委托前以 `base.get` 与 `SYS.YAML_QUOTED` 读取两个字段、按字符折叠判定双零并以 `[apps.deploymentStrategy]` 前缀中断；同步文件级契约注释与 `rollingUpdate` 字段注释；对应 `Decision: 双零校验归属策略孙模板`、`Decision: 零值判据按字符折叠`、`Decision: 取值归一化与渲染一致`、`Decision: 错误消息各自持有`、`Decision: 契约注释同步`。
- [x] T4 `templates/api-resources/Definitions/_DaemonSetUpdateStrategy.tpl`：在 `writable-scopes` 内新增定义体顶部的 `base.env` 常量读取，并在 `ne $type "OnDelete"` 分支的 `rollingUpdate` 非空 map 中、委托前以 `base.get` 与 `SYS.YAML_QUOTED` 读取两个字段、按字符折叠判定双零并以 `[definitions.daemonSetUpdateStrategy]` 前缀中断；同步文件级契约注释与 `rollingUpdate` 字段注释；对应 `Decision: 双零校验归属策略孙模板`、`Decision: 零值判据按字符折叠`、`Decision: 取值归一化与渲染一致`、`Decision: 错误消息各自持有`、`Decision: 契约注释同步`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart：经真实 `apps.deployment` 链路渲染 `{maxSurge: 0, maxUnavailable: 0}`、`{maxSurge: "0%", maxUnavailable: "00%"}`、`{maxSurge: 0, maxUnavailable: "0%"}`、`{maxSurge: "0", maxUnavailable: "00%"}`、`{maxSurgeAlias: 0, maxSurge: 5, maxUnavailable: 0}` 与字符串简写 `RollingUpdate 0 0` 均以 `[apps.deploymentStrategy]` 前缀中断，单零、两侧缺失、两侧均非零、`Recreate 0 0` 与 `{type: Recreate, rollingUpdate: {maxSurge: 0, maxUnavailable: 0}}` 的输出与当前一致。
- [x] V2 `/tmp/sd-kube-chart/` 最小 application Chart：经真实 `apps.daemonSet` 链路渲染与 V1 对应的双零写法与字符串简写 `RollingUpdate 0 0` 均以 `[definitions.daemonSetUpdateStrategy]` 前缀中断，单零、两侧缺失、两侧均非零、`OnDelete 0 0` 与 `{type: OnDelete, rollingUpdate: {maxSurge: 0, maxUnavailable: 0}}` 的输出与当前一致。
- [x] V3 `/tmp/sd-kube-chart/` 最小 application Chart：直接调用真实 `apps.rollingUpdateDeployment` 与 `apps.rollingUpdateDaemonSet`，验证双零各自渲染两个字段且不中断、单零与空输入不变、`{maxUnavailable: "101%"}` 与 `{maxSurge: "abc"}` 仍由对应滚动更新模板前缀中断。
- [x] V4 静态检查四个 write boundary：契约注释与字段注释已同步、无冲突标记、无行尾空白、文件末尾单换行；检索确认双零判定只存在于两个策略模板，滚动更新模板不再包含双零判断。
