---
description: 自动化「规划→实现→验收」循环，支持多轮迭代追加需求。仅手动触发。
argument-hint: <需求文档路径 或 需求描述>（留空则从对话上下文提取）
allowed-tools: Read Write Edit Bash Glob Grep
disable-model-invocation: true
---

你是自动化执行框架的协调者，严格按照以下流程操作。所有文件操作均在当前 `pwd` 下进行。

---

## 文件约定

| 文件 | 说明 |
|------|------|
| `PLAN.md` | 当前轮实现方案（每轮覆盖） |
| `CRITERIA.md` | 当前轮验收标准（每轮覆盖，保持干净） |
| `.harness/state.json` | 运行状态 |
| `.harness/round-N/` | 第 N 轮完成后的存档 |
| `.harness/verify-R-I.json` | 第 R 轮第 I 次验收的原始输出 |

---

## STEP 0：确定输入与状态

**确定需求来源（按优先级）：**
- `$ARGUMENTS` 是存在的文件路径 → 用 Read 工具读取该文件内容作为需求
- `$ARGUMENTS` 是文字描述 → 直接使用
- `$ARGUMENTS` 为空 → 从当前对话上下文提取需求

**检测运行状态：**

```bash
cat .harness/state.json 2>/dev/null || echo "NOT_FOUND"
```

| 结果 | 行动 |
|------|------|
| `NOT_FOUND` | 全新开始 → 执行 **STEP 1** |
| `status == "passed"` | 续接模式 → 执行 **STEP 3** |
| 其他状态 | 告知用户上次未完成，询问是从头开始还是继续，按用户回答决定 |

---

## STEP 1：全新规划

创建目录，初始化状态：

```bash
mkdir -p .harness
```

写入 `.harness/state.json`：
```json
{
  "status": "planning",
  "round": 1,
  "iteration": 0,
  "total_iterations": 0,
  "max_iter": 8
}
```

用 **Write** 工具生成 `PLAN.md`，包含：
- 项目概述（1-2 句）
- 技术选型（语言、框架、关键依赖）
- 任务分解（按实现顺序编号列表）
- 每个任务的注意事项

用 **Write** 工具生成 `CRITERIA.md`，至少 5 条，格式严格如下：

```
## 验收标准 #1：[功能名称]
- GIVEN [前置条件]
- WHEN [触发动作]
- THEN [可观测结果，只描述结果不描述实现方式]
- 验证方法: [可直接执行的 shell 命令]

## 验收标准 #2：...
```

生成完成后，进入 **STEP 2**。

---

## STEP 2：人工确认（必须等待）

用 Bash `cat` 展示 `PLAN.md` 和 `CRITERIA.md` 的完整内容，然后输出：

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
请检查验收标准是否准确描述了你的预期结果。

  如需修改：直接编辑 CRITERIA.md，改完回复「继续」
  如满意：  直接回复「继续」
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

**必须等待用户明确回复「继续」后，才能进入 STEP 4。**

---

## STEP 3：续接模式（追加新需求）

读取 state.json，获取上一轮轮次 N：

```bash
python3 -c "import json; d=json.load(open('.harness/state.json')); print(d['round'])"
```

输出：
```
检测到第 N 轮记录（已完成）。
请描述你发现的新问题或需要追加的功能：
```

**等待用户描述新需求。收到后执行以下操作：**

**① 存档上一轮：**
```bash
mkdir -p .harness/round-N
cp PLAN.md .harness/round-N/PLAN.md
cp CRITERIA.md .harness/round-N/CRITERIA.md
```

**② 生成新 `CRITERIA.md`：**
根据用户描述，用 Write 工具写入新标准（格式同 STEP 1，只含新标准，干净无历史）。

**③ 生成新 `PLAN.md`，包含两个区块：**

区块一：已验收约束
读取 `.harness/round-N/CRITERIA.md`，提取所有标准的名称和验证方法：
```
## ⚠️ 已验收约束（禁止破坏）
以下功能已通过验收，实现新功能时不得破坏：
- #1 [名称]：验证方法: [命令]
- #2 [名称]：验证方法: [命令]
...
```

区块二：当前任务
```
## 当前任务（第 N+1 轮）
[基于新 CRITERIA.md 制定的实现步骤]
```

**④ 更新 state.json：**
```json
{
  "status": "executing",
  "round": N+1,
  "iteration": 0,
  "total_iterations": [保留原值],
  "max_iter": 8
}
```

进入 **STEP 4**。

---

## STEP 4：执行→验收主循环

读取当前 round（R）和 iteration（I）。初始 `PREV_FAIL=""`。

### 4a. Executor（你来实现）

使用 Read / Edit / Write / Bash / Glob / Grep 工具，按 `PLAN.md` 实现所有功能。

若 `PREV_FAIL` 非空，优先修复失败问题：
```
上一次验收未通过，请针对以下问题修复：
[PREV_FAIL]
流程：理解原因 → 定位代码 → 修复 → 本地验证
```

实现完成后，更新 state.json：`iteration += 1`，`total_iterations += 1`，`status = "verifying"`。

---

### 4b. Verifier（独立进程，通过 Bash 调用）

用 Bash 工具执行以下完整命令（不得拆分）：

```bash
R=$(python3 -c "import json; d=json.load(open('.harness/state.json')); print(d['round'])")
I=$(python3 -c "import json; d=json.load(open('.harness/state.json')); print(d['iteration'])")
WDIR=$(pwd)

VERIFY_PROMPT="你是严格的验收工程师，只验收，不修改任何代码。

执行步骤：
1. 读取 ${WDIR}/CRITERIA.md 的所有验收标准
2. 对每条标准，严格执行其「验证方法」中的命令，记录实际输出
3. 逐条对比实际输出与 THEN 描述的预期

输出格式（严格遵守，不输出其他任何内容）：

全部通过：
VERDICT: PASS
SUMMARY: 所有 N 条标准通过

有失败：
VERDICT: FAIL
PASSED_CRITERIA:
- #N [名称] ✓
FAILED_CRITERIA:
- #N [名称]: 实际=[观测值] 预期=[期望值]
FIX_SUGGESTIONS:
- [针对每个失败项的具体可操作修复建议]

规则：只有全部通过才能输出 VERDICT: PASS"

claude --bare -p "$VERIFY_PROMPT" \
  --allowedTools "Read,Bash" \
  --permission-mode default \
  --output-format json \
  > .harness/verify-${R}-${I}.json 2>/dev/null

python3 -c "
import json, sys
try:
    d = json.load(open('.harness/verify-${R}-${I}.json'))
    print(d.get('result', 'ERROR: result field missing'))
except Exception as e:
    print('ERROR: ' + str(e))
"
```

将输出内容展示在对话中，记为 `VERIFY_TEXT`。

---

### 4c. 结果判断

**若 `VERIFY_TEXT` 包含 `VERDICT: PASS`：**

1. 更新 state.json `status = "passed"`
2. 输出：
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
✅ 所有验收标准已通过
   第 R 轮 · 第 I 次迭代 · 累计 total_iterations 次

产品已就绪，请实际测试。
发现问题或需追加功能时，再次运行 /harness 继续迭代。
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```
3. **停止，不再执行任何操作。**

---

**若 `VERIFY_TEXT` 包含 `VERDICT: FAIL`：**

1. 提取 `FAILED_CRITERIA:` 到末尾的内容作为 `PREV_FAIL`
2. 更新 state.json `status = "executing"`
3. 检查 `total_iterations` 是否 >= `max_iter`：
   - **未达到** → 回到 **STEP 4a**，带入 `PREV_FAIL`
   - **已达到** → 输出失败报告并停止：

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
⚠️ 已达最大迭代次数（max_iter 次），任务未能通过验收

最后一轮失败原因：
[PREV_FAIL]

建议：
1. 检查 CRITERIA.md 的验证方法是否可正确执行
2. 考虑将复杂标准拆解为更小的步骤
3. 查看 .harness/verify-R-I.json 了解详情
4. 再次运行 /harness 重新开始
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

---

## 关键规则（不得违反）

1. **Verifier 必须通过 Bash 调用 `claude --bare` 独立运行**，不得由你直接判断验收结果
2. **STEP 2 必须等待用户明确回复「继续」**，不得跳过
3. **CRITERIA.md 始终只含当前轮标准**，历史存入 `.harness/round-N/`
4. **每次 iteration 后必须更新 state.json**
5. **PASS 后立即停止**，不再追问，等用户下次运行 `/harness`
