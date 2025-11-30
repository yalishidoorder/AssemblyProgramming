; 测试功能文件
; 包含：除零测试、溢出测试

; 声明外部标号（在主程序文件中定义）
EXTRN MAIN_LOOP:FAR

; 数据段
DATA_SEG SEGMENT PUBLIC
    div0_test_msg   db 0dh, 0ah, 'Testing: 100 / 0', 0dh, 0ah, '$'
    overflow_test_msg db 0dh, 0ah, 'Testing: 127 + 1', 0dh, 0ah, '$'
DATA_SEG ENDS

; 测试代码段
TEST_SEG SEGMENT PUBLIC 'CODE'
    ASSUME CS:TEST_SEG, DS:DATA_SEG
    
    ; 声明公共过程（供主程序调用）
    PUBLIC test_divide_zero_proc
    PUBLIC test_overflow_proc

; 除零测试
test_divide_zero_proc PROC FAR
    push ax
    push dx
    push ds
    
    mov ax, DATA_SEG
    mov ds, ax
    
    ; 显示测试信息
    lea dx, div0_test_msg
    mov ah, 09h
    int 21h
    
    ; 触发除零异常
    mov ax, 100
    mov bl, 0
    div bl
    
    pop ds
    pop dx
    pop ax
    
    ; 返回主程序
    jmp far ptr MAIN_LOOP
test_divide_zero_proc ENDP

; 溢出测试
test_overflow_proc PROC FAR
    push ax
    push dx
    push ds
    
    mov ax, DATA_SEG
    mov ds, ax
    
    ; 显示测试信息
    lea dx, overflow_test_msg
    mov ah, 09h
    int 21h
    
    ; 触发溢出异常
    mov al, 7Fh
    add al, 1
    into
    
    pop ds
    pop dx
    pop ax
    
    ; 返回主程序
    jmp far ptr MAIN_LOOP
test_overflow_proc ENDP

TEST_SEG ENDS

END