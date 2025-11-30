; 中断服务程序文件
; 包含：INT 0 和 INT 4 处理程序

; 数据段
DATA_SEG SEGMENT PUBLIC
    div0_msg        db 0dh, 0ah, '!!! Divide by Zero Exception !!!', 0dh, 0ah, '$'
    overflow_msg    db 0dh, 0ah, '!!! Overflow Exception !!!', 0dh, 0ah, '$'
DATA_SEG ENDS

; 中断服务程序代码段
ISR_SEG SEGMENT PUBLIC 'CODE'
    ASSUME CS:ISR_SEG, DS:DATA_SEG
    
    ; 声明公共过程
    PUBLIC new_int0_proc
    PUBLIC new_int4_proc

; INT 0 处理程序
new_int0_proc PROC FAR
    push ax
    push dx
    push ds
    push bp
    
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

; INT 4 处理程序
new_int4_proc PROC FAR
    push ax
    push dx
    push ds
    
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

END