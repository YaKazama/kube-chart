# fix-min-ready-seconds设计

## 技术目标

- capability：`apps.minReadySeconds`
- artifact-type：Helm library Chart 命名模板字段行为
- target：`apps.deploymentSpec`、`apps.daemonSetSpec`、`apps.statefulSetSpec`、`apps.replicaSetSpec` 的 `minReadySeconds` 字段

## 设计决策

### Decision: 移除 0 值门禁

- requirements：`minReadySeconds 显式 0 渲染`、`既有类型与范围校验保持`
- choice：四个模板在 `minReadySeconds` 原始值存在时直接执行 `base.get` → 剥离 YAML 标量引号 → `base.int` → `base.int.range [0, 2147483647]` → `base.field`，不再判断值是否大于 0；删除只服务于该门禁的中间变量。
- rationale：`base.int` 对 0 输出 `"0"`，`base.field` 对非空渲染结果直接输出，因此移除门禁即可渲染显式 0，且与 `replicas` 的显式 0 处理一致；类型与范围校验链路不变。

### Decision: 契约注释同步

- requirements：`minReadySeconds 显式 0 渲染`
- choice：同步四个模板的整体契约“行为”行、字段注释与 `ReplicaSetSpec` 的边界说明，移除“显式 0 视为未设置”的表述。
- rationale：命名模板注释必须与当前可观察行为一致。

## 依赖契约

### Dependency: `base.get`

- availability：`existing`
- source：`templates/base/_get.tpl`
- operation：`consume`
- input：`list [上下文, "minReadySeconds"]`
- output：字段缺失时为空输出，存在时为 YAML 字符串
- ownership：只负责取值与别名；字段生效条件由四个 spec 模板负责

### Dependency: `base.env`

- availability：`existing`
- source：`templates/base/_env.tpl`
- operation：`consume`
- input：空字符串 `""`
- output：常量 map；本 change 只读取 `SYS.YAML_QUOTED`
- ownership：只提供静态正则常量，不参与字段生效判断

### Dependency: `base.int`

- availability：`existing`
- source：`templates/base/_types.tpl`
- operation：`consume`
- input：int、int64、无小数 float64 或整数字符串
- output：十进制整数字符串；小数、越界与非整数输入中断
- ownership：只做整数归一化

### Dependency: `base.int.range`

- availability：`existing`
- source：`templates/base/_validate.tpl`
- operation：`consume`
- input：`list [整数, 0, 2147483647]`
- output：范围内的数值；越界时中断
- ownership：只做闭区间校验

### Dependency: `base.field`

- availability：`existing`
- source：`templates/base/_field.tpl`
- operation：`consume`
- input：`list ["minReadySeconds", 整数, "base.int"]`
- output：非空渲染结果输出 `minReadySeconds: <value>`；`base.int` 对 0 输出 `"0"`，因此 0 会正常输出
- ownership：只负责渲染已归一化值

## 代码边界

### `templates/api-resources/Apps/_DeploymentSpec.tpl`

- access：`write`
- operations：`update` `minReadySeconds` 契约行为行、字段注释与处理闭环
- writable-scopes：`minReadySeconds` 的契约行、字段注释、取值与渲染块

### `templates/api-resources/Apps/_DaemonSetSpec.tpl`

- access：`write`
- operations：`update` `minReadySeconds` 契约行为行、字段注释与处理闭环
- writable-scopes：`minReadySeconds` 的契约行、字段注释、取值与渲染块

### `templates/api-resources/Apps/_StatefulSetSpec.tpl`

- access：`write`
- operations：`update` `minReadySeconds` 契约行为行、字段注释与处理闭环
- writable-scopes：`minReadySeconds` 的契约行、字段注释、取值与渲染块

### `templates/api-resources/Apps/_ReplicaSetSpec.tpl`

- access：`write`
- operations：`update` `minReadySeconds` 契约行为行、字段注释、边界说明与处理闭环
- writable-scopes：`minReadySeconds` 的契约行、字段注释、边界说明、取值与渲染块

### `templates/base/_get.tpl`

- access：`read`
- operations：`consume` 取值与别名契约

### `templates/base/_env.tpl`

- access：`read`
- operations：`consume` `SYS.YAML_QUOTED` 常量

### `templates/base/_types.tpl`

- access：`read`
- operations：`consume` `base.int` 契约

### `templates/base/_validate.tpl`

- access：`read`
- operations：`consume` `base.int.range` 契约

### `templates/base/_field.tpl`

- access：`read`
- operations：`consume` `base.field` 渲染契约

## 验证设计

- 四个资源分别以原生 0、字符串 `"0"`、缺失、空字符串与正整数 30 输入，验证显式 0 渲染、缺失/为空省略、正值不变。
- 四个资源分别以 -1、小数、大于 2147483647 与非整数字符串输入，验证中断行为与错误信息。
- 验证使用新建最小 application Chart 加载真实 `templates/base` 与四个目标模板，不使用同名 fixture。
