; 主程序文件
; 包含：程序入口、主循环、菜单

; 声明外部过程（在其他文件中定义）
EXTRN test_divide_zero_proc:FAR
EXTRN test_overflow_proc:FAR
EXTRN setup_interrupts_proc:FAR
EXTRN restore_interrupts_proc:FAR

; 声明公共数据段
DATA_SEG SEGMENT PUBLIC
    menu_msg        db 0dh, 0ah, '========================================', 0dh, 0ah
                    db 'Multi-File Demo (CS:IP Changes)', 0dh, 0ah
                    db '========================================', 0dh, 0ah
                    db '1. Test Divide by Zero', 0dh, 0ah
                    db '2. Test Overflow', 0dh, 0ah
                    db '3. Exit Program', 0dh, 0ah
                    db 'Select (1-3): $'
    
    exit_msg        db 0dh, 0ah, 'Program terminated.', 0dh, 0ah, '$'
DATA_SEG ENDS

; 公共数据段（其他文件也会用到）
PUBLIC_DATA SEGMENT PUBLIC 'DATA'
    old_int0_off    dw 0
    old_int0_seg    dw 0
    old_int4_off    dw 0
    old_int4_seg    dw 0
PUBLIC_DATA ENDS

; 堆栈段
STACK_SEG SEGMENT STACK
    dw 128 dup(0)
STACK_SEG ENDS

; 主程序代码段
MAIN_SEG SEGMENT PUBLIC 'CODE'
    ASSUME CS:MAIN_SEG, DS:DATA_SEG, SS:STACK_SEG
    
    ; 声明公共标号（供其他文件跳转）
    PUBLIC MAIN_LOOP
    
START:
    ; 初始化数据段
    mov ax, DATA_SEG
    mov ds, ax
    
    ; 段间调用：调用工具文件的初始化函数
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
    ; 段间跳转到测试文件
    jmp far ptr test_divide_zero_proc

JUMP_TO_OVF_TEST:
    ; 段间跳转到测试文件
    jmp far ptr test_overflow_proc

EXIT_PROGRAM:
    ; 段间调用工具文件
    call far ptr restore_interrupts_proc
    
    ; 显示退出信息
    lea dx, exit_msg
    mov ah, 09h
    int 21h
    
    ; 程序结束
    mov ah, 4ch
    int 21h

MAIN_SEG ENDS

END START