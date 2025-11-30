# 异常处理层次分析

## 1. 硬件层面的处理

### 除零中断（INT 0）

CPU 检测过程：

1. 执行 DIV 或 IDIV 指令
2. 检查除数是否为 0
3. 如果除数 = 0 或商超出寄存器范围
4. CPU 自动：
   - 停止当前指令执行
   - 保存 FLAGS、CS、IP 到栈
   - 跳转到中断向量表的 INT 0 地址 (0000:0000)
   - 执行中断服务程序


**硬件实现：**
- CPU 内部除法器检测除数为 0
- 触发硬件异常信号
- 中断控制器不参与（内部异常）

### 溢出中断（INT 4）

CPU 检测过程：
1. 执行算术运算指令（ADD、SUB、MUL 等）
2. 检查运算结果的符号位变化
3. 如果发生溢出，设置 OF 标志 = 1
4. 执行 INTO 指令时：
   - 检查 OF 标志
   - 如果 OF = 1，触发 INT 4

**硬件标志位：**

OF (Overflow Flag) = 1 的情况：
- 两个正数相加得负数
- 两个负数相加得正数
- 正数减负数得负数
- 负数减正数得正数

例如：
  0111 1111 (+127)
+ 0000 0001 (+1)
-----------
  1000 0000 (-128)  ← OF = 1

## 2. 操作系统层的处理

### DOS 环境下的中断处理

中断向量表（IVT）：
地址：0000:0000 - 0000:03FF (1KB)
每个中断：4 字节（段:偏移）

INT 0: 0000:0000 - 除零异常
INT 4: 0000:0010 - 溢出异常

DOS 默认处理：
- INT 0: 显示 "Divide overflow" 并终止程序
- INT 4: 通常未设置（跳转到无效地址）

**操作系统职责：**
1. 维护中断向量表
2. 提供默认异常处理程序
3. 允许程序自定义中断处理
4. 保护系统资源不被破坏

### 现代操作系统处理

Windows/Linux 异常处理：

1. 硬件触发异常
2. CPU 切换到内核模式
3. 操作系统异常调度器
4. 查找进程的异常处理表

5. 如果有用户处理程序 → 调用

   否则 → 终止进程

## 3. 语言层的处理

### C 语言处理

```c
/* 除零异常 - C 语言处理 */
#include <stdio.h>
#include <signal.h>
#include <setjmp.h>

jmp_buf jump_buffer;

void divide_by_zero_handler(int signum) {
    printf("Caught divide by zero!\n");
    longjmp(jump_buffer, 1);  // 跳转到安全点
}

int main() {
    signal(SIGFPE, divide_by_zero_handler);  // 注册信号处理
    
    if (setjmp(jump_buffer) == 0) {
        int a = 10;
        int b = 0;
        int c = a / b;  // 触发 SIGFPE 信号
    } else {
        printf("Recovered from exception\n");
    }
    
    return 0;
}
```

**C 语言机制：**

- 使用信号（`signal`）机制
- `SIGFPE`：浮点异常（包括除零）
- 通过 `signal()` 注册处理函数
- 使用 `setjmp/longjmp` 实现异常恢复

### Java 处理

```java
/* 除零异常 - Java 处理 */
public class DivideByZeroDemo {
    public static void main(String[] args) {
        try {
            int a = 10;
            int b = 0;
            int c = a / b;  // 抛出 ArithmeticException
        } catch (ArithmeticException e) {
            System.out.println("Caught: " + e.getMessage());
            // 异常处理：1. 硬件触发 → 2. JVM 捕获 → 3. 转为异常对象
        } finally {
            System.out.println("Cleanup code");
        }
    }
}

/* 溢出处理 - Java */
public class OverflowDemo {
    public static void main(String[] args) {
        // Java 不自动检测整数溢出！
        int max = Integer.MAX_VALUE;  // 2147483647
        int overflow = max + 1;       // -2147483648 (静默溢出)
        
        // 需要手动检查：
        try {
            int result = Math.addExact(max, 1);  // 抛出 ArithmeticException
        } catch (ArithmeticException e) {
            System.out.println("Overflow detected!");
        }
    }
}
```

**Java 机制：**

- `try-catch-finally` 语句
- 异常对象（`Exception` 类）
- `JVM` 将硬件异常转换为 Java 异常
- 自动栈展开（`stack unwinding`）

### Python 处理

```python
# 除零异常 - Python 处理
def test_divide_by_zero():
    try:
        a = 10
        b = 0
        c = a / b  # 抛出 ZeroDivisionError
    except ZeroDivisionError as e:
        print(f"Caught: {e}")
        # Python 解释器捕获底层异常并包装
    except Exception as e:
        print(f"Other error: {e}")
    else:
        print("No exception")  # 没有异常时执行
    finally:
        print("Cleanup")  # 总是执行

# 溢出处理 - Python
def test_overflow():
    # Python 3: 整数无限精度，不会溢出！
    big_num = 10 ** 100
    bigger = big_num + 1  # 完全正常
    
    # 但浮点数会溢出：
    import math
    try:
        result = math.exp(1000)  # inf (infinity)
        if math.isinf(result):
            raise OverflowError("Float overflow")
    except OverflowError as e:
        print(f"Caught: {e}")

test_divide_by_zero()
test_overflow()
```

**Python 机制：**
- `try-except-else-finally` 语句
- 异常类层次结构
- 解释器捕获底层异常
- 整数无溢出（自动切换到长整型）

## 层次对比总结表

| 层次 | 除零中断 | 溢出中断 |
|------|---------|---------|
| **硬件层** | CPU 检测除数=0 → 触发 INT 0 | CPU 检测溢出 → 设置 OF=1 → INTO 触发 INT 4 |
| **操作系统层** | 查找 IVT[0] → 调用处理程序 | 查找 IVT[4] → 调用处理程序 |
| **DOS** | 显示错误 → 终止程序 | 通常未设置（崩溃） |
| **Windows/Linux** | 发送 SIGFPE 信号给进程 | 发送 SIGFPE 信号（如果语言支持） |
| **C 语言** | signal(SIGFPE) 捕获 | 不自动检测，需手动检查 |
| **Java** | ArithmeticException | 不自动检测，Math.addExact() 可检测 |
| **Python** | ZeroDivisionError | 整数无溢出，浮点 OverflowError |

## 异常处理流程图

```
硬件异常发生
     ↓
CPU 保存现场（FLAGS, CS, IP）
     ↓
查找中断向量表
     ↓
跳转到中断服务程序（ISR）
     ↓
   ┌─────────────────┐
   │ 操作系统捕获    │
   └─────────────────┘
            ↓
   有用户处理程序？
      ↙        ↘
    是          否
     ↓           ↓
  调用用户    终止程序
  处理程序    (显示错误)
     ↓
  恢复执行/
  跳转到
  安全点
  ```