; 工具函数文件
; 包含：中断向量设置和恢复

; 声明外部过程（在ISR文件中定义）
EXTRN new_int0_proc:FAR
EXTRN new_int4_proc:FAR

; 公共数据段
PUBLIC_DATA SEGMENT PUBLIC 'DATA'
    EXTRN old_int0_off:WORD
    EXTRN old_int0_seg:WORD
    EXTRN old_int4_off:WORD
    EXTRN old_int4_seg:WORD
PUBLIC_DATA ENDS

; 工具函数代码段
UTIL_SEG SEGMENT PUBLIC 'CODE'
    ASSUME CS:UTIL_SEG, DS:PUBLIC_DATA
    
    ; 声明公共过程
    PUBLIC setup_interrupts_proc
    PUBLIC restore_interrupts_proc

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
    mov ax, PUBLIC_DATA
    mov ds, ax
    mov old_int0_off, bx
    mov old_int0_seg, es
    
    ; 设置新 INT 0 向量
    mov dx, offset new_int0_proc
    mov ax, SEG new_int0_proc
    mov ds, ax
    mov ax, 2500h
    int 21h
    
    ; 保存原 INT 4 向量
    mov ax, PUBLIC_DATA
    mov ds, ax
    mov ax, 3504h
    int 21h
    mov old_int4_off, bx
    mov old_int4_seg, es
    
    ; 设置新 INT 4 向量
    mov dx, offset new_int4_proc
    mov ax, SEG new_int4_proc
    mov ds, ax
    mov ax, 2504h
    int 21h
    
    pop ds
    pop dx
    pop es
    pop bx
    pop ax
    ret
setup_interrupts_proc ENDP

; 恢复中断向量
restore_interrupts_proc PROC FAR
    push ax
    push dx
    push ds
    
    ; 恢复 INT 0 向量
    mov ax, PUBLIC_DATA
    mov ds, ax
    mov dx, old_int0_off
    mov ax, old_int0_seg
    mov ds, ax
    mov ax, 2500h
    int 21h
    
    ; 恢复 INT 4 向量
    mov ax, PUBLIC_DATA
    mov ds, ax
    mov dx, old_int4_off
    mov ax, old_int4_seg
    mov ds, ax
    mov ax, 2504h
    int 21h
    
    pop ds
    pop dx
    pop ax
    ret
restore_interrupts_proc ENDP

UTIL_SEG ENDS

END