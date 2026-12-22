# RV32I 裸机固件

项目默认位流 [basys3_top.bit](../basys3_top.bit) 和 [Vivado 工程](../riscv-cpu.xpr) 使用同一份 [firmware_c.mem](firmware_c.mem)。串口参数、命令和自检示例见[项目首页](../README.md)。复位后收到 `READY`，命令以 CR、LF 或 CRLF 结束，单独输入 `?` 可直接收到 `PONG`。

## 源码分工

| 文件 | 职责 |
| --- | --- |
| [main.c](main.c) | 启动提示、逐字节收取命令、处理行结束和退格 |
| [commands.c](commands.c) | 解析命令与整数、检查参数、调度算法和外设 |
| [uart.c](uart.c) | 串口轮询收发、十进制与十六进制格式化 |
| [led.c](led.c) | 按位更新 LED，保留其余 15 位状态 |
| [sevenseg.c](sevenseg.c) | 数码管十进制编码、使能与关闭 |
| [algorithms.c](algorithms.c) | 斐波那契数、累加和、有符号冒泡排序 |
| [performance.c](performance.c) | 读取统计寄存器、生成 STATS 报表及 CPI 和 IPC |
| [selftest.c](selftest.c) · [selftest.S](selftest.S) | 自检判定和报告、五个固定指令序列 |
| [mmio.h](mmio.h) | 外设与硬件计数器的寄存器地址 |
| [start.S](start.S) · [linker.ld](linker.ld) | 栈、BSS、初始化数据和存储器布局 |

## 构建固件

在仓库根目录执行。Windows 使用默认的 WSL 发行版。

```powershell
./sw_c/build.ps1
```

在 Linux 或 WSL 终端可直接执行 `make -C sw_c`。在 Ubuntu 22.04 上验证过 GNU Make、GNU coreutils、awk、`gcc-riscv64-unknown-elf` 和 `binutils-riscv64-unknown-elf`。GCC 需要 RV32I/ILP32 的 libgcc。其他工具链可指定前缀，例如 `make -B -C sw_c CROSS_COMPILE=riscv-none-elf-`。本地私有工具链目录 `.tools/` 和构建目录 `build/` 均不纳入版本管理。

[Makefile](Makefile) 调用 GCC 和 GNU 汇编器，以 `-march=rv32i -mabi=ilp32 -Os -ffreestanding` 编译。链接时使用 `-nostdlib -lgcc`，没有操作系统或标准 I/O 库。更换工具链后用 `make -B -C sw_c` 强制重编。输出的 MEM 共 4096 行，每行是一个 32 位指令字，末尾补零。ELF、反汇编、链接映射和二进制镜像均在 `build/` 下。

### ROM 和 RAM 初始化

指令 ROM 从 `0x00000000` 开始，只能取指。C 字符串、查找表和初值需要放在普通加载指令可访问的 RAM 中。第一次链接确定数据布局，[init.awk](init.awk) 根据数据字生成装载立即数和写 RAM 的汇编，再由 GNU 汇编器编码。第二次链接将初始化代码放到指令末尾，并对比两次链接的数据内容。新增字符串时也要留意 16 KiB 的 ROM 容量。

复位后从 `_start` 开始，设置栈顶 `0x00014000`，清零 BSS，写入初始数据，再进入 `main()`。数据从 `0x00010300` 开始，保留 `0x00010280`～`0x0001028B` 给访存和冒险测试。链接脚本为栈预留至少 2 KiB。

## 自检与性能计数

[listing.awk](listing.awk) 从五段实测汇编提取串口显示的指令文本。自检中有 57 条静态指令，其中 52 条在本次执行中完成，其余指令因分支或跳转被跳过。每次完整自检共 30 项检查。预期值和实测值为十六进制，统计使用十进制。JAL 返回地址随链接布局改变，期望值从符号地址计算。

| 地址 | 用途 |
| --- | --- |
| `0x40000020` | 写入非零标签开始新测量，写 0 暂停，写 0xFFFFFFFF 继续。读取时返回最近标签 |
| `0x40000024` | 周期数，包括停顿和冲刷气泡 |
| `0x40000028` | 写回级确认完成的指令数 |
| `0x4000002C` | 加载依赖造成的停顿拍数 |
| `0x40000030` | 使用前递的指令数，同一条指令只计一次 |
| `0x40000034` | 采用的条件分支及 JAL、JALR 的重定向次数 |

`SELFTEST` 只统计五个汇编片段。算法统计包含 C 计算函数调用和返回，排除串口读写及输入解析。不同的编译器或优化选项会影响算法的统计结果。

## 仿真与上板

先编译固件，再从已加载 Vivado 2019.1 环境的 PowerShell 中选择需要的操作。

```powershell
./sw_c/test.ps1
./sw_c/test.ps1 -Div 434
vivado -mode batch -nojournal -source sw_c/bitstream.tcl
```

SoC 时钟为 50 MHz（20 ns），板级 UART 波特率约为 115207 bit/s，终端设为 115200。前两条分别使用加速分频 12 和板级分频 434。[测试平台](tb_c.v) 通过串口引脚收发数据，通过独立的流水线监视器核对硬件计数。[check.py](check.py) 只负责测试结果校验，编译固件无需 Python。串口记录位于 `build/uart_12/transcript.txt` 或 `build/uart_434/transcript.txt`。行首的 `>` 是测试平台标记的输入。

最后一条命令使用 [bitstream.tcl](bitstream.tcl) 打开原工程，重新综合与实现，检查时序，并将生成的位流同步至仓库根目录。修改 MEM 后需要重新生成位流并下载到板上才能生效。
