# CS:IP变化对照表

|指令类型 | 示例| CS变化| IP变化|
| --- | --- |--- |--- |
| 段内跳转 | `jmp SHORT label`| 否 | 是|
| 段内跳转 | `jmp NEAR label`| 否 | 是|
| 段内跳转 | `jmp FAR label`| 是 | 是|
| 段内调用 | `call NEAR proc`| 是 | 是|
| 段内调用 | `call FAR proc`| 是 | 是|
| 段内返回 | `ret`          | 是 | 是|
| 段内返回 | `retf`         | 是 | 是|

## 无条件跳转指令jmp可以跨段跳转

jmp的三种形式

```asm
; 1. 短跳转（SHORT）：-128到+127字节
jmp SHORT label     ; 段内，1字节偏移
                    ; 机器码：EB offset

; 2. 近跳转（NEAR）：同一段内
jmp NEAR label      ; 段内，2字节偏移
jmp label           ; 默认是NEAR
                    ; 机器码：E9 offset_low offset_high

; 3. 远跳转（FAR）：跨段跳转
jmp FAR label       ; 跨段，4字节（段:偏移）
jmp FAR PTR label
                    ; 机器码：EA offset_low offset_high seg_low seg_high
```