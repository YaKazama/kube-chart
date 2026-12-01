# apps.deploymentSpec strategy 修复任务

## 实施

- [x] T1 `templates/base/_env.tpl`：把 `APPS.DEPLOYMENT.STRATEGY` 改为 `type` 必填、分隔符仅空白与逗号，并同步常量注释；对应 `字符串简写正则收束`。
- [x] T2 `templates/api-resources/Apps/_RollingUpdateDeployment.tpl`：撤销本 change 早前引入的 `trimAll "\"'"` 折叠与 `if and` 合并判断，恢复既有取值形态，并把文件级契约注释与字段注释恢复为匹配表述；对应 `捕获值在归一化时清洗`。
- [x] T3 `templates/api-resources/Apps/_DeploymentStrategy.tpl`：在 `type` 不为 `Recreate` 时把非 map 的 `rollingUpdate` 改为中断，并同步契约注释与字段注释；对应 `非 map rollingUpdate 下沉到字段拥有者`。
- [x] T4 `templates/api-resources/Apps/_DeploymentSpec.tpl`：`strategy` 段改为 map 直传、string 简写单次解析且捕获值在归一化时 trimAll 清洗、子模板空输出省略，并同步契约注释与字段注释；对应 `map 与 string 单点分派`、`type 归一化只做一次`、`捕获值在归一化时清洗`、`子模板空输出不中断`。

## 验证

- [x] V1 `/tmp/sd-kube-chart/` 最小 application Chart：加载四个 write boundary 与真实依赖，用 `apps.deployment` 渲染 `RollingUpdate 1 30%`、`RollingUpdate,1,30%`、`RollingUpdate, 1 30%`、`Recreate`、`rollingupdate 1`、`RollingUpdate "" 30%`、`RollingUpdate '' 30%`、`RollingUpdate "" ""`，验证输出正确且等价写法一致。
- [x] V2 `/tmp/sd-kube-chart/` 最小 application Chart：渲染 `1 30%`、`BlueGreen`、`RollingUpdate 1 30% 5`、`RollingUpdate:1`、`RollingUpdate/1`、`RollingUpdate|1`、`RollingUpdate*1`、`RollingUpdate^1`、`RollingUpdate@1`、`RollingUpdate#1`、`RollingUpdate1`，验证全部以 `[apps.deploymentSpec] strategy:` 中断。
- [x] V3 `/tmp/sd-kube-chart/` 最小 application Chart：渲染 `{rollingUpdate: {maxSurge: 1}}`、`{}`、`{type: Recreate, rollingUpdate: {maxSurge: 1}}`、`{type: Recreate, rollingUpdate: invalid}`、`{rollingUpdate: invalid}`、`{type: RollingUpdate, rollingUpdate: [1]}`、`{type: RollingUpdate, rollingUpdate: {}}`、`{type: RollingUpdate, rollingUpdate: ""}`，验证 map 直传、不补 `type`、空输出省略与 `[apps.deploymentStrategy] rollingUpdate:` 中断。
- [x] V4 静态检查四个 write boundary 的注释位置、空白、冲突标记与文件末尾换行；不声明完整 Chart 发布检查。
