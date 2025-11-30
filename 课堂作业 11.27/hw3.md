# hw3

## 宏 vs 过程的详细对比

### 对比

```bash
========================================
MACRO vs PROC 详细对比
========================================

1. 代码生成方式
-----------------

【PROC（过程）】
定义位置：
    test_proc PROC
        push ax
        mov ax, 100
        pop ax
        ret
    test_proc ENDP

调用位置：
    call test_proc      ; 机器码：E8 xx xx（3字节）

生成的代码：
    - 调用处：只有CALL指令（3字节）
    - 定义处：过程代码只存在一份
    - 总大小 = 3字节 × 调用次数 + 过程代码大小

【MACRO（宏）】
定义位置：
    TEST_MACRO MACRO
        push ax
        mov ax, 100
        pop ax
    ENDM

使用位置：
    TEST_MACRO          ; 不是指令，是汇编指示

生成的代码：
    - 每次使用都展开完整代码
    - 调用处：push ax / mov ax,100 / pop ax（完整代码）
    - 总大小 = 宏代码大小 × 使用次数

2. 执行效率
-----------

【PROC】
- 需要 CALL/RET 指令
- CALL：压栈返回地址
- RET：弹栈返回地址
- 有调用开销（约5-10个时钟周期）

【MACRO】
- 直接执行，无CALL/RET
- 无调用开销
- 更快（但代码更大）

3. 代码大小
-----------

示例：显示字符串的代码被调用10次

【PROC】
过程定义：
    print_proc PROC     ; 10字节
        push ax
        push dx
        lea dx, msg
        mov ah, 09h
        int 21h
        pop dx
        pop ax
        ret
    print_proc ENDP

10次调用：
    call print_proc     ; 3字节 × 10 = 30字节

总大小 = 10 + 30 = 40字节

【MACRO】
宏定义：
    PRINT_MACRO MACRO msg
        push ax
        push dx
        lea dx, msg
        mov ah, 09h
        int 21h
        pop dx
        pop ax
    ENDM

10次使用：
    PRINT_MACRO msg1    ; 10字节
    PRINT_MACRO msg2    ; 10字节
    ...
    PRINT_MACRO msg10   ; 10字节

总大小 = 10 × 10 = 100字节

结论：PROC节省空间（40 < 100）

4. 参数传递
-----------

【PROC】
通过寄存器或栈传递：
    test_proc PROC
        ; AL = 参数1
        ; BL = 参数2
        add al, bl
        ret
    test_proc ENDP
    
    调用：
    mov al, 10
    mov bl, 20
    call test_proc

【MACRO】
通过宏参数传递：
    TEST_MACRO MACRO param1, param2
        mov al, param1
        mov bl, param2
        add al, bl
    ENDM
    
    使用：
    TEST_MACRO 10, 20

5. 何时使用PROC
---------------

适合用PROC的情况：

1. 代码复杂、长度较大（>20行）
   - 例如：中断服务程序、复杂计算

2. 被多次调用
   - 例如：显示菜单（调用10次）
   - 用PROC节省代码空间

3. 需要递归
   - 宏不能递归（会无限展开）
   - 必须用PROC

4. 需要返回值
   - PROC可以通过RET返回
   - 更清晰的调用约定

5. 模块化、可移植
   - PROC可以放在单独文件
   - 便于团队协作

示例：
    ; 复杂的数学运算
    calculate_result PROC
        ; 50行代码
        ; 被调用5次
        ; 用PROC节省：50×5 - 50 - 5×3 = 185字节
        ret
    calculate_result ENDP

6. 何时使用MACRO
---------------

 适合用MACRO的情况：

1. 代码简单、短小（<10行）
   - 例如：显示字符、保存寄存器

2. 调用次数少（1-3次）
   - 宏展开不会导致代码膨胀

3. 需要高性能
   - 避免CALL/RET开销
   - 例如：循环内的操作

4. 需要灵活的参数
   - 可以传递任意类型（立即数、寄存器、内存）
   - 例如：PRINT_CHAR 'A' / PRINT_CHAR al

5. 需要在编译时计算
   - 宏在汇编时展开
   - 可以做条件汇编

6. 简化重复代码
   - 例如：保存/恢复寄存器
   - SAVE_REGS / RESTORE_REGS

示例：
    ; 简单的字符输出
    PRINT_CHAR MACRO ch
        push ax
        push dx
        mov dl, ch
        mov ah, 02h
        int 21h
        pop dx
        pop ax
    ENDM
    
    ; 调用2次
    PRINT_CHAR 'A'      ; 直接展开，快速
    PRINT_CHAR 'B'

7. 列表文件对比
---------------

【PROC版本 - homework3_macro.lst】

调用处：
0010  E8 0050     call test_divide_proc
0015  E8 0060     call test_overflow_proc

定义处：
0050              test_divide_proc PROC
0050  50              push ax
0051  53              push bx
...
005F  C3              ret
0060              test_divide_proc ENDP

【MACRO版本 - homework3_macro.lst】

使用处（展开）：
0010  50          1   push ax        ; TEST_DIVIDE_ZERO_MACRO展开
0011  53          1   push bx
0012  BA 0100     1   mov ax, 100
...                  （完整代码）
0020  5B          1   pop bx
0021  58          1   pop ax

0025  50          1   push ax        ; TEST_OVERFLOW_MACRO展开
0026  B0 7F       1   mov al, 7Fh
...                  （又一份完整代码）

注意：数字"1"表示这行代码来自宏展开

8. 内存布局对比
---------------

【PROC】
┌─────────────┐
│  CALL指令   │ 3字节（调用1）
├─────────────┤
│  CALL指令   │ 3字节（调用2）
├─────────────┤
│  CALL指令   │ 3字节（调用3）
├─────────────┤
│  ...        │
├─────────────┤
│  过程代码   │ N字节（只有一份）
└─────────────┘
总大小 = 3×调用次数 + N

【MACRO】
┌─────────────┐
│  宏展开代码 │ N字节（使用1）
├─────────────┤
│  宏展开代码 │ N字节（使用2）
├─────────────┤
│  宏展开代码 │ N字节（使用3）
├─────────────┤
│  ...        │
└─────────────┘
总大小 = N×使用次数

9. 实际例子对比
---------------

场景：显示10条不同的消息

【方案1：使用PROC】
print_string PROC       ; 10字节
    push ax
    push dx
    lea dx, [bx]        ; BX传递消息地址
    mov ah, 09h
    int 21h
    pop dx
    pop ax
    ret
print_string ENDP

; 10次调用
lea bx, msg1
call print_string       ; 6字节
lea bx, msg2
call print_string       ; 6字节
...
总代码 = 10 + 6×10 = 70字节

【方案2：使用MACRO】
PRINT_STRING MACRO msg
    push ax
    push dx
    lea dx, msg
    mov ah, 09h
    int 21h
    pop dx
    pop ax
ENDM

; 10次使用
PRINT_STRING msg1       ; 10字节
PRINT_STRING msg2       ; 10字节
...
总代码 = 10×10 = 100字节

结论：PROC节省30字节（30%）

10. 决策流程图
--------------

开始
  ↓
代码长度？
  ├─ <5行 → 考虑MACRO
  └─ >20行 → 使用PROC
      ↓
  调用次数？
  ├─ 1-2次 → 考虑MACRO
  └─ >5次 → 使用PROC
      ↓
  性能要求？
  ├─ 极高 → 考虑MACRO
  └─ 一般 → 使用PROC
      ↓
  需要递归？
  ├─ 是 → 必须用PROC
  └─ 否 → 继续评估
      ↓
  代码大小限制？
  ├─ 严格 → 使用PROC
  └─ 宽松 → MACRO或PROC都可

结论
====

【PROC的优势】
 节省代码空间
 支持递归
 模块化好
 调试方便

【MACRO的优势】
 执行更快（无调用开销）
 参数灵活
 代码简洁
 编译时处理
 ```

## 字符串处理指令详解

```bash
========================================
字符串处理指令详解
========================================

1. MOVS - 字符串传送
--------------------

格式：
    MOVSB    ; 传送字节 [ES:DI] ← [DS:SI], SI++, DI++
    MOVSW    ; 传送字 [ES:DI] ← [DS:SI], SI+=2, DI+=2

前缀：
    REP      ; 重复CX次

方向：
    CLD      ; DF=0,正向（地址递增）
    STD      ; DF=1,反向（地址递减）

示例：
    mov cx, 10
    lea si, source
    lea di, dest
    cld
    rep movsb          ; 复制10个字节

2. CMPS - 字符串比较
--------------------

格式：格式：
SCASB    ; 扫描字节 AL - [ES:DI]
SCASW    ; 扫描字 AX - [ES:DI]
前缀：
REPE/REPZ    ; 相等时重复
REPNE/REPNZ  ; 不等时重复
示例：
mov al, 'X'        ; 搜索字符'X'
lea di, string
mov cx, 100
cld
repne scasb        ; 扫描，找到停止
je found

LODS - 加载字符串


格式：
LODSB    ; AL ← [DS:SI], SI++
LODSW    ; AX ← [DS:SI], SI+=2
示例：
lea si, string
cld
load_loop:
lodsb              ; 加载一个字节到AL
cmp al, '$'
je done
; 处理AL
jmp load_loop

STOS - 存储字符串


格式：
STOSB    ; [ES:DI] ← AL, DI++
STOSW    ; [ES:DI] ← AX, DI+=2
前缀：
REP      ; 重复CX次
示例：
mov al, ' '        ; 空格
lea di, buffer
mov cx, 80
cld
rep stosb          ; 填充80个空格

方向标志DF


CLD: 清除DF（DF=0）
- SI和DI递增
- 正向处理字符串
STD: 设置DF（DF=1）
- SI和DI递减
- 反向处理字符串
示例：反向复制
lea si, source+9   ; 指向末尾
lea di, dest+9
mov cx, 10
std                ; 反向
rep movsb

```

## 端口I/O指令详解

1. IN指令 - 从端口输入

    格式：

    ```bash
    IN AL, port        ; AL ← Port[port] (8位端口号)
    IN AX, port        ; AX ← Port[port]
    IN AL, DX          ; AL ← Port[DX] (16位端口号)
    IN AX, DX          ; AX ← Port[DX]
    ```

    限制：
    - 直接端口号：0-255（8位）
    - DX间接：0-65535（16位）
    - 只能用AL/AX接收数据
    示例：

    ```bash
    ; 读取键盘状态（端口64h）
    mov dx, 64h
    in al, dx          ; AL = 端口64h的值
    ; 读取8位端口
    in al, 60h         ; AL ← Port[60h]
    ```

2. OUT指令 - 向端口输出

    格式：

    ```bash
    OUT port, AL       ; Port[port] ← AL
    OUT port, AX       ; Port[port] ← AX
    OUT DX, AL         ; Port[DX] ← AL
    OUT DX, AX         ; Port[DX] ← AX
    ```

    限制：
    - 只能从AL/AX输出
    - 不能直接用立即数

    示例：

    ```bash
    ; 控制扬声器（端口61h）
    mov dx, 61h
    in al, dx          ; 读取当前值
    or al, 03h         ; 设置bit 0和1
    out dx, al         ; 写回端口
    ```

3. 常用端口地址

**【键盘控制器】**

`60h` - 键盘数据端口

读：获取扫描码

写：发送命令到键盘

`64h` - 键盘状态/命令端口

读：状态寄存器

写：命令寄存器

```bash
状态位：
Bit 0: 输出缓冲区满（有数据可读）
Bit 1: 输入缓冲区满（不能写入）
Bit 2: 系统标志
Bit 3: 命令/数据（0=数据，1=命令）
```

**【系统控制】**

`61h` - 系统控制端口B

- Bit 0: 定时器2门控
- Bit 1: 扬声器数据
- Bit 2: 通道检查使能
- Bit 3: 奇偶校验使能
- Bit 4-5: 保留
- Bit 6-7: 状态位

**【定时器/计数器（8253）】**

- 40h - 计数器0（系统定时器）
- 41h - 计数器1（DRAM刷新）
- 42h - 计数器2（扬声器）
- 43h - 控制字寄存器

**【中断控制器（8259A）】**

- 20h - 主片命令端口
- 21h - 主片数据端口
- A0h - 从片命令端口
- A1h - 从片数据端口

**【串行口（COM1）】**

- 3F8h - 数据寄存器
- 3F9h - 中断使能
- 3FAh - 中断标识
- 3FBh - 线路控制
- 3FCh - 调制解调器控制
- 3FDh - 线路状态
- 3FEh - 调制解调器状态

**【并行口（LPT1）】**

- 378h - 数据端口
- 379h - 状态端口
- 37Ah - 控制端口

**宏封装端口操作**

```asm
; 读取端口到AL
READ_PORT MACRO port_num
push dx
mov dx, port_num
in al, dx
pop dx
ENDM
; 写入AL到端口
WRITE_PORT MACRO port_num, value
push ax
push dx
mov dx, port_num
mov al, value
out dx, al
pop dx
pop ax
ENDM
; 修改端口的某些位
MODIFY_PORT MACRO port_num, and_mask, or_mask
push ax
push dx
mov dx, port_num
in al, dx
and al, and_mask
or al, or_mask
out dx, al
pop dx
pop ax
ENDM
使用示例：
READ_PORT 64h          ; 读取键盘状态
WRITE_PORT 61h, 03h    ; 打开扬声器
MODIFY_PORT 61h, 0FCh, 02h  ; 修改bit 1
```

## 端口I/O vs 内存映射I/O

**【端口I/O（Port-Mapped I/O）】**

- 使用IN/OUT指令
- 独立的地址空间（0-65535）
- x86传统方式
- 示例：键盘、串口

**【内存映射I/O（Memory-Mapped I/O）】**

- 使用MOV等内存指令
- 使用内存地址空间
- 显卡常用此方式
- 示例：VGA显存（A0000h-BFFFFh）

VGA显存访问：

```asm
mov ax, 0B800h     ; 文本模式显存
mov es, ax
mov byte ptr es:[0], 'A'   ; 显示字符A
mov byte ptr es:[1], 07h   ; 属性：白字黑底
```
