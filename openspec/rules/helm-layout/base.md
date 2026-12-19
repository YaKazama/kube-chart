# 公共模板

- `base/` 提供取值、校验、转换、序列化、路径、错误及 Kubernetes 基础值等无状态原子能力和项目级基础类型。
- 新资源所需的通用校验与归一化先放在 `api-resources/Definitions` 所属定义内，两个及以上 API 组共用时才提升到 `base`。新增能力遵循 [依赖组合](../designs.md#依赖组合)。
- 模板文件平铺在 `templates/base/` 下，文件名使用 `_<小写能力名>.tpl`，模板名使用 `base.<能力>`。
