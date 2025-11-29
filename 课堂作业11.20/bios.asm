.model small
.stack 100h

.data 
    welcome_msg     db 0dh, 0ah, '========================================', 0dh, 0ah
                    db 'BIOS Keyboard Interrupt Demo', 0dh, 0ah
                    db '========================================', 0dh, 0ah
                    db 'Press any key to see scan code and ASCII', 0dh, 0ah
                    db 'Press any Shift key alone to exit', 0dh, 0ah
                    db '========================================', 0dh, 0ah, '$'
    
    prompt_msg      db 0dh, 0ah, 'Waiting for key press (or press Shift to exit)...', 0dh, 0ah, '$'
    scancode_msg    db 0dh, 0ah, 'Scan Code: $'
    ascii_msg       db '  ASCII Code: $'
    hex_prefix      db '0x$'
    exit_msg        db 0dh, 0ah, 0dh, 0ah, 'Shift key detected! Program exit.', 0dh, 0ah, '$'
    checking_msg    db '.', '$'

.code
main proc
    ; 初始化数据段
    mov ax, @data
    mov ds, ax
    
    ; 显示欢迎信息
    lea dx, welcome_msg
    mov ah, 09h
    int 21h

main_loop:
    ; 显示提示信息
    lea dx, prompt_msg
    mov ah, 09h
    int 21h

wait_for_key:
    ; 先检查Shift键状态（不阻塞）
    call check_shift_key
    cmp al, 1
    je exit_program         ; 如果Shift被按下，立即退出
    
    ; 检查是否有按键在缓冲区（不阻塞）
    mov ah, 01h             ; 功能01h：检查键盘缓冲区
    int 16h                 ; ZF=1表示没有按键，ZF=0表示有按键
    jz wait_for_key         ; 如果没有按键，继续等待
    
    ; 有按键，读取它
    mov ah, 00h             ; 功能00h：读取按键
    int 16h                 ; AH=扫描码，AL=ASCII码
    
    ; 显示按键信息
    call display_key_info
    
    ; 继续循环
    jmp main_loop

exit_program:
    ; 显示退出信息
    lea dx, exit_msg
    mov ah, 09h
    int 21h
    
    ; 程序结束
    mov ah, 4ch
    int 21h
main endp

; ========== 检查是否按下Shift键 ==========
; 功能：调用BIOS int 16h的02h功能检查Shift键状态
; 返回：AL=1表示按下Shift, AL=0表示未按下
check_shift_key proc
    push bx
    
    mov ah, 02h             ; BIOS功能02h: 获取键盘状态标志
    int 16h                 ; 调用BIOS键盘中断
                            ; 返回: AL=键盘状态字节
    
    mov bl, al              ; 保存状态到BL
    
    ; 检查Bit 0或Bit 1是否为1（任一Shift键）
    and bl, 03h             ; BL = BL AND 00000011b
    cmp bl, 0               ; 比较是否为0
    je shift_not_pressed    ; 如果为0，表示都没按下
    
    ; Shift键被按下
    mov al, 1
    jmp shift_check_end
    
shift_not_pressed:
    mov al, 0
    
shift_check_end:
    pop bx
    ret
check_shift_key endp

; ========== 显示按键信息 ==========
; 功能：显示扫描码和ASCII码（十六进制格式）
; 输入：AH=扫描码, AL=ASCII码
display_key_info proc
    push ax
    push bx
    push cx
    push dx
    
    ; 保存AX的值
    mov bx, ax              ; BH=扫描码, BL=ASCII码
    
    ; 显示"Scan Code: "
    lea dx, scancode_msg
    mov ah, 09h
    int 21h
    
    ; 显示"0x"
    lea dx, hex_prefix
    mov ah, 09h
    int 21h
    
    ; 显示扫描码（十六进制）
    mov al, bh              ; 取出扫描码
    call display_hex_byte
    
    ; 显示"  ASCII Code: "
    lea dx, ascii_msg
    mov ah, 09h
    int 21h
    
    ; 显示"0x"
    lea dx, hex_prefix
    mov ah, 09h
    int 21h
    
    ; 显示ASCII码（十六进制）
    mov al, bl              ; 取出ASCII码
    call display_hex_byte
    
    ; 如果ASCII码是可打印字符，显示该字符
    cmp bl, 20h             ; 空格（0x20）
    jb skip_char_display    ; 小于空格，不可打印
    cmp bl, 7Eh             ; '~'（0x7E）
    ja skip_char_display    ; 大于'~'，不可打印
    
    ; 显示字符本身
    mov dl, ' '
    mov ah, 02h
    int 21h
    
    mov dl, '('
    mov ah, 02h
    int 21h
    
    mov dl, bl              ; 显示实际字符
    mov ah, 02h
    int 21h
    
    mov dl, ')'
    mov ah, 02h
    int 21h
    
skip_char_display:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
display_key_info endp

; ========== 显示一个字节的十六进制值 ==========
; 输入：AL=要显示的字节
; 功能：将AL转换为两位十六进制并显示
display_hex_byte proc
    push ax
    push bx
    push cx
    push dx
    
    mov bl, al              ; 保存原值
    
    ; 显示高4位
    mov al, bl
    mov cl, 4
    shr al, cl              ; 右移4位，得到高4位
    call hex_to_char        ; 转换为字符
    mov dl, al
    mov ah, 02h
    int 21h
    
    ; 显示低4位
    mov al, bl
    and al, 0Fh             ; 保留低4位
    call hex_to_char        ; 转换为字符
    mov dl, al
    mov ah, 02h
    int 21h
    
    pop dx
    pop cx
    pop bx
    pop ax
    ret
display_hex_byte endp

; ========== 将十六进制数字转换为ASCII字符 ==========
; 输入：AL=十六进制数字(0-15)
; 返回：AL=对应的ASCII字符('0'-'9'或'A'-'F')
hex_to_char proc
    cmp al, 9
    jbe hex_is_digit        ; 如果<=9，是数字
    
    ; 是字母A-F
    sub al, 10              ; 0Ah->0, 0Bh->1, ..., 0Fh->5
    add al, 'A'             ; 转换为'A'-'F'
    jmp hex_char_end
    
hex_is_digit:
    add al, '0'             ; 转换为'0'-'9'
    
hex_char_end:
    ret
hex_to_char endp

end main