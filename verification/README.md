# 有限域契约验证

- 实现提交 `2ffef2386dce17a8afa00ab1a703a2ce1c6d3c5f`，工具 `k v0.8.5 (runtime 05df1a2ae2ee)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为RFC 9114 HTTP/3 请求流帧状态机：QUIC 变长整数解码、客户端双向流 ID (id%4==0)、HEADERS 先于 DATA 与禁用 H2 帧校验。
- [独立判据及枚举](model.k) 生成 40 个观察值，期望为真的有 2 个，为假的有 38 个。
- 输入边界为合法与非法流 ID、HEADERS/DATA/SETTINGS/禁用 H2 帧类型、截断载荷及 GOAWAY 截止边界。
- 契约文件 SHA-256 为 `6116a17e83d6b915f778742639dbb0a001ccfcc9b6f3d6e04c04d1a3bb01c730`。

## 结果

```text
states: 79 generated, 40 distinct, 0 left on queue, depth 2
actions (times enabled): Done=39 Evaluate=39
VERDICT: PASS
states: 81 generated, 41 distinct, 0 left on queue, depth 2
actions (times enabled): Done=40 Evaluate=40
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `stream_id < 0 || (stream_id % 4) != 0` 改为 `stream_id < 0 || (stream_id % 2) != 0` 后，第 8 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
