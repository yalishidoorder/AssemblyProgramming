// overflow_c.c - 使用C语言内联汇编实现
#include <stdio.h>
#include <dos.h>

// 保存原中断向量
void interrupt(*old_int4)();

// 新的INT 4中断服务程序
void interrupt new_int4()
{
    // 内联汇编:保存寄存器
    _asm {
        push ax
        push bx
        push cx
        push dx
        push ds
    }

    // 显示溢出错误信息
    printf("\n!!! Overflow Error Detected !!!\n");

    // 内联汇编:恢复寄存器并返回
    _asm {
        pop ds
        pop dx
        pop cx
        pop bx
        pop ax
    }

    // 注意:不需要显式iret,编译器会处理
}

int main()
{
    printf("Program Start: Testing Overflow Interrupt\n");
    printf("==========================================\n\n");

    // 保存原INT 4中断向量
    old_int4 = getvect(0x04);

    // 设置新的INT 4中断向量
    setvect(0x04, new_int4);

    printf("Testing overflow condition...\n");

    // 内联汇编:测试溢出
    _asm {
        mov al, 7Fh; AL = 127 (8位有符号数最大值)
        add al, 1; 加1导致溢出: 127 + 1 = 128(超出范围)
        ; 结果:AL = 80h(-128), OF = 1
        into; 如果OF = 1, 调用INT 4
    }

    printf("\nAfter overflow test\n");

    // 恢复原INT 4中断向量
    setvect(0x04, old_int4);

    printf("\nProgram End: Interrupt restored\n");

    return 0;
}