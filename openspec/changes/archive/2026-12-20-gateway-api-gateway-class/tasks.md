# Gateway API GatewayClass 模板任务

## 实施

- [x] T1 `templates/base/_env.tpl`：在 `GATEWAY` 下新增 `GATEWAY_CLASS` 常量子树，覆盖 `CONTROLLER` 与 `PARAMETERS_REF`。
- [x] T2 `templates/api-resources/Definitions/_ObjectMeta.tpl`：在 `namespace` 契约注释与集群级资源排除列表中补充 `GatewayClass`，使 `metadata.namespace` 不输出。
- [x] T3 `templates/extensions/gateway-api/Definitions/_ParametersReference.tpl`：新增 `gateway-api.definitions.parametersReference` 与 `.normalize`，处理 `group`、`kind`、`name`、`namespace` 字段校验、归一化及 `<name>[#namespace]/<kind>/<group>` 解析。
- [x] T4 `templates/extensions/gateway-api/Infrastructure/_GatewayClassSpec.tpl`：新增 `gateway-api.infrastructure.gatewayClassSpec`，提级渲染 `controllerName`、`parametersRef`、`description`，处理 `parametersRef` 对象/字符串形态分派与字段校验。
- [x] T5 `templates/extensions/gateway-api/Infrastructure/_GatewayClass.tpl`：新增 `gateway-api.infrastructure.gatewayClass`，固定资源身份并委托 `definitions.objectMeta` 与 `gateway-api.infrastructure.gatewayClassSpec` 渲染。

## 验证

- [x] V1 `GatewayClass 资源入口与扁平 Spec 渲染`：在最小 application Chart 中通过 `helm template` 渲染最小有效扁平输入、带 `namespace` 输入与缺失必填输入；预期最小输入输出固定 `apiVersion`/`kind`/`metadata`/`spec` 且无 `status`，`metadata` 不输出 `namespace`，缺失时中断。加载真实 `templates/base`、`definitions.objectMeta` 与新建模板，不使用 fixture 替代。
- [x] V2 `controllerName 与 description 校验`：渲染合法 `controllerName`/`description`、description 省略输入及非法 controllerName/description 输入；预期合法输入按原拼写渲染，description 空值省略，缺失、格式、类型、长度非法时中断。加载真实新模板与 `base.env`。
- [x] V3 `parametersRef 原生对象与抽象字符串`、`ParametersReference 字段校验与归一化`：渲染原生对象与抽象字符串等价输入、核心 API 组尾随空段、可选 namespace、空值省略与非法输入；预期等价一致，group/namespace 转小写、kind/name 保留、缺失或非法字段中断。加载真实新模板与 `base.env`。
- [x] V4 正则边界：使用真实 `base.env` 覆盖 `GATEWAY_CLASS.CONTROLLER` 典型匹配与不匹配、`PARAMETERS_REF` 带/不带 namespace、尾随空 group、非法简写与非法输入类型；预期按规格渲染或中断。
