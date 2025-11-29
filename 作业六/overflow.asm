; 重写INTO中断服务程序
.model small
.stack 100h

.data 
    ; 提示信息
    start_msg       db 0dh, 0ah, 'Program Start: Testing Overflow Interrupt', 0dh, 0ah
                    db '==========================================', 0dh, 0ah, '$'
    test_msg        db 0dh, 0ah, 'Testing overflow (127+1)...', 0dh, 0ah, '$'
    overflow_msg    db 0dh, 0ah, '!!! Overflow Error Detected !!!', 0dh, 0ah, '$'
    end_msg         db 0dh, 0ah, 'Test completed! Interrupt restored.', 0dh, 0ah, '$'
    
    ; 保存原中断向量
    old_int4_off    dw 0
    old_int4_seg    dw 0

.code
main proc
    ; 初始化数据段
    mov ax, @data
    mov ds, ax
    
    ; 显示开始信息
    lea dx, start_msg
    mov ah, 09h
    int 21h
    
    ; 保存并设置中断向量
    call save_old_interrupt
    call set_new_interrupt
    
    ; 显示测试信息
    lea dx, test_msg
    mov ah, 09h
    int 21h
    
    ; 测试溢出
    call test_overflow
    
    ; 显示结束信息
    lea dx, end_msg
    mov ah, 09h
    int 21h
    
    ; 恢复原中断向量
    call restore_old_interrupt
    
    ; 程序结束
    mov ah, 4ch
    int 21h
main endp

; ========== 保存原INT 4中断向量 ==========
save_old_interrupt proc
    push es
    push bx
    
    mov ax, 3504h       ; AH=35h(获取中断向量), AL=04h(INT 4)
    int 21h             ; 返回ES:BX指向原中断处理程序
    
    mov old_int4_off, bx    ; 保存偏移地址
    mov old_int4_seg, es    ; 保存段地址
    
    pop bx
    pop es
    ret
save_old_interrupt endp

; ========== 设置新的INT 4中断向量 ==========
set_new_interrupt proc
    push ds
    push dx
    
    mov dx, offset new_int4     ; DX = 新处理程序偏移地址
    mov ax, cs
    mov ds, ax                  ; DS:DX指向新中断处理程序
    mov ax, 2504h               ; AH=25h(设置中断向量), AL=04h
    int 21h
    
    pop dx
    pop ds
    ret
set_new_interrupt endp

; ========== 测试溢出 ==========
test_overflow proc
    mov al, 7fh         ; AL = 127 (8位有符号数最大值)
    add al, 1           ; 127 + 1 = 128
                        ; 有符号溢出: +127 -> -128
                        ; OF标志被置为1
    into                ; 检查OF标志,如果为1则调用INT 4
    ret
test_overflow endp

; ========== 恢复原INT 4中断向量 ==========
restore_old_interrupt proc
    push ds
    push dx
    
    mov dx, old_int4_off        ; 恢复原偏移地址
    mov ax, old_int4_seg
    mov ds, ax                  ; DS:DX指向原中断处理程序
    mov ax, 2504h
    int 21h
    
    pop dx
    pop ds
    ret
restore_old_interrupt endp

; ========== 新的INT 4中断服务程序 ==========
new_int4 proc
    ; 保护现场
    push ax
    push dx
    push ds
    
    ; 设置数据段
    mov ax, @data
    mov ds, ax
    
    ; 显示溢出提示信息
    lea dx, overflow_msg
    mov ah, 09h
    int 21h
    
    ; 恢复现场
    pop ds
    pop dx
    pop ax
    
    iret                ; 中断返回
new_int4 endp

end main