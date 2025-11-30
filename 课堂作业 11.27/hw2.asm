; 单文件多代码段版本
; 演示段间跳转：CS和IP的变化

; ========== 数据段 ==========
DATA_SEG SEGMENT
    menu_msg        db 0dh, 0ah, '========================================', 0dh, 0ah
                    db 'Multi-Segment Demo (CS:IP Changes)', 0dh, 0ah
                    db '========================================', 0dh, 0ah
                    db '1. Test Divide by Zero', 0dh, 0ah
                    db '2. Test Overflow', 0dh, 0ah
                    db '3. Exit Program', 0dh, 0ah
                    db 'Select (1-3): $'
    
    div0_test_msg   db 0dh, 0ah, 'Testing: 100 / 0', 0dh, 0ah, '$'
    div0_msg        db 0dh, 0ah, '!!! Divide by Zero Exception !!!', 0dh, 0ah, '$'
    
    overflow_test_msg db 0dh, 0ah, 'Testing: 127 + 1', 0dh, 0ah, '$'
    overflow_msg    db 0dh, 0ah, '!!! Overflow Exception !!!', 0dh, 0ah, '$'
    
    exit_msg        db 0dh, 0ah, 'Program terminated.', 0dh, 0ah, '$'
    
    old_int0_off    dw 0
    old_int0_seg    dw 0
    old_int4_off    dw 0
    old_int4_seg    dw 0
DATA_SEG ENDS

; ========== 堆栈段 ==========
STACK_SEG SEGMENT STACK
    dw 128 dup(0)
STACK_SEG ENDS

; ========== 主程序段 (MAIN_SEG) ==========
MAIN_SEG SEGMENT
    ASSUME CS:MAIN_SEG, DS:DATA_SEG, SS:STACK_SEG
    
START:
    ; 初始化数据段
    mov ax, DATA_SEG
    mov ds, ax
    
    ; 段间调用：调用工具段的初始化函数
    ; 注意：这里会改变CS！
    call far ptr setup_interrupts_proc
    
MAIN_LOOP:
    ; 显示菜单
    lea dx, menu_msg
    mov ah, 09h
    int 21h
    
    ; 读取用户选择
    mov ah, 01h
    int 21h
    
    ; 处理选择
    cmp al, '1'
    je JUMP_TO_DIV_TEST
    cmp al, '2'
    je JUMP_TO_OVF_TEST
    cmp al, '3'
    je EXIT_PROGRAM
    jmp MAIN_LOOP

JUMP_TO_DIV_TEST:
    ; 段间跳转：跳转到测试段
    ; 注意：jmp far ptr 会改变 CS:IP！
    jmp far ptr test_divide_zero_proc

JUMP_TO_OVF_TEST:
    ; 段间跳转：跳转到测试段
    jmp far ptr test_overflow_proc

EXIT_PROGRAM:
    ; 段间调用：恢复中断向量
    call far ptr restore_interrupts_proc
    
    ; 显示退出信息
    lea dx, exit_msg
    mov ah, 09h
    int 21h
    
    ; 程序结束
    mov ah, 4ch
    int 21h

MAIN_SEG ENDS

; ========== 测试功能段 (TEST_SEG) ==========
TEST_SEG SEGMENT
    ASSUME CS:TEST_SEG, DS:DATA_SEG

; 除零测试过程
test_divide_zero_proc PROC FAR
    push ax
    push dx
    push ds
    
    ; 设置数据段
    mov ax, DATA_SEG
    mov ds, ax
    
    ; 显示测试信息
    lea dx, div0_test_msg
    mov ah, 09h
    int 21h
    
    ; 触发除零异常
    mov ax, 100
    mov bl, 0
    div bl              ; 触发 INT 0
    
    pop ds
    pop dx
    pop ax
    
    ; 段间返回：返回到主程序段
    ; 注意：jmp far ptr 改变 CS:IP
    jmp far ptr MAIN_LOOP
test_divide_zero_proc ENDP

; 溢出测试过程
test_overflow_proc PROC FAR
    push ax
    push dx
    push ds
    
    ; 设置数据段
    mov ax, DATA_SEG
    mov ds, ax
    
    ; 显示测试信息
    lea dx, overflow_test_msg
    mov ah, 09h
    int 21h
    
    ; 触发溢出异常
    mov al, 7Fh
    add al, 1
    into                ; 触发 INT 4
    
    pop ds
    pop dx
    pop ax
    
    ; 段间返回：返回到主程序段
    jmp far ptr MAIN_LOOP
test_overflow_proc ENDP

TEST_SEG ENDS

; ========== 中断服务程序段 (ISR_SEG) ==========
ISR_SEG SEGMENT
    ASSUME CS:ISR_SEG, DS:DATA_SEG

; INT 0 中断服务程序
new_int0_proc PROC FAR
    push ax
    push dx
    push ds
    push bp
    
    ; 设置数据段
    mov ax, DATA_SEG
    mov ds, ax
    
    ; 显示错误信息
    lea dx, div0_msg
    mov ah, 09h
    int 21h
    
    ; 修正返回地址
    mov bp, sp
    add word ptr [bp+8], 2
    
    pop bp
    pop ds
    pop dx
    pop ax
    iret
new_int0_proc ENDP

; INT 4 中断服务程序
new_int4_proc PROC FAR
    push ax
    push dx
    push ds
    
    ; 设置数据段
    mov ax, DATA_SEG
    mov ds, ax
    
    ; 显示错误信息
    lea dx, overflow_msg
    mov ah, 09h
    int 21h
    
    pop ds
    pop dx
    pop ax
    iret
new_int4_proc ENDP

ISR_SEG ENDS

; ========== 工具函数段 (UTIL_SEG) ==========
UTIL_SEG SEGMENT
    ASSUME CS:UTIL_SEG, DS:DATA_SEG

; 设置中断向量
setup_interrupts_proc PROC FAR
    push ax
    push bx
    push es
    push dx
    push ds
    
    ; 保存原 INT 0 向量
    mov ax, 3500h
    int 21h
    mov ax, DATA_SEG
    mov ds, ax
    mov old_int0_off, bx
    mov old_int0_seg, es
    
    ; 设置新 INT 0 向量
    push ds
    mov dx, offset new_int0_proc
    mov ax, ISR_SEG         ; 注意：中断处理程序在ISR_SEG段
    mov ds, ax
    mov ax, 2500h
    int 21h
    pop ds
    
    ; 保存原 INT 4 向量
    mov ax, 3504h
    int 21h
    mov old_int4_off, bx
    mov old_int4_seg, es
    
    ; 设置新 INT 4 向量
    push ds
    mov dx, offset new_int4_proc
    mov ax, ISR_SEG         ; 注意：中断处理程序在ISR_SEG段
    mov ds, ax
    mov ax, 2504h
    int 21h
    pop ds
    
    pop ds
    pop dx
    pop es
    pop bx
    pop ax
    ret                     ; 远返回：恢复CS和IP
setup_interrupts_proc ENDP

; 恢复中断向量
restore_interrupts_proc PROC FAR
    push ax
    push dx
    push ds
    
    ; 恢复 INT 0 向量
    mov ax, DATA_SEG
    mov ds, ax
    mov dx, old_int0_off
    mov ax, old_int0_seg
    mov ds, ax
    mov ax, 2500h
    int 21h
    
    ; 恢复 INT 4 向量
    mov ax, DATA_SEG
    mov ds, ax
    mov dx, old_int4_off
    mov ax, old_int4_seg
    mov ds, ax
    mov ax, 2504h
    int 21h
    
    pop ds
    pop dx
    pop ax
    ret                     ; 远返回
restore_interrupts_proc ENDP

UTIL_SEG ENDS

END START