# Values、Schema 与用户配置规则

- 只为已实现且已验证的字段维护用户配置契约。
- 每个已实现字段在当前规格中记录类型、必填性、默认行为和关键约束。
- 本 Chart 为 library Chart，不维护 `values.schema.yaml` 或 Helm `values.schema.json`；模板入参结构由按模板拆分的 `schemas/<group>/<Name>.schema.yaml` 记录，仅作结构参考与外部校验输入，运行时校验由 `base.get` 承担。
- 所有顶层字段声明类型；必填字段进入 `required`；枚举、互斥和依赖关系显式表达。
- 所有 integer 类型的字段均接受整数与去除首尾空白后仅由十进制数字组成、可含前导零的纯数字字符串；字符串不接受正负号，按十进制归一化为 integer 输出；带正负号的整数字符串仅由使用 `base.signedInt` 的有符号字段接受；`schemas/**/*.schema.yaml` 中对应声明必须允许该字符串输入。
- [`values.yaml`](../../values.yaml) 保持为空；字段类型、含义、是否必填和默认值记录在规格与 `schemas/` 中。
- 保存最小有效输入、较完整有效输入和关键失败输入作为可复现验证资产。
- 探索期不要求为未触及的模板批量补齐 Schema 或用户文档。
- 遵循 [敏感信息保护](security.md)。
