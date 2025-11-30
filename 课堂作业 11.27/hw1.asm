; 除零中断和溢出中断演示
.model small
.stack 100h

.data 
    menu_msg        db 0dh, 0ah, '========================================', 0dh, 0ah
                    db 'Exception Handling Demo', 0dh, 0ah
                    db '========================================', 0dh, 0ah
                    db '1. Test Divide by Zero (INT 0)', 0dh, 0ah
                    db '2. Test Overflow (INT 4)', 0dh, 0ah
                    db '3. Exit Program', 0dh, 0ah
                    db 'Select (1-3): $'
    
    ; 除零中断相关
    div0_test_msg   db 0dh, 0ah, 'Testing: 100 / 0', 0dh, 0ah, '$'
    div0_msg        db 0dh, 0ah, '!!! Divide by Zero Exception !!!', 0dh, 0ah
                    db 'Hardware: CPU detected division by zero', 0dh, 0ah
                    db 'OS Level: INT 0 handler invoked', 0dh, 0ah
                    db 'Language: Would throw exception', 0dh, 0ah, '$'
    
    ; 溢出中断相关
    overflow_test_msg db 0dh, 0ah, 'Testing: 127 + 1 (signed byte)', 0dh, 0ah, '$'
    overflow_msg    db 0dh, 0ah, '!!! Overflow Exception !!!', 0dh, 0ah
                    db 'Hardware: CPU set OF flag to 1', 0dh, 0ah
                    db 'OS Level: INT 4 handler invoked', 0dh, 0ah
                    db 'Language: Would throw exception', 0dh, 0ah, '$'
    
    exit_msg        db 0dh, 0ah, 'Program terminated.', 0dh, 0ah, '$'
    
    ; 保存原中断向量
    old_int0_off    dw 0
    old_int0_seg    dw 0
    old_int4_off    dw 0
    old_int4_seg    dw 0

.code
main proc
    ; 初始化数据段
    mov ax, @data
    mov ds, ax
    
    ; 保存并设置中断向量
    call setup_interrupts
    
main_menu:
    ; 显示菜单
    lea dx, menu_msg
    mov ah, 09h
    int 21h
    
    ; 读取用户选择
    mov ah, 01h
    int 21h
    
    ; 处理选择
    cmp al, '1'
    je test_divide_zero
    cmp al, '2'
    je test_overflow
    cmp al, '3'
    je exit_program
    jmp main_menu           ; 无效输入，重新显示菜单

test_divide_zero:
    ; 显示测试信息
    lea dx, div0_test_msg
    mov ah, 09h
    int 21h
    
    ; 触发除零异常
    mov ax, 100             ; 被除数 = 100
    mov bl, 0               ; 除数 = 0
    div bl                  ; 触发 INT 0
    
    ; 如果没有中断处理，程序会崩溃
    ; 有了我们的处理程序，会继续执行
    jmp main_menu

test_overflow:
    ; 显示测试信息
    lea dx, overflow_test_msg
    mov ah, 09h
    int 21h
    
    ; 触发溢出异常
    mov al, 7Fh             ; AL = 127 (最大正数)
    add al, 1               ; 127 + 1 = -128 (溢出)
    into                    ; 触发 INT 4
    
    jmp main_menu

exit_program:
    ; 恢复原中断向量
    call restore_interrupts
    
    ; 显示退出信息
    lea dx, exit_msg
    mov ah, 09h
    int 21h
    
    ; 程序结束
    mov ah, 4ch
    int 21h
main endp

; ========== 设置中断向量 ==========
setup_interrupts proc
    push ax
    push bx
    push es
    push dx
    push ds
    
    ; === 保存原 INT 0 向量 ===
    mov ax, 3500h           ; 获取 INT 0 向量
    int 21h
    mov old_int0_off, bx
    mov old_int0_seg, es
    
    ; === 设置新 INT 0 向量 ===
    mov dx, offset new_int0
    mov ax, cs
    mov ds, ax
    mov ax, 2500h           ; 设置 INT 0 向量
    int 21h
    
    ; === 恢复数据段 ===
    mov ax, @data
    mov ds, ax
    
    ; === 保存原 INT 4 向量 ===
    mov ax, 3504h           ; 获取 INT 4 向量
    int 21h
    mov old_int4_off, bx
    mov old_int4_seg, es
    
    ; === 设置新 INT 4 向量 ===
    mov dx, offset new_int4
    mov ax, cs
    mov ds, ax
    mov ax, 2504h           ; 设置 INT 4 向量
    int 21h
    
    pop ds
    pop dx
    pop es
    pop bx
    pop ax
    ret
setup_interrupts endp

; ========== 恢复中断向量 ==========
restore_interrupts proc
    push ax
    push dx
    push ds
    
    ; === 恢复 INT 0 向量 ===
    mov dx, old_int0_off
    mov ax, old_int0_seg
    mov ds, ax
    mov ax, 2500h
    int 21h
    
    ; === 恢复数据段 ===
    mov ax, @data
    mov ds, ax
    
    ; === 恢复 INT 4 向量 ===
    mov dx, old_int4_off
    mov ax, old_int4_seg
    mov ds, ax
    mov ax, 2504h
    int 21h
    
    pop ds
    pop dx
    pop ax
    ret
restore_interrupts endp

; ========== INT 0 中断服务程序（除零异常）==========
new_int0 proc
    push ax
    push dx
    push ds
    push bp             ; 保存BP
    
    ; 设置数据段
    mov ax, @data
    mov ds, ax
    
    ; 显示除零错误信息
    lea dx, div0_msg
    mov ah, 09h
    int 21h
    
    ; 修正返回地址，跳过导致异常的指令
    ; 栈布局（从低地址到高地址）：
    ; BP+0: 旧BP值
    ; BP+2: DS值
    ; BP+4: DX值
    ; BP+6: AX值
    ; BP+8: IP (返回地址)
    ; BP+10: CS
    ; BP+12: FLAGS
    
    mov bp, sp          ; BP指向栈顶
    add word ptr [bp+8], 2  ; IP += 2，跳过 div 指令（2字节）
    
    pop bp
    pop ds
    pop dx
    pop ax
    
    iret
new_int0 endp

; ========== INT 4 中断服务程序（溢出异常）==========
new_int4 proc
    push ax
    push dx
    push ds
    
    ; 设置数据段
    mov ax, @data
    mov ds, ax
    
    ; 显示溢出错误信息
    lea dx, overflow_msg
    mov ah, 09h
    int 21h
    
    pop ds
    pop dx
    pop ax
    
    iret
new_int4 endp

end main