# 设计规则

## 设计权威

- `design.md` 是当前 change 的技术目标、实现决策、依赖契约、代码边界和验证设计的唯一来源；它不得创建或改变用户可见行为。
- 每项设计必须映射到当前 `spec.md` 的 Requirement、Scenario、失败边界，或映射到适用工程规则；正式代码只能确认当前事实，不能反向生成行为需求。
- design 与 spec 冲突时停止；不得用实现便利覆盖行为契约。
- 写入权限由 `/opsx:code` 的门禁判定。

## design.md 结构

```markdown
# <变更名称>设计

## 技术目标

- capability：`<能力>`
- artifact-type：`<产物类型>`
- target：`<唯一目标路径或标识符>`

## 设计决策

### Decision: <名称>

- requirements：`<Requirement 名称>`
- choice：<唯一实现选择>
- rationale：<选择依据；只引用当前规格、工程规则或当前事实>

## 依赖契约

### Dependency: `<命名模板或能力>`

- availability：`existing | unavailable`
- source：`<工作区相对精确路径；unavailable 时写“无”>`
- operation：`consume | add | update | remove | rename`
- input：<精确入参边界>
- output：<最小返回类型、空值和错误边界>
- ownership：<本层与依赖层各自负责的行为>

## 代码边界

### `<工作区相对精确文件路径>`

- access：`read | write`
- operations：`<作用于精确符号、字段或文档区段的 operation>`
- writable-scopes：`<仅 access: write；精确符号或区段>`

## 验证设计

- <最小有效、较完整有效和关键失败场景及真实依赖或 fixture 边界>
```

## 设计闭包

- 技术目标必须唯一确定 capability、产物类型和 target；存在会改变行为或文件边界的未决项时不得创建设计。
- availability 表示本 change 实施该操作前的存在性，operation 表示相对该基线的动作。复核时对照当前实现和版本控制事实。已完成的新增仍为 `add`，移除或改名保留原 source，不把操作结果重新分类为初始状态。
- 已有依赖先按 [核心契约](../references/core-capabilities.md) 或模板契约注释核实存在性、调用边界与能力限制；同一动作内复用未变化的核实结果。契约不足、歧义或变更依赖时，只读取 design 依赖契约声明的 `source` 精确片段或 `define` 名称清单复核，不得读取其他模板作为范例。缺失须查证，不能按名称猜测。
- 依赖契约必须记录会影响实现的能力限制与适配边界，例如空值处理、整数/字符串输入边界、可用序列化函数与范围校验；字段顺序遵循 [模板规则](helm-templates.md#取值与渲染)。规格要求与现有能力不一致时，必须在 design 明确适配方式或报告冲突，不得直接假设现有能力覆盖。
- 同文件合并权限。只有消费时列为 read，有写操作时只列为 write，限定精确 writable scope。新建文件可用「整文件（新建）」。只有本次新增的缺失依赖才把目标路径列入代码边界。
- design 只记录实现决策和边界，不复制 Requirement 或 Scenario 正文，不写任务进度或验证结论；验证设计必须区分真实依赖与 fixture，未实现依赖的 fixture 只证明调用方自身行为。
- Decision 只写类型、异常边界与关键取舍，不逐行描述模板调用序列或分支顺序；单条 Decision 的 `choice` 不超过 240 字符，`rationale` 不超过 120 字符。

## 依赖组合

已有契约可引用的 `existing + consume` 只写依赖名、契约引用及本次特定约束或差异。引用必须能解析到唯一 source、define 和调用契约。其余依赖完整填写六字段。

| availability | operation | 判据 |
|---|---|---|
| `existing` | `consume` | 真实 source 已提供全部所需能力，只读复用。 |
| `existing` | `update`、`remove`、`rename` | 已授权修改、移除或改名，记录原 source 和涉及的写入范围。 |
| `unavailable` | `add` | 已授权本 change 新增，source 为「无」，目标列入 write。 |
| `unavailable` | `consume` | spec 已锁定调用契约并明确本次不实现，source 为「无」，无依赖写入权限。 |

其他组合无效。已有能力不足且未授权修改、缺失且未满足上表条件时报告冲突。不得自行新增、改用新键或内联绕过。
