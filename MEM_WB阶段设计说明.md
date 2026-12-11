# MEM 与 WB 阶段设计说明

本文依据项目中的 README(1).pdf 编写，说明五级流水线中 MEM（访存）和 WB（写回）两个阶段的职责、模块划分、接口、时序、控制编码、异常处理，以及当前采用的“无预测、无旁路、遇到数据冒险统一暂停”策略。

当前工程的相关文件：

- riscv-cpu.srcs/sources_1/new/ex_mem.v
- riscv-cpu.srcs/sources_1/new/dmem.v
- riscv-cpu.srcs/sources_1/new/mem_access_check.v
- riscv-cpu.srcs/sources_1/new/mem_wb.v
- riscv-cpu.srcs/sources_1/new/wb_mux.v
- riscv-cpu.srcs/sources_1/new/wb.v
- riscv-cpu.srcs/sources_1/new/hazard_detect.v
- riscv-cpu.srcs/sources_1/new/pipeline_stall_ctrl.v

本文档只记录本地工程设计，不涉及远程提交或 push。

## 1. MEM/WB 在五级流水线中的位置

README 规定普通指令依次经过：

~~~text
IF -> ID -> EX -> MEM -> WB
~~~

级间寄存器为：

~~~text
IF/ID -> ID/EX -> EX/MEM -> MEM/WB
~~~

MEM/WB 后端的主数据流：

~~~text
EX/MEM.result_q
        |
        | load/store 有效地址
        v
     data_mem
        |
        | load_data
        v
MEM/WB.load_data_q

MEM/WB.result_q  ----\
MEM/WB.load_data_q ---+--> wb_mux --> wb_data --> 寄存器堆
MEM/WB.pc4_q      ----/
~~~

不同指令在两个阶段的行为如下：

| 指令类型 | EX/MEM.result_q | MEM 阶段 | WB 阶段 |
|---|---|---|---|
| ALU | ALU 运算结果 | 不访问 RAM | 写回 result_q |
| Load | 有效地址 | 读取 RAM 并扩展 | 写回 load_data_q |
| Store | 有效地址 | 写入 RAM | 不写寄存器，可退休 |
| JAL/JALR | 辅助计算结果 | 不访问 RAM | 写回 pc4_q |
| 条件分支 | 分支计算结果 | 不访问 RAM | 不写寄存器，可退休 |
| FENCE | 无数据副作用 | 顺序通过 | 可退休 |
| 故障事件 | 故障 PC 和 cause | 禁止副作用 | 报告停机 |

## 2. 主要控制编码

编码定义在 rv32i_defs.vh。

### 2.1 写回选择 wb_sel

| 编码 | 宏 | 写回值 |
|---:|---|---|
| 0 | WB_ALU | result，ALU 结果 |
| 1 | WB_LOAD | load_data，RAM 读出值 |
| 2 | WB_LINK | pc4，PC+4 |

典型控制：

| 指令 | reg_write | wb_sel |
|---|---:|---:|
| ADD、SUB、ADDI 等 ALU 指令 | 1 | WB_ALU |
| LB、LH、LW、LBU、LHU | 1 | WB_LOAD |
| JAL、JALR | 1 | WB_LINK |
| SB、SH、SW | 0 | 任意 |
| BEQ、BNE 等分支 | 0 | 任意 |

wb_sel 只有在 reg_write=1 时才影响寄存器写回。

### 2.2 访存控制

| 信号 | 含义 |
|---|---|
| mem_read | 需要读取数据 RAM |
| mem_write | 需要写入数据 RAM |
| funct3 | 宽度、load 符号扩展和 store 类型 |
| result | EX 计算出的有效地址 |
| store_data | store 要写入 RAM 的数据 |

| funct3 | Load | Store | 宽度 |
|---|---|---|---:|
| 3'b000 | LB | SB | 1 字节 |
| 3'b001 | LH | SH | 2 字节 |
| 3'b010 | LW | SW | 4 字节 |
| 3'b100 | LBU | — | 1 字节，零扩展 |
| 3'b101 | LHU | — | 2 字节，零扩展 |

## 3. ex_mem：EX/MEM 流水寄存器

文件：ex_mem.v。

该模块把 EX 阶段的结果和控制信号锁存到 MEM 阶段。数据字段和控制字段必须在同一个上升沿推进，始终属于同一条指令。

### 3.1 接口

~~~verilog
module ex_mem(
    input wire clk, input wire rst,
    input wire valid_d,
    input wire [31:0] pc_d, pc4_d, result_d, store_data_d,
    input wire [4:0] rd_d,
    input wire [2:0] funct3_d,
    input wire mem_read_d, mem_write_d, reg_write_d,
    input wire [1:0] wb_sel_d,
    input wire [3:0] cause_d,
    output reg valid_q,
    output reg [31:0] pc_q, pc4_q, result_q, store_data_q,
    output reg [4:0] rd_q,
    output reg [2:0] funct3_q,
    output reg mem_read_q, mem_write_q, reg_write_q,
    output reg [1:0] wb_sel_q,
    output reg [3:0] cause_q
);
~~~

### 3.2 字段职责

| 字段 | 作用 |
|---|---|
| valid_q | 指令是否有效，控制后续副作用 |
| pc_q | 指令 PC，用于故障定位和退休记录 |
| pc4_q | PC+4，用于 JAL/JALR 链接值 |
| result_q | 普通指令的 ALU 结果，访存指令的有效地址 |
| store_data_q | store 的实际写数据 |
| rd_q | 目的寄存器编号 |
| funct3_q | 访问宽度和 load 扩展类型 |
| mem_read_q | load 读 RAM 控制 |
| mem_write_q | store 写 RAM 控制 |
| reg_write_q | 是否产生寄存器写回意图 |
| wb_sel_q | WB 选择哪个候选值 |
| cause_q | 当前指令的故障原因 |

### 3.3 result_q 的含义

对 lw x5,4(x1)：

~~~text
EX:
    result_d = x1 + 4 = 0x00010004

EX/MEM:
    result_q = 0x00010004
    mem_read_q = 1

MEM:
    data_mem.addr = result_q
~~~

此时 result_q 是地址，不是 load 返回的数据。真实数据由 data_mem.load_data 产生，再送入 mem_wb.load_data_d。

对 sw x2,0(x1)：

~~~text
result_q     = x1 + 0
store_data_q = x2 的值
~~~

MEM 阶段使用这两个字段完成 RAM 写入。

## 4. MEM 阶段地址检查

文件：mem_access_check.v。

README 要求在 RAM 访问前检查有效位、对齐、完整访问范围和已有故障。

### 4.1 DMEM 地址范围

~~~text
0x00010000 ~ 0x00013FFF
~~~

容量为 16 KiB。内部字节索引：

~~~text
offset = addr - 0x00010000
~~~

例如：

~~~text
0x00010000 -> mem[0]
0x00010001 -> mem[1]
0x00013FFF -> mem[16383]
~~~

### 4.2 对齐规则

| 宽度 | 条件 |
|---:|---|
| 1 字节 | 任意地址 |
| 2 字节 | addr[0] == 0 |
| 4 字节 | addr[1:0] == 2'b00 |

最后一个字节必须使用扩展地址计算：

~~~text
last_addr = {1'b0, addr} + width_bytes - 1
~~~

这样可以避免地址加法回绕导致越界检查错误。

### 4.3 故障优先级

若 cause_in 已经非零，应保留它。只有原 cause 为零且当前是访存指令时才检查：

- 未对齐：CAUSE_ALIGN = 6
- 越界或非法访存类型：CAUSE_ACCESS = 7

故障时必须生成：

~~~verilog
read_en  = 1'b0;
write_en = 1'b0;
~~~

这样错误路径上的 store 不会修改 RAM。

## 5. data_mem：数据存储器

文件：dmem.v。

README 规定的计划模块名是 data_mem。当前文件保留 dmem 兼容壳，旧脚本实例化 dmem 时可以映射到同一套接口。

### 5.1 接口

~~~verilog
module data_mem #(
    parameter integer DEPTH_BYTES = 16384
)(
    input wire clk,
    input wire read_en,
    input wire write_en,
    input wire [31:0] addr,
    input wire [2:0] funct3,
    input wire [31:0] store_data,
    output reg [31:0] load_data
);
~~~

### 5.2 读写时序

RAM 是：

- 组合读；
- 上升沿写；
- 小端字节组织；
- 无 ready/valid 等待协议。

Store：

~~~text
EX:
    result = base + offset
    store_data = rs2

EX/MEM:
    result_q = 地址
    store_data_q = 数据
    mem_write_q = 1

MEM:
    data_mem.write_en = 1

时钟上升沿:
    RAM 写入
~~~

Load：

~~~text
EX:
    result = base + offset

EX/MEM:
    result_q = 地址
    mem_read_q = 1
    funct3_q = 访问类型

MEM:
    data_mem.load_data = 组合读出的扩展值

MEM/WB:
    load_data_q = load_data
~~~

### 5.3 小端 store

若 store_data = 0x80FF017F，从低地址到高地址写入：

| 地址偏移 | 字节 |
|---:|---:|
| +0 | 7F |
| +1 | 01 |
| +2 | FF |
| +3 | 80 |

SB 只写一个字节，SH 写两个连续字节，SW 写四个连续字节。未命中的字节必须保持原值。

### 5.4 load 扩展

- LB：取一个字节并符号扩展；
- LBU：取一个字节并零扩展；
- LH：取两个字节并符号扩展；
- LHU：取两个字节并零扩展；
- LW：按小端拼接四个字节。

例如内存字节为 7F 01 FF 80，从地址 +2 执行：

~~~text
LH  -> 0xFFFF80FF
LHU -> 0x000080FF
~~~

## 6. mem_wb：MEM/WB 流水寄存器

文件：mem_wb.v。

README 要求 MEM/WB 保存：

- valid；
- PC；
- PC+4；
- ALU 结果；
- load 值；
- rd；
- reg_write；
- wb_sel；
- cause。

### 6.1 接口

~~~verilog
module mem_wb(
    input wire clk, input wire rst,
    input wire valid_d,
    input wire [31:0] pc_d, pc4_d, result_d, load_data_d,
    input wire [4:0] rd_d,
    input wire reg_write_d,
    input wire [1:0] wb_sel_d,
    input wire [3:0] cause_d,
    output reg valid_q,
    output reg [31:0] pc_q, pc4_q, result_q, load_data_q,
    output reg [4:0] rd_q,
    output reg reg_write_q,
    output reg [1:0] wb_sel_q,
    output reg [3:0] cause_q
);
~~~

### 6.2 为什么同时保存 result 和 load_data

一条 load 指令有两个不同的值：

~~~text
result_q    = RAM 地址
load_data_q = RAM 返回的数据
~~~

WB 通过 wb_sel_q 选择正确的一个：

~~~text
WB_ALU  -> result_q
WB_LOAD -> load_data_q
WB_LINK -> pc4_q
~~~

WB 不应把 load 的地址写入目的寄存器。

## 7. wb_mux：写回选择器

文件：wb_mux.v。

~~~verilog
module wb_mux(
    input wire [31:0] result, load_data, pc4,
    input wire [1:0] wb_sel,
    output reg [31:0] wb_data
);
~~~

选择关系：

~~~verilog
case (wb_sel)
    WB_LOAD: wb_data = load_data;
    WB_LINK: wb_data = pc4;
    default: wb_data = result;
endcase
~~~

统一的 wb_data 接到寄存器堆写数据，并作为退休记录中的写回值。

## 8. wb_commit：WB 提交逻辑

文件：wb.v。当前模块名为 wb_commit。

实际寄存器写入必须同时满足：

~~~text
valid_q == 1
cause_q == CAUSE_OK
reg_write_q == 1
rd_q != x0
~~~

因此：

- 无效气泡不写寄存器；
- 故障指令不写寄存器；
- rd=x0 时丢弃写入；
- store 和分支没有寄存器写回。

retire_valid 表示正常指令在 WB 阶段完成。Store 和分支虽然 retire_we=0，仍然可以退休。故障事件不算正常退休，而是报告 halt_pc 和 halt_cause。

## 9. 无预测、无旁路的竞争冒险处理

当前采用统一暂停方式：

- 不做分支预测；
- 不做 EX/MEM 到 EX 的数据旁路；
- 不做 MEM/WB 到 EX 的数据旁路；
- ID 指令的源寄存器与 EX、MEM、WB 中所有尚未提交的目的寄存器比较；
- 命中依赖就暂停，直到值已经写回寄存器堆。

### 9.1 hazard_detect

文件：hazard_detect.v。

检查级：

| 级 | 含义 |
|---|---|
| EX | ID/EX 指令正在执行，结果尚未写回 |
| MEM | EX/MEM 指令正在访存，结果尚未写回 |
| WB | MEM/WB 指令正在写回或即将完成写回 |

老指令还必须满足 valid=1、reg_write=1、rd!=0。必须检查：

- ALU 指令的 rs1、rs2；
- Load 的 rs1；
- Store 的地址基址 rs1 和写数据 rs2；
- Branch 的两个比较源；
- JALR 的基址；
- 立即数指令实际使用的 rs1。

### 9.2 停顿动作

文件：pipeline_stall_ctrl.v。

stall=1 时：

~~~text
PC      保持
IF/ID   保持
ID/EX   写入无效气泡
EX/MEM  正常推进
MEM/WB  正常推进
~~~

对应：

~~~verilog
pc_en       = !stall;
if_id_en    = !stall;
id_ex_flush = stall;
~~~

不能把整个流水线都冻结，否则老指令无法到达 WB，会形成死锁。

### 9.3 示例

~~~assembly
add x5, x1, x2
sub x6, x5, x3
~~~

sub 必须等待 add 完成 WB 后再进入 EX。对于：

~~~assembly
lw  x5, 0(x1)
add x6, x5, x2
~~~

也必须等待 load 的数据完成 WB。Store 的 rs2 同样要检查：

~~~assembly
add x5, x1, x2
sw  x5, 0(x3)
~~~

## 10. 顶层连接要求

文件：cpu_top.v。

MEM 路径：

~~~text
EX/MEM.result_q      -> mem_access_check.addr
EX/MEM.funct3_q      -> mem_access_check.funct3
EX/MEM.mem_read_q    -> mem_access_check.mem_read
EX/MEM.mem_write_q   -> mem_access_check.mem_write
EX/MEM.store_data_q  -> data_mem.store_data
~~~

访问使能：

~~~text
mem_access_check.read_en  -> data_mem.read_en
mem_access_check.write_en -> data_mem.write_en
~~~

MEM/WB：

~~~text
EX/MEM.pc_q        -> mem_wb.pc_d
EX/MEM.pc4_q       -> mem_wb.pc4_d
EX/MEM.result_q    -> mem_wb.result_d
data_mem.load_data -> mem_wb.load_data_d
EX/MEM.rd_q        -> mem_wb.rd_d
EX/MEM.reg_write_q -> mem_wb.reg_write_d
EX/MEM.wb_sel_q    -> mem_wb.wb_sel_d
cause_out          -> mem_wb.cause_d
~~~

WB：

~~~text
MEM/WB.result_q
MEM/WB.load_data_q
MEM/WB.pc4_q
        -> wb_mux
        -> wb_data
        -> wb_commit
        -> 寄存器堆写口
~~~

任何 cause != CAUSE_OK 的指令都必须被禁止 RAM 写和寄存器写。

## 11. 复位要求

复位时应清除：

~~~text
EX/MEM.valid_q
MEM/WB.valid_q
mem_read_q
mem_write_q
reg_write_q
~~~

并将 cause_q 恢复为 CAUSE_OK。复位期间：

- RAM 写关闭；
- 寄存器写关闭；
- 不产生退休事件；
- 流水线有效位清零；
- 程序镜像可以保留。

valid 是所有副作用的基础条件。即使数据字段保留旧值，只要 valid=0 就不能访问 RAM、写寄存器或退休。

## 12. 验证重点

### data_mem

应测试：

- SB 的四个字节位置；
- SH 的低半字和高半字；
- SW 的完整小端写入；
- 未命中字节保持不变；
- LB/LBU/LH/LHU/LW；
- 首地址、末地址；
- 未对齐和越界访问；
- 故障时没有部分写入。

### ex_mem 和 mem_wb

应测试：

- 复位后 valid 和控制信号为 0；
- 所有字段同拍推进；
- load 同时保存地址和 load 数据；
- rd、reg_write、wb_sel 没有串拍；
- cause 非零时不会正常写回。

### WB

应测试：

- ALU 选择 result；
- Load 选择 load_data；
- JAL/JALR 选择 pc4；
- rd=x0 不写寄存器；
- cause 非零不写寄存器；
- Store/Branch 可以退休但不产生寄存器写。

### 无旁路停顿

至少覆盖：

- ALU -> ALU；
- ALU -> Branch；
- ALU -> Store 数据；
- ALU -> JALR 基址；
- Load -> ALU；
- Load -> Branch；
- Load -> Store 数据；
- Load -> JALR 基址；
- x0 不造成假依赖；
- 立即数位不造成假依赖；
- 停顿时老指令继续向 MEM/WB 推进；
- Store 只提交一次。

## 13. 实现时最容易出错的地方

1. 把 load 的 result_q（地址）误当成 load 数据写回。
2. 把 store 的 ALU B 输入当成 store 数据，store 数据应单独保存 store_data_q。
3. 故障指令仍然拉高 write_en 或 reg_we。
4. 只检查 Store 的基址 rs1，没有检查写数据 rs2。
5. stall 时冻结 EX/MEM 和 MEM/WB，导致老指令无法完成。
6. stall 时只保持 PC，不保持 IF/ID，导致消费者被新取指覆盖。
7. stall 时没有清空 ID/EX，导致消费者重复进入 EX。
8. WB 有效时过早释放消费者，导致无旁路设计读到旧值。
9. 把同步读 RAM 的 ack 接口和 README 规定的组合读接口混用。
10. 使用两个不同的控制编码头文件，导致 wb_sel、cause 或 funct3 含义不一致。

完整核联调时，前端必须遵循：停顿只保持 PC/IF-ID，ID/EX 注入气泡，EX/MEM 和 MEM/WB 继续推进；任何旁路和分支预测字段都不应加入当前设计。
