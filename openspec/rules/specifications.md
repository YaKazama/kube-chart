# 规格规则

## 规格权威

- `openspec/changes/<change-id>/spec.md` 是当前 change 可观察行为的唯一权威；design、tasks 和正式代码不得新增、弱化或改写其行为。
- `/opsx:spec` 只从当前 draft 的明确意图和适用工程规则生成或校对规格。`/opsx:sync` 遵循 [同步保护](change-documents.md#同步保护)。
- 发现代码偏离规格时报告受影响的行为，按 [共享门禁原则](../workflow.md#共享门禁原则) 区分实现偏差和用户确认的行为变化。
- `openspec/specs/` 中已有的稳定能力规格不参与活动 change 的制品判断或自动同步；只有当前动作明确涉及该能力时，才读取精确目标规格。

## 稳定能力规格 frontmatter

- `openspec/specs/<capability>/spec.md` frontmatter 统一使用 `version: "x.y.z"`，可选 `changeType: major|minor|patch`。
- `version` 必须能追溯到对应调整，`changeType` 必须与调整级别一致。
- OPSX 命令版本只在 `openspec/config.yaml` 的 `opsxVersion` 定义，不得写入任何 `spec.md`。

## spec.md 结构

```markdown
# <变更名称>规格

## Purpose

<仅为新增能力填写目的；修改已有能力时删除本节。>

## ADDED Requirements

### Requirement: <名称>

系统 MUST <可观察行为>。

#### Scenario: <场景名称>

- **WHEN** <条件或动作>
- **THEN** <可观察结果>

## 非目标

- <不属于本 change 的行为>
```

- 在上述正文前添加 [`change-documents.md`](change-documents.md) 唯一定义的 spec frontmatter。
- 按变更类型选择 `## ADDED Requirements`、`## MODIFIED Requirements`（完整的新 Requirement 和全部 Scenario）、`## REMOVED Requirements`（记录 `Reason` 和 `Migration`）、`## RENAMED Requirements`（以 `FROM:` 和 `TO:` 表达）；没有可观察行为变化时使用 `## NO SPEC DELTA`（说明受影响能力和理由），且不得与其他四类并存。
- 新能力包含 `## Purpose`；修改已有能力不重复 Purpose。
- Requirement 使用 MUST 或 SHALL，且至少包含一个 WHEN/THEN Scenario。
- 只描述输入、输出、默认值、类型、可观察行为、失败边界和非目标；用户意图明确要求委托既定能力时，可以记录该依赖边界及传入、返回的可观察契约，但不得写目标文件、基础函数选择、常量键、逐步实现、方案比较、任务或验证结论。
- 规则对既定需求形成的可观察行为或失败边界必须写入 Requirement；通用实现约束继续由工程规则约束 design 和代码。
