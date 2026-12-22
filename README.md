# RISC-V CPU + UART SoC

一个运行在 **Digilent Basys 3** 上的 32 位 RISC-V 五级流水线处理器，使用 Verilog 实现。CPU 从片上 ROM 读取由 RISC-V GCC 编译的裸机固件，通过 UART 接收命令、执行算法并返回结果。用一个串口终端就能观察数据前递、访存停顿和分支跳转对执行时间的影响。

[下载 Basys 3 位流](basys3_top.bit) · [Vivado 工程](riscv-cpu.xpr) · [CPU 源码](riscv-cpu.srcs/sources_1/new/cpu_top.v) · [串口命令](#串口命令) · [指令自检](#指令自检)

## 快速体验

1. 用 USB 数据线连接 Basys 3，在 Vivado **Hardware Manager** 中连接开发板，选择 **Program Device**，加载 [basys3_top.bit](basys3_top.bit)。位流已包含固件，可以直接运行。
2. 打开开发板对应的串口，设置为 **115200 波特、8 个数据位、无校验、1 个停止位、无流控**。
3. 按下并松开中央按钮 **BTNC**，收到 `READY` 后输入命令。每条命令以回车或换行结束，等输出完成后再发送下一条。

可以先输入 `?` 检查串口连通性，再试试排序和性能统计。以下是 XSim 串口仿真的实际输出片段。

```text
> ?
PONG
> SORT 5 2 9 1 3
RESULT = 1 2 3 5 9
> STATS
--- PIPELINE STATS / SORT ---
Cycles                  155
Instructions            111
Load-use stalls         10
Forwarded instructions  32
Redirects               17
CPI                     1.40
IPC                     0.72
```

这次冒泡排序完成了 111 条指令。10 次加载依赖各引起 1 拍停顿，17 次控制流重定向各损失 2 拍，合计 **111 + 10 + 17 × 2 = 155 个周期**。其中有 32 条指令使用了前递。

## 串口命令

| 命令示例 | 功能与返回值 |
| --- | --- |
| `HELP`、`?` | 查看帮助、检查串口连接 |
| `FIB 10` | 计算第 10 个斐波那契数，返回 `55`。参数范围为 0～47 |
| `SUM 100` | 计算 1 到 100 的累加和，返回 `5050`。参数范围为 0～65535 |
| `SORT 5 2 9 1 3` | 对 1～16 个有符号 32 位整数升序排序，示例返回 `1 2 3 5 9` |
| `@L00=1`、`@L00=0` | 点亮、熄灭 LD0。LED 编号用两位十进制数表示，范围为 `00`～`15` |
| `@D1234`、`@C` | 在四位数码管上显示 `1234`、关闭数码管显示 |
| `SELFTEST` | 依次执行五组自检，输出检查明细和汇总 |
| `TEST FORWARD` | 只运行指定的一组自检，可选组名见下表 |
| `STATS` | 读取最近一次算法或自检的性能统计，重复查询保留同一份结果 |

`FIB` 和 `SUM` 还会在数码管上显示结果的末四位。UART 接收 FIFO 可缓存 16 字节，请等长报告打印完成后再继续输入。示例中的 `>` 标记用户输入。

## 指令自检

`SELFTEST` 先列出每组要运行的汇编片段，再逐项对照预期值和实测值。汇编片段包含分支可能跳过的指令，实际完成的指令数以 `Inst` 为准。

| 单组命令 | 检查内容 | 观察重点 |
| --- | --- | --- |
| `TEST ALU` | 移位、有符号与无符号比较、逻辑运算 | 负数执行算术右移和逻辑右移时，高位填充不同 |
| `TEST MEM` | 字节、半字和字的读写 | 对同一字节执行 `LB` 和 `LBU`，检查符号扩展与零扩展 |
| `TEST BRANCH` | 条件分支、`AUIPC` 和 `JAL` | 错误路径的写入被冲刷，返回地址正确 |
| `TEST FORWARD` | 连续读写同一寄存器，两个源操作数同时前递 | 5 条指令中有 4 条使用前递，停顿为 0 |
| `TEST HAZARD` | `LW → ADD`、`LW → SW`、`LW → BNE` | 三种紧邻的加载依赖各停顿 1 拍 |

例如，`TEST FORWARD` 连续更新 x11，再使用它计算 x12 和 x13。下面这段输出可以直接对照寄存器的变化。检查值按十六进制显示，末行计数使用十进制。

```text
[FORWARD]
  ADDI x11,x0,1  |  ADDI x11,x11,4  |  ADDI x11,x11,7  |  ADD x12,x11,x11
  ADD x13,x12,x11
Check                Expected   Actual     Result
Latest x11           0000000C   0000000C   OK
Double x12 (24)      00000018   00000018   OK
Two sources x13 (36) 00000024   00000024   OK
Load-use stalls      00000000   00000000   OK
Forwarded instr.     00000004   00000004   OK
Cycles=5  Inst=5  Stalls=0  Fwd=4  Redirects=0
Status  PASS
```

当前固件在 XSim 中的完整自检结果为 **5/5 组通过**，共核对 30 项。自检覆盖选定的指令与流水线行为，完整的 ISA 合规性仍需专门的测试套件验证。

## 硬件架构

```mermaid
flowchart LR
    ROM["16 KiB 指令 ROM"] --> IF
    subgraph CPU["RV32I 五级流水线"]
        IF["IF 取指"] --> ID["ID 译码"] --> EX["EX 执行"] --> MEM["MEM 访存"] --> WB["WB 写回"]
        MEM -.->|前递| EX
        WB -.->|前递| EX
        EX -.->|分支或跳转| IF
    end
    MEM <--> RAM["16 KiB 数据 RAM"]
    MEM <--> MMIO["内存映射寄存器"]
    MMIO <--> UART["UART"] <--> PC["串口终端"]
    MMIO --> IO["16 个 LED / 四位数码管"]
    MMIO <--> PERF["性能计数器"]
```

- **数据前递** 让执行级直接使用 EX/MEM 或 MEM/WB 中已有的结果。当两级都能提供同一寄存器的值时，优先使用较新的结果。
- **加载依赖** 由译码级检测。如果下一条指令立即使用加载结果，处理器暂停取指和译码一拍，向执行级插入气泡。
- **控制流** 在执行级确定分支和跳转目标。发生重定向时，处理器清除取指、译码两级中错误路径上的指令。
- **异常处理** 采用停机机制。`ECALL`、`EBREAK`、非法指令及地址访问异常等会触发停机，CPU 保留原因和对应 PC，按 **BTNC** 可复位重启。

### 性能统计

[硬件计数器](riscv-cpu.srcs/sources_1/new/perf/perf_counters.v)在算法或测试片段内采样，排除串口收发、命令解析和报告打印。固件根据周期数与完成指令数计算 CPI（平均每条指令的周期数）和 IPC（平均每周期完成的指令数）。

| XSim 测试用例 | 周期 | 完成指令 | 加载停顿 | 使用前递的指令 | 重定向 | CPI | IPC |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `FIB 10` | 93 | 67 | 0 | 22 | 13 | 1.39 | 0.72 |
| `SUM 100` | 526 | 318 | 0 | 102 | 104 | 1.65 | 0.60 |
| `SORT 5 2 9 1 3` | 155 | 111 | 10 | 32 | 17 | 1.40 | 0.72 |
| `SELFTEST` | 63 | 52 | 3 | 15 | 4 | 1.21 | 0.83 |

每条指令即使同时从两条路径取得操作数，也只计一次前递。`SELFTEST` 的统计为五个测试片段的合计。更多寄存器定义和计数细节见[自检与性能统计说明](sw_c/README.md)。

### 地址映射

| 地址 | 用途 |
| --- | --- |
| `0x00000000 – 0x00003FFF` | 指令 ROM，由 [firmware_c.mem](sw_c/firmware_c.mem) 初始化 |
| `0x00010000 – 0x00013FFF` | 小端数据 RAM |
| `0x40000000`、`0x40000004` | UART 数据、收发状态 |
| `0x40000008`、`0x4000000C` | LD0 单独访问、16 位 LED 访问 |
| `0x40000010` | 数码管显示内容及使能 |
| `0x40000020 – 0x40000034` | 测量控制、任务标签及五个 32 位性能计数器 |

### FPGA 实现结果

目标器件为 Basys 3 上的 **Artix-7 XC7A35T-1CPG236C**。板载 100 MHz 时钟经 PLL 生成 **50 MHz** 系统时钟（周期 20 ns）。UART 分频为 434，终端波特率为 115200。数码管每位扫描 50,000 拍（1 ms）。以下数据来自 Vivado 2019.1 的布局后资源报告与布线后时序报告。

| 资源 | 已使用 / 可用 | 占用率 |
| --- | ---: | ---: |
| Slice LUTs | 6,016 / 20,800 | 28.92% |
| Slice Registers | 2,031 / 41,600 | 4.88% |
| Block RAM Tile | 0 / 50 | 0% |
| DSP | 0 / 90 | 0% |

当前时钟约束下，最差建立时间裕量（WNS）为 **+1.373 ns**，最差保持时间裕量（WHS）为 **+0.048 ns**。五数混排耗时 155 拍（3.10 μs），更多测试数据见[性能报告](PERFORMANCE.md)。

## 源码导航

查看工程时请下载完整仓库并打开 [riscv-cpu.xpr](riscv-cpu.xpr)，保留工程文件与源码之间的相对路径。

| 入口 | 内容 |
| --- | --- |
| [sw_c/](sw_c/README.md) · [main.c](sw_c/main.c) | 裸机 C 固件、UART 和显示驱动、算法、自检、串口回归测试 |
| [basys3_top.v](riscv-cpu.srcs/sources_1/new/soc/basys3_top.v) · [cpu.xdc](riscv-cpu.srcs/constrs_1/new/cpu.xdc) | 板级顶层、时钟、复位和引脚约束 |
| [soc/](riscv-cpu.srcs/sources_1/new/soc/) | SoC 顶层、UART 和数码管扫描逻辑 |
| [cpu_top.v](riscv-cpu.srcs/sources_1/new/cpu_top.v) · [RTL 目录](riscv-cpu.srcs/sources_1/new/) | 流水线连接、各级模块、公共定义和性能计数器 |

## 许可证

本项目采用 [MIT 许可证](LICENSE)。
