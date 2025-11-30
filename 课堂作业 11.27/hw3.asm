; homework3_macro.asm - 宏汇编演示（修正版）
.model small
.stack 100h

; ========================================
; 宏定义部分
; ========================================

; 宏1：显示字符串
PRINT_STRING MACRO string_offset
    push ax
    push dx
    lea dx, string_offset
    mov ah, 09h
    int 21h
    pop dx
    pop ax
ENDM

; 宏2：显示单个字符
PRINT_CHAR MACRO char
    push ax
    push dx
    mov dl, char
    mov ah, 02h
    int 21h
    pop dx
    pop ax
ENDM

; 宏3：保存所有寄存器
SAVE_REGS MACRO
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp
    push ds
    push es
ENDM

; 宏4：恢复所有寄存器
RESTORE_REGS MACRO
    pop es
    pop ds
    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
ENDM

; 宏5：设置数据段
SET_DATA_SEG MACRO
    push ax
    mov ax, @data
    mov ds, ax
    pop ax
ENDM

; 宏6：等待按键
WAIT_KEY MACRO
    mov ah, 01h
    int 21h
    ; AL保留输入字符，供调用者使用
ENDM

; 宏7：显示换行
PRINT_NEWLINE MACRO
    PRINT_CHAR 0dh
    PRINT_CHAR 0ah
ENDM

; 宏8：除零测试（将过程改成宏）
TEST_DIVIDE_ZERO_MACRO MACRO
    push ax
    push bx
    
    PRINT_STRING div0_test_msg
    
    mov ax, 100
    mov bl, 1
    div bl
    
    PRINT_STRING div0_complete_msg
    
    pop bx
    pop ax
ENDM

; 宏9：溢出测试（将过程改成宏）
TEST_OVERFLOW_MACRO MACRO
    push ax
    
    PRINT_STRING overflow_test_msg
    
    mov al, 7Fh
    add al, 1
    into
    
    PRINT_STRING overflow_complete_msg
    
    pop ax
ENDM

; 宏10：端口输入
PORT_INPUT MACRO port_num, dest_reg
    push dx
    mov dx, port_num
    in dest_reg, dx
    pop dx
ENDM

; 宏11：端口输出
PORT_OUTPUT MACRO port_num, src_val
    push ax
    push dx
    mov dx, port_num
    mov al, src_val
    out dx, al
    pop dx
    pop ax
ENDM

.data 
    ; 菜单和提示信息
    menu_msg        db 0dh, 0ah, '========================================', 0dh, 0ah
                    db 'MACRO vs PROC Demo', 0dh, 0ah
                    db '========================================', 0dh, 0ah
                    db '1. Test using PROC (procedure)', 0dh, 0ah
                    db '2. Test using MACRO (macro)', 0dh, 0ah
                    db '3. String operations demo', 0dh, 0ah
                    db '4. Port I/O demo', 0dh, 0ah
                    db '5. Exit Program', 0dh, 0ah
                    db 'Select (1-5): $'
    
    ; 测试相关信息
    div0_test_msg       db 0dh, 0ah, 'Testing divide...', '$'
    div0_complete_msg   db ' Done!', 0dh, 0ah, '$'
    
    overflow_test_msg   db 0dh, 0ah, 'Testing overflow...', '$'
    overflow_complete_msg db ' Done!', 0dh, 0ah, '$'
    
    proc_msg            db 0dh, 0ah, 'Using PROCEDURE (CALL/RET)', 0dh, 0ah, '$'
    macro_msg           db 0dh, 0ah, 'Using MACRO (inline expansion)', 0dh, 0ah, '$'
    
    ; 字符串操作演示
    string_demo_msg     db 0dh, 0ah, '=== String Operations Demo ===', 0dh, 0ah, '$'
    newline_str         db 0dh, 0ah, '$'
    
    demo1_msg           db '1. MOVSB - String Copy', 0dh, 0ah, '$'
    source_label        db '  Source: $'
    dest_label          db '  Dest:   $'
    source_str          db 'Hello, MACRO!', '$'
    dest_str            db 20 dup('$')
    
    demo2_msg           db 0dh, 0ah, '2. CMPSB - String Compare', 0dh, 0ah, '$'
    compare_str1        db 'ABCDE', '$'
    compare_str2        db 'ABCDE', '$'
    compare_result_same db '  Strings are SAME', 0dh, 0ah, '$'
    compare_result_diff db '  Strings are DIFFERENT', 0dh, 0ah, '$'
    
    demo3_msg           db 0dh, 0ah, '3. SCASB - String Scan (find M)', 0dh, 0ah, '$'
    char_found_msg      db '  Character M found!', 0dh, 0ah, '$'
    char_not_found_msg  db '  Character not found!', 0dh, 0ah, '$'
    
    demo4_msg           db 0dh, 0ah, '4. LODSB/STOSB - Load/Store', 0dh, 0ah, '$'
    uppercase_label     db '  Uppercase: $'
    
    ; 端口I/O演示
    port_demo_msg       db 0dh, 0ah, '=== Port I/O Demo ===', 0dh, 0ah
                        db 'Reading keyboard status port 64h', 0dh, 0ah, '$'
    port_result_msg     db 'Port value (hex): $'
    speaker_msg         db 'Testing speaker (Port 61h)... $'
    speaker_done_msg    db 'Done!', 0dh, 0ah, '$'
    
    ; 退出信息
    exit_msg            db 0dh, 0ah, 'Program terminated.', 0dh, 0ah, '$'
    
    ; 保存原中断向量
    old_int4_off        dw 0
    old_int4_seg        dw 0

.code
main proc
    ; 初始化
    SET_DATA_SEG
    
    ; 设置INT 4中断向量
    call setup_int4
    
main_loop:
    ; 显示菜单
    PRINT_STRING menu_msg
    
    ; 读取选择（修正版）
    mov ah, 01h
    int 21h         ; AL = 用户输入的字符
    
    ; 处理选择
    cmp al, '1'
    je use_procedure
    cmp al, '2'
    je use_macro
    cmp al, '3'
    je string_operations
    cmp al, '4'
    je port_io_demo
    cmp al, '5'
    je exit_program
    jmp main_loop

use_procedure:
    PRINT_STRING proc_msg
    call test_divide_proc
    call test_overflow_proc
    jmp main_loop

use_macro:
    PRINT_STRING macro_msg
    TEST_DIVIDE_ZERO_MACRO
    TEST_OVERFLOW_MACRO
    jmp main_loop

string_operations:
    call string_demo
    jmp main_loop

port_io_demo:
    call port_demo
    jmp main_loop

exit_program:
    call restore_int4
    PRINT_STRING exit_msg
    mov ah, 4ch
    int 21h

main endp

; ========================================
; 过程定义部分（用于对比）
; ========================================

; 过程1：除零测试（用过程实现，对比宏）
test_divide_proc PROC
    push ax
    push bx
    push dx
    
    lea dx, div0_test_msg
    mov ah, 09h
    int 21h
    
    mov ax, 100
    mov bl, 1
    div bl
    
    lea dx, div0_complete_msg
    mov ah, 09h
    int 21h
    
    pop dx
    pop bx
    pop ax
    ret
test_divide_proc ENDP

; 过程2：溢出测试（用过程实现，对比宏）
test_overflow_proc PROC
    push ax
    push dx
    
    lea dx, overflow_test_msg
    mov ah, 09h
    int 21h
    
    mov al, 7Fh
    add al, 1
    into
    
    lea dx, overflow_complete_msg
    mov ah, 09h
    int 21h
    
    pop dx
    pop ax
    ret
test_overflow_proc ENDP

; ========================================
; 字符串操作演示
; ========================================

string_demo PROC
    push ax
    push cx
    push si
    push di
    push ds
    push es
    
    PRINT_STRING string_demo_msg
    
    ; === 演示1：MOVSB - 字符串复制 ===
    PRINT_STRING demo1_msg
    
    ; 设置源和目标
    mov ax, @data
    mov ds, ax
    mov es, ax
    lea si, source_str
    lea di, dest_str
    mov cx, 13
    cld
    
    ; 使用MOVSB复制
    rep movsb
    
    ; 显示结果
    lea dx, source_label
    mov ah, 09h
    int 21h
    lea dx, source_str
    mov ah, 09h
    int 21h
    
    PRINT_NEWLINE
    
    lea dx, dest_label
    mov ah, 09h
    int 21h
    lea dx, dest_str
    mov ah, 09h
    int 21h
    
    PRINT_NEWLINE
    
    ; === 演示2：CMPSB - 字符串比较 ===
    PRINT_STRING demo2_msg
    
    lea si, compare_str1
    lea di, compare_str2
    mov cx, 5
    cld
    
    ; 使用CMPSB比较
    repe cmpsb
    
    je strings_equal
    
    ; 不相等
    lea dx, compare_result_diff
    mov ah, 09h
    int 21h
    jmp after_compare
    
strings_equal:
    ; 相等
    lea dx, compare_result_same
    mov ah, 09h
    int 21h
    
after_compare:
    
    ; === 演示3：SCASB - 字符串扫描 ===
    PRINT_STRING demo3_msg
    
    lea di, source_str
    mov al, 'M'
    mov cx, 13
    cld
    
    repne scasb
    
    jne char_not_found
    
    ; 找到了
    lea dx, char_found_msg
    mov ah, 09h
    int 21h
    jmp after_scan
    
char_not_found:
    lea dx, char_not_found_msg
    mov ah, 09h
    int 21h
    
after_scan:
    
    ; === 演示4：LODSB/STOSB ===
    PRINT_STRING demo4_msg
    
    ; 清空目标
    lea di, dest_str
    mov cx, 20
    mov al, '$'
    rep stosb
    
    ; 使用LODSB读取，转大写，用STOSB写入
    lea si, source_str
    lea di, dest_str
    cld
    
convert_loop:
    lodsb
    cmp al, '$'
    je convert_done
    
    ; 转大写
    cmp al, 'a'
    jb not_lowercase
    cmp al, 'z'
    ja not_lowercase
    sub al, 20h
    
not_lowercase:
    stosb
    jmp convert_loop
    
convert_done:
    mov al, '$'
    stosb
    
    lea dx, uppercase_label
    mov ah, 09h
    int 21h
    lea dx, dest_str
    mov ah, 09h
    int 21h
    
    PRINT_NEWLINE
    
    pop es
    pop ds
    pop di
    pop si
    pop cx
    pop ax
    ret

string_demo ENDP

; ========================================
; 端口I/O演示
; ========================================

port_demo PROC
    push ax
    push dx
    
    PRINT_STRING port_demo_msg
    
    ; 读取键盘控制器状态端口（64h）
    mov dx, 64h
    in al, dx
    
    ; 显示结果
    lea dx, port_result_msg
    mov ah, 09h
    int 21h
    
    ; 显示十六进制值
    call print_hex_byte
    
    PRINT_NEWLINE
    PRINT_NEWLINE
    
    ; 演示：控制扬声器（端口61h）
    lea dx, speaker_msg
    mov ah, 09h
    int 21h
    
    ; 读取端口61h
    mov dx, 61h
    in al, dx
    
    ; 设置bit 0和bit 1来打开扬声器
    or al, 03h
    out dx, al
    
    ; 延迟
    mov cx, 0FFFFh
delay1:
    loop delay1
    
    ; 关闭扬声器
    mov dx, 61h
    in al, dx
    and al, 0FCh
    out dx, al
    
    lea dx, speaker_done_msg
    mov ah, 09h
    int 21h
    
    pop dx
    pop ax
    ret

port_demo ENDP

; ========================================
; 辅助函数
; ========================================

; 显示AL中的十六进制值（修正版）
print_hex_byte PROC
    push ax
    push bx
    push cx
    push dx
    
    mov bh, al          ; 保存原值到BH
    
    ; 显示高4位
    mov al, bh
    mov cl, 4
    shr al, cl          ; 右移4位
    call hex_digit_to_char
    mov dl, al
    mov ah, 02h
    int 21h
    
    ; 显示低4位
    mov al, bh
    and al, 0Fh
    call hex_digit_to_char
    mov dl, al
    mov ah, 02h
    int 21h
    
    pop dx
    pop cx
    pop bx
    pop ax
    ret
print_hex_byte ENDP

; 将十六进制数字(0-15)转换为ASCII字符
; 输入：AL = 0-15
; 输出：AL = '0'-'9'或'A'-'F'
hex_digit_to_char PROC
    cmp al, 9
    jbe is_digit
    
    ; 是A-F
    sub al, 10
    add al, 'A'
    ret
    
is_digit:
    ; 是0-9
    add al, '0'
    ret
hex_digit_to_char ENDP

; 设置INT 4中断向量
setup_int4 PROC
    push ax
    push bx
    push es
    push dx
    push ds
    
    ; 保存原向量
    mov ax, 3504h
    int 21h
    mov old_int4_off, bx
    mov old_int4_seg, es
    
    ; 设置新向量
    mov dx, offset new_int4
    mov ax, cs
    mov ds, ax
    mov ax, 2504h
    int 21h
    
    pop ds
    pop dx
    pop es
    pop bx
    pop ax
    ret
setup_int4 ENDP

; 恢复INT 4中断向量
restore_int4 PROC
    push ax
    push dx
    push ds
    
    mov ax, @data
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
restore_int4 ENDP

; INT 4中断服务程序
new_int4 PROC
    push ax
    push dx
    push ds
    
    mov ax, @data
    mov ds, ax
    
    lea dx, overflow_msg
    mov ah, 09h
    int 21h
    
    pop ds
    pop dx
    pop ax
    iret

overflow_msg db 0dh, 0ah, '[INT 4 triggered]', 0dh, 0ah, '$'

new_int4 ENDP

end main