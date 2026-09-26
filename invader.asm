.MODEL SMALL
.STACK 100h

.DATA
; ===== 状态 =====
STATE_MENU   EQU 0
STATE_GAME   EQU 1
STATE_EXIT   EQU 2
STATE_PAUSE  EQU 3
STATE_WIN    EQU 4
STATE_LOSE   EQU 5

GameState  DB STATE_MENU
MenuIndex DB 0
PauseIndex DB 0
GameOverIndex  DB 0          ; 结算菜单选项 0=再玩一次, 1=回主菜单

; ===== 玩家 =====
PlayerX DB 40
PlayerY DB 22
PlayerCh DB '^'

; ===== 子弹 =====
BulletActive DB 0
BulletX DB 0
BulletX2 DB 0     ; 第二列子弹（右侧）
BulletY DB 0
BulletCh DB '|'
; ===== 速度控制 =====
BulletTimer   DW 0     ; 当前倒计时
BulletSpeed   DW 1250    ; 初始值：数值越大，子弹越慢

; ===== 字符串 =====
TitleStr  DB 'INVADER GAME',0
Menu0Str  DB 'START GAME',0
Menu1Str  DB 'EXIT',0

PauseTitle DB '=== PAUSED ===',0
Pause0 DB 'RESUME',0
Pause1 DB 'RESTART',0
Pause2 DB 'EXIT TO MENU',0

WinTitle      DB 'VICTORY!',0
WinScoreStr   DB 'SCORE:',0
WinOption0    DB 'PLAY AGAIN',0
WinOption1    DB 'MAIN MENU',0

LoseTitle     DB 'GAME OVER',0
LoseScoreStr  DB 'SCORE:',0
LoseOption0   DB 'RETRY',0
LoseOption1   DB 'MAIN MENU',0

; ===== 玩家HP系统 =====
PlayerHP      DB 100      ; 玩家初始HP
; MaxPlayerHP   DB 100      ; 玩家最大HP
PlayerHPLabel DB 'HP:', 0       

; ===== 敌人移动系统 =====
EnemyMoveTimer DW 0        ; 敌人移动计时器（16位）
EnemyMoveSpeed DW 65535      ; 敌人移动速度
EnemyDamage    DB 20       ; 敌人对玩家造成的伤害

; ===== 敌人刷新系统 =====
EnemyRespawnTimer DW 0     ; 敌人刷新计时器（16位）
EnemyRespawnSpeed DW 60000   ; 敌人刷新速度

ENEMY_MAX    EQU 36
ENEMY_COLS  EQU 12        ; 每行 8 个
ENEMY_ROWS  EQU 3        ; 3 行

EnemyCount  db ENEMY_MAX

EnemyX      db ENEMY_MAX dup(0)
EnemyY      db ENEMY_MAX dup(0)
EnemyType   db ENEMY_MAX dup(0)
EnemyHP     db ENEMY_MAX dup(0)
EnemyAlive  db ENEMY_MAX dup(0)

; 类型属性表
EnemyChar   db 'X','O','#'
EnemyInitHP db 1,2,3
EnemyScore  db 10,20,50

ExplodeX    db 0
ExplodeY    db 0

Score       dw 0
WinScore    dw 100        ; 通关分数 

ScoreLabel  db 'SCORE:', 0
ScoreBuf    db '00000', 0   ; 固定 5 位十进制

.CODE
START:
    mov ax, @data
    mov ds, ax
    call InitScreen

MAIN_LOOP:
    mov al, GameState
    cmp al, STATE_MENU
    je  MENU_LOOP
    cmp al, STATE_GAME
    je  GAME_LOOP
    cmp al, STATE_PAUSE
    jne NOT_PAUSE       ; 如果不是暂停状态，继续检查
    jmp PAUSE_LOOP      ; 如果是暂停状态，使用jmp跳转
NOT_PAUSE:
    cmp al, STATE_WIN
    jne NOT_WIN         ; 如果不是胜利状态，继续检查
    jmp WIN_STATE       ; 如果是胜利状态，使用jmp跳转
NOT_WIN:
    cmp al, STATE_LOSE
    jne NOT_LOSE        ; 如果不是失败状态，继续检查
    jmp LOSE_STATE      ; 如果是失败状态，使用jmp跳转
NOT_LOSE:
    cmp al, STATE_EXIT
    jne CONTINUE_MAIN
    jmp EXIT_PROGRAM
CONTINUE_MAIN:
    jmp MAIN_LOOP

; ================= 菜单 =================
MENU_LOOP:
    call DrawMenu
    call ReadMenuKey
    jmp MAIN_LOOP

; ================= 游戏 =================
GAME_LOOP:
    call ClearScreen
    mov PlayerX, 40
    mov BulletActive, 0
    mov PlayerHP, 100

    call InitEnemies
    call DrawEnemies

    mov Score, 0

    ; 显示 SCORE  HP 标签
    mov dh, 0
    mov dl, 0
    call SetCursor
    mov si, OFFSET ScoreLabel
    call PrintString

    mov dh, 0
    mov dl, 20
    call SetCursor
    mov si, OFFSET PlayerHPLabel
    call PrintString

    call DrawUI


GAME_FRAME:
    call DrawPlayer
    call UpdateBullet
    call UpdateEnemies      
    ;call CheckEnemyPlayerCollision  
    call ReadGameKey
    
    ; 检查胜利条件
    mov ax, Score
    cmp ax, WinScore
    jge GAME_WIN
    
    ; 检查失败条件（HP为0）
    cmp PlayerHP, 0
    jle GAME_LOSE

    ; 如果仍然在 GAME 状态，继续跑帧
    cmp GameState, STATE_GAME
    je  GAME_FRAME

    ; 否则跳回主状态机
    jmp MAIN_LOOP

GAME_WIN:
    mov GameState, STATE_WIN
    jmp MAIN_LOOP

GAME_LOSE:
    mov GameState, STATE_LOSE
    jmp MAIN_LOOP

; ================= 暂停 =================
PAUSE_LOOP: 
    call DrawPauseMenu 
    call ReadPauseKey 
    jmp MAIN_LOOP

; ================= 退出 =================
EXIT_PROGRAM:
    ; --- 恢复光标显示 ---
    mov ah, 01h
    mov cx, 0607h   ; 0607h 是标准 VGA 下划线光标的设置
    int 10h

    mov ax, 4C00h
    int 21h

; ================= 胜利结算 =================
WIN_STATE:
    call DrawWinScreen
    call ReadWinKey
    jmp MAIN_LOOP

; ================= 失败结算 =================
LOSE_STATE:
    call DrawLoseScreen
    call ReadLoseKey
    jmp MAIN_LOOP

; ============== 基础函数 ==============
InitScreen PROC
    mov ax, 0003h
    int 10h

    ; --- 隐藏光标 ---
    mov ah, 01h
    mov cx, 2607h  ; CH=26h (位5为1则隐藏), CL=07h
    int 10h
    ret
InitScreen ENDP

ClearScreen PROC
    mov ax, 0600h
    mov bh, 07h
    mov cx, 0000h
    mov dx, 184Fh
    int 10h
    ret
ClearScreen ENDP

SetCursor PROC
    mov ah, 02h
    mov bh, 0
    int 10h
    ret
SetCursor ENDP

PrintChar PROC
    mov ah, 0Eh
    mov bh, 0
    mov bl, 0Ah
    int 10h
    ret
PrintChar ENDP

PrintString PROC
.next:
    lodsb
    cmp al, 0
    je  .done
    call PrintChar
    jmp .next
.done:
    ret
PrintString ENDP

; ============== 分数和HP显示 ==============
DrawUI PROC
    ; 显示分数
    mov ax, Score
    mov di, OFFSET ScoreBuf
    call WordToDec5
    
    mov dh, 0
    mov dl, 6          ; SCORE: 后面
    call SetCursor
    mov si, OFFSET ScoreBuf
    call PrintString
    
    ; 显示HP
    mov dh, 0
    mov dl, 20         ; 屏幕中间位置
    call SetCursor
    mov si, OFFSET PlayerHPLabel
    call PrintString
    
    ; 将HP转换为字符串
    xor ax, ax
    mov al, PlayerHP
    mov di, OFFSET ScoreBuf
    call WordToDec5
    
    mov dh, 0
    mov dl, 24         ; HP: 后面
    call SetCursor
    mov si, OFFSET ScoreBuf
    call PrintString
    
    ret
DrawUI ENDP


; ============== 炮台 ==============
DrawPlayer PROC
    mov dh, PlayerY
    mov dl, PlayerX
    call SetCursor
    mov al, PlayerCh
    call PrintChar
    ret
DrawPlayer ENDP

ErasePlayer PROC
    mov dh, PlayerY
    mov dl, PlayerX
    call SetCursor
    mov al, ' '
    call PrintChar
    ret
ErasePlayer ENDP

; ============== 子弹 ==============
UpdateBullet PROC
    cmp BulletActive, 1
    jne UB_RET

    ; --- 速度控制 ---
    dec BulletTimer
    jnz UB_RET

    mov ax, BulletSpeed
    mov BulletTimer, ax

    ; ===== 擦除旧子弹 =====
    mov dh, BulletY
    mov dl, BulletX
    call SetCursor
    mov al, ' '
    call PrintChar

    mov dl, BulletX2
    call SetCursor
    mov al, ' '
    call PrintChar

    ; ===== 计算新位置 =====
    dec BulletY
    cmp BulletY, 0
    jle BULLET_END        ; 飞出屏幕

    ; ===== 碰撞检测 =====
    call CheckBulletHit
    cmp BulletActive, 0
    je  UB_RET            ; 命中后直接返回

    ; ===== 绘制新子弹 =====
    mov dh, BulletY
    mov dl, BulletX
    call SetCursor
    mov al, '|'
    call PrintChar

    mov dh, BulletY
    mov dl, BulletX2
    call SetCursor
    mov al, '|'
    call PrintChar

UB_RET:
    ret

BULLET_END:
    mov BulletActive, 0
    ret
UpdateBullet ENDP

; ============== 子弹检测逻辑 ==============
CheckBulletHit PROC
    push si
    push ax
    push bx

    xor si, si
    mov cl, EnemyCount
    xor ch, ch

CHK_LOOP:
    cmp EnemyAlive[si], 1
    jne CHK_NEXT_E

    ; Y 相等？
    mov al, EnemyY[si]
    cmp al, BulletY
    jne CHK_NEXT_E

    ; X 相等？
    mov al, EnemyX[si]
    cmp al, BulletX
    je HIT
    cmp al, BulletX2
    jne CHK_NEXT_E

    ; ===== 命中 =====
HIT:
    dec EnemyHP[si]

    cmp EnemyHP[si], 0
    jg HIT_ONLY

    ; 敌人死亡
    mov EnemyAlive[si], 0

    ; 擦除敌人
    mov dh, EnemyY[si]
    mov dl, EnemyX[si]
    call SetCursor
    mov al, ' '
    call PrintChar

    ; ===== 加分 =====
    mov bl, EnemyType[si]
    xor bh, bh

    mov al, EnemyScore[bx]
    cbw                     ; AL → AX
    add Score, ax
    call DrawUI
    mov BulletActive, 0

HIT_ONLY:
    mov BulletActive, 0
    jmp HIT_END

CHK_NEXT_E:
    inc si
    loop CHK_LOOP

HIT_END:
    pop bx
    pop ax
    pop si
    ret
CheckBulletHit ENDP

; ============== 绘制胜利结算页面 ==============
DrawWinScreen PROC
    call ClearScreen
    
    ; 显示胜利标题
    mov dh, 8
    mov dl, 32
    call SetCursor
    mov si, OFFSET WinTitle
    call PrintString
    
    ; 显示分数
    mov dh, 10
    mov dl, 34
    call SetCursor
    mov si, OFFSET WinScoreStr
    call PrintString
    
    ; 显示实际分数
    mov ax, Score
    mov di, OFFSET ScoreBuf
    call WordToDec5
    
    mov dh, 10
    mov dl, 44
    call SetCursor
    mov si, OFFSET ScoreBuf
    call PrintString
    
    ; 显示选项
    mov dh, 14
    mov dl, 32
    call SetCursor
    mov si, OFFSET WinOption0
    call PrintString
    
    mov dh, 16
    mov dl, 32
    call SetCursor
    mov si, OFFSET WinOption1
    call PrintString
    
    ; 绘制光标
    mov al, GameOverIndex
    cmp al, 0
    je  WIN_CURSOR0
    
    mov dh, 16
    jmp WIN_CURSOR
    
WIN_CURSOR0:
    mov dh, 14

WIN_CURSOR:
    mov dl, 30
    call SetCursor
    mov al, '>'
    call PrintChar
    
    ret
DrawWinScreen ENDP

; ============== 读取胜利页面按键 ==============
ReadWinKey PROC
    mov ah, 00h
    int 16h
    
    cmp ah, 48h      ; ↑
    je  WIN_UP
    cmp ah, 50h      ; ↓
    je  WIN_DOWN
    cmp ah, 1Ch      ; Enter
    je  WIN_ENTER
    ret

WIN_UP:
    mov GameOverIndex, 0
    ret

WIN_DOWN:
    mov GameOverIndex, 1
    ret

WIN_ENTER:
    cmp GameOverIndex, 0
    je  WIN_RESTART
    ; 回到主菜单
    mov GameState, STATE_MENU
    mov GameOverIndex, 0
    ret

WIN_RESTART:
    ; 再玩一次
    mov GameState, STATE_GAME
    mov GameOverIndex, 0
    ret
ReadWinKey ENDP

; ============== 绘制失败结算页面 ==============
DrawLoseScreen PROC
    call ClearScreen
    
    ; 显示失败标题
    mov dh, 8
    mov dl, 32
    call SetCursor
    mov si, OFFSET LoseTitle
    call PrintString
    
    ; 显示分数
    mov dh, 10
    mov dl, 34
    call SetCursor
    mov si, OFFSET LoseScoreStr
    call PrintString
    
    ; 显示实际分数
    mov ax, Score
    mov di, OFFSET ScoreBuf
    call WordToDec5
    
    mov dh, 10
    mov dl, 44
    call SetCursor
    mov si, OFFSET ScoreBuf
    call PrintString
    
    ; 显示选项
    mov dh, 14
    mov dl, 32
    call SetCursor
    mov si, OFFSET LoseOption0
    call PrintString
    
    mov dh, 16
    mov dl, 32
    call SetCursor
    mov si, OFFSET LoseOption1
    call PrintString
    
    ; 绘制光标
    mov al, GameOverIndex
    cmp al, 0
    je  LOSE_CURSOR0
    
    mov dh, 16
    jmp LOSE_CURSOR
    
LOSE_CURSOR0:
    mov dh, 14

LOSE_CURSOR:
    mov dl, 30
    call SetCursor
    mov al, '>'
    call PrintChar
    
    ret
DrawLoseScreen ENDP

; ============== 读取失败页面按键 ==============
ReadLoseKey PROC
    mov ah, 00h
    int 16h
    
    cmp ah, 48h      ; ↑
    je  LOSE_UP
    cmp ah, 50h      ; ↓
    je  LOSE_DOWN
    cmp ah, 1Ch      ; Enter
    je  LOSE_ENTER
    ret

LOSE_UP:
    mov GameOverIndex, 0
    ret

LOSE_DOWN:
    mov GameOverIndex, 1
    ret

LOSE_ENTER:
    cmp GameOverIndex, 0
    je  LOSE_RESTART
    ; 回到主菜单
    mov GameState, STATE_MENU
    mov GameOverIndex, 0
    ret

LOSE_RESTART:
    ; 再玩一次
    mov GameState, STATE_GAME
    mov GameOverIndex, 0
    ret
ReadLoseKey ENDP

; ============== 敌人初始化 ==============
InitEnemies PROC
    xor si, si
    mov cl, EnemyCount
    xor ch, ch

INIT_LOOP:
    ; ===== 计算 row / col =====
    mov ax, si
    xor dx, dx
    mov bl, ENEMY_COLS
    div bl              ; AL = row, AH = col
    
    ; 保存 row 和 col 到寄存器
    mov dh, ah          ; dh = col
    mov dl, al          ; dl = row
    
    ; ===== EnemyX = 20 + col * 4 =====
    mov bl, dh          ; col
    add bl, bl          ; *2
    add bl, bl          ; *4
    add bl, 20
    mov EnemyX[si], bl

    ; ===== EnemyY = 5 + row * 2 =====
    mov bl, dl          ; row
    add bl, bl          ; *2
    add bl, 5
    mov EnemyY[si], bl

    ; ===== EnemyType = si % 3 =====
    mov ax, si
    xor ah, ah          ; 清除 ah，使 ax = si
    mov bl, 3
    div bl              ; AH = si % 3
    
    ; 存储敌人类型
    mov bl, ah          ; 类型 (0,1,2)
    mov EnemyType[si], bl
    
    ; ===== EnemyHP =====
    xor bh, bh
    mov al, EnemyInitHP[bx]
    mov EnemyHP[si], al

    ; ===== Alive =====
    mov EnemyAlive[si], 1

    inc si
    loop INIT_LOOP

    ; 重置敌人移动计时器
    mov EnemyMoveTimer, 0
    mov EnemyRespawnTimer, 0
    
    ; 初始化玩家HP
    mov PlayerHP, 100

    ret
InitEnemies ENDP

; ============== 敌人绘制 ==============
DrawEnemies PROC
    xor si, si
    mov cl, EnemyCount
    xor ch, ch

    call CheckEnemyRespawn

DRAW_LOOP:
    cmp EnemyAlive[si], 1
    jne DRAW_NEXT_E

    mov dh, EnemyY[si]
    mov dl, EnemyX[si]
    call SetCursor

    mov bl, EnemyType[si]
    mov al, EnemyChar[bx]
    call PrintChar

DRAW_NEXT_E:
    inc si
    loop DRAW_LOOP

    ret
DrawEnemies ENDP

; ============== 检查敌人刷新 ==============
CheckEnemyRespawn PROC
    ; 检查是否有存活的敌人
    xor si, si
    mov cl, EnemyCount
    xor ch, ch
    
CHECK_ALIVE:
    cmp EnemyAlive[si], 1
    je HAS_ALIVE_ENEMY
    inc si
    loop CHECK_ALIVE
    
    ; 没有存活敌人，检查是否应该刷新（由计时器控制）
    ; 现在计时器控制已经在 UpdateEnemies 中处理
    ; 所以这里直接刷新
    call RespawnEnemies
    
HAS_ALIVE_ENEMY:
    ret
CheckEnemyRespawn ENDP

; ============== 刷新敌人 ==============
RespawnEnemies PROC
    ; 找到屏幕顶部区域的最大Y坐标
    mov al, 0        ; 初始化为0
    xor si, si
    mov cl, EnemyCount
    xor ch, ch
    
FIND_MAX_Y:
    cmp EnemyAlive[si], 1
    jne FIND_NEXT
    
    ; 检查敌人的Y坐标
    mov bl, EnemyY[si]
    cmp bl, al
    jle FIND_NEXT
    mov al, bl       ; 更新最大Y坐标
    
FIND_NEXT:
    inc si
    loop FIND_MAX_Y
    
    ; 如果最大Y坐标小于8，说明有足够空间刷新
    cmp al, 8
    jl CAN_RESPAWN
    ret              ; 空间不足，不刷新
    
CAN_RESPAWN:
    ; 刷新一批新敌人
    xor si, si
    mov cl, EnemyCount
    xor ch, ch
    
RESPAWN_LOOP:
    ; 计算 row / col（和InitEnemies相同）
    mov ax, si
    xor dx, dx
    mov bl, ENEMY_COLS
    div bl              ; AL = row, AH = col
    
    ; 设置X坐标（和InitEnemies相同）
    mov bl, ah          ; col
    add bl, bl          ; *2
    add bl, bl          ; *4
    add bl, 20
    mov EnemyX[si], bl
    
    ; 设置Y坐标（从顶部开始，确保与现有敌人不重叠）
    mov bl, al          ; row
    add bl, bl          ; *2
    add bl, 1           ; 从第1行开始
    mov EnemyY[si], bl
    
    ; 设置类型和HP（和InitEnemies相同）
    mov ax, si
    xor ah, ah
    mov bl, 3
    div bl              ; AH = si % 3
    mov EnemyType[si], ah
    
    mov bl, ah
    xor bh, bh
    mov al, EnemyInitHP[bx]
    mov EnemyHP[si], al
    
    ; 设置敌人存活
    mov EnemyAlive[si], 1
    
    inc si
    loop RESPAWN_LOOP
    
    ret
RespawnEnemies ENDP

; ============== 更新敌人移动 ==============
UpdateEnemies PROC
    ; 更新移动计时器（16位）
    inc EnemyMoveTimer
    mov ax, EnemyMoveTimer
    cmp ax, EnemyMoveSpeed
    jae DO_MOVE          ; 如果大于等于，执行移动
    jmp UPDATE_RET       ; 否则直接返回

DO_MOVE:
    ; 重置计时器
    mov EnemyMoveTimer, 0
    
    ; 更新刷新计时器（16位）
    inc EnemyRespawnTimer
    mov ax, EnemyRespawnTimer
    cmp ax, EnemyRespawnSpeed
    jae DO_RESPAWN 
    jb MOVE_START        

DO_RESPAWN:
    ; 重置刷新计时器
    mov EnemyRespawnTimer, 0
    
    ; 检查是否需要刷新敌人
    call CheckEnemyRespawn
    
MOVE_START:
    ; 移动所有存活的敌人
    xor si, si
    mov cl, EnemyCount
    xor ch, ch
    
MOVE_LOOP:
    cmp EnemyAlive[si], 1
    jne NEXT_E           ; 使用短标签
    
    ; 擦除当前位置的敌人
    mov dh, EnemyY[si]
    mov dl, EnemyX[si]
    call SetCursor
    mov al, ' '
    call PrintChar
    
    ; 移动敌人（每次向下移动1格）
    inc EnemyY[si]
    
    ; 检查是否到达玩家位置
    mov al, EnemyY[si]
    mov bl, PlayerY
    dec bl
    cmp al, bl
    jl NO_HIT           ; 使用短标签
    
    ; 敌人到达玩家位置，扣血
    mov al, EnemyDamage
    sub PlayerHP, al
    jnc HP_FINE         ; 使用短标签
    mov PlayerHP, 0
    
HP_FINE:
    ; 敌人消失
    mov EnemyAlive[si], 0
    jmp NEXT_E
    
NO_HIT:
    ; 检查是否到达屏幕底部
    cmp EnemyY[si], 24
    jl DRAW_E           ; 使用短标签
    
    ; 到达底部，敌人消失
    mov EnemyAlive[si], 0
    jmp NEXT_E
    
DRAW_E:
    ; 绘制敌人到新位置
    mov dh, EnemyY[si]
    mov dl, EnemyX[si]
    call SetCursor
    mov bl, EnemyType[si]
    mov al, EnemyChar[bx]
    call PrintChar
    
NEXT_E:
    inc si
    loop MOVE_LOOP
    
UPDATE_RET:
    ret
UpdateEnemies ENDP

; ============== 游戏键盘 ==============
ReadGameKey PROC
    mov ah, 01h
    int 16h
    jz  NO_KEY

    mov ah, 00h
    int 16h

    cmp ah, 01h      ; ESC
    je  ENTER_PAUSE

    cmp ah, 4Bh      ; ←
    jne CHECK_RIGHT
    cmp PlayerX, 0
    je  NO_KEY
    call ErasePlayer
    dec PlayerX
    ret

CHECK_RIGHT:
    cmp ah, 4Dh      ; →
    jne CHECK_FIRE
    cmp PlayerX, 79
    je  NO_KEY
    call ErasePlayer
    inc PlayerX
    ret

CHECK_FIRE:
    cmp al, ' '
    jne NO_KEY
    cmp BulletActive, 0
    jne NO_KEY

    mov BulletActive, 1
    mov al, PlayerX
    mov BulletX, al

    inc al
    mov BulletX2, al     ; 第二列

    mov al, PlayerY
    dec al
    mov BulletY, al

    ; 重置子弹计时器
    mov ax, BulletSpeed
    mov BulletTimer, ax
    ret

ENTER_PAUSE:
    mov GameState, STATE_PAUSE
    ret

NO_KEY:
    ret
ReadGameKey ENDP

; ============== 暂停菜单 ==============
DrawPauseMenu PROC
    call ClearScreen

    mov dh, 8
    mov dl, 30
    call SetCursor
    mov si, OFFSET PauseTitle
    call PrintString

    mov dh, 12
    mov dl, 32
    call SetCursor
    mov si, OFFSET Pause0
    call PrintString

    mov dh, 14
    mov dl, 32
    call SetCursor
    mov si, OFFSET Pause1
    call PrintString

    mov dh, 16
    mov dl, 32
    call SetCursor
    mov si, OFFSET Pause2
    call PrintString

    mov al, PauseIndex
    cmp al, 0
    je  P0
    cmp al, 1
    je  P1
    mov dh, 16
    jmp PCUR

P0: mov dh, 12
    jmp PCUR
P1: mov dh, 14   

PCUR:
    mov dl, 30
    call SetCursor
    mov al, '>'
    call PrintChar
    ret
DrawPauseMenu ENDP

ReadPauseKey PROC
    mov ah, 00h
    int 16h

    cmp ah, 48h
    je  PAUSE_UP
    cmp ah, 50h
    je  PAUSE_DOWN
    cmp ah, 1Ch
    je  PAUSE_ENTER
    ret

PAUSE_UP:
    mov PauseIndex, 0
    ret

PAUSE_DOWN:
    cmp PauseIndex, 2
    je NO_P
    inc PauseIndex
    ret

PAUSE_ENTER:
    cmp PauseIndex, 0
    je  PAUSE_RESUME
    cmp PauseIndex, 1
    je  PAUSE_RESTART
    mov GameState, STATE_MENU
    ret

PAUSE_RESUME:
    mov GameState, STATE_GAME
    ret

PAUSE_RESTART:
    mov GameState, STATE_GAME
    call ClearScreen
    mov PlayerX, 40
    mov BulletActive, 0
    ret

NO_P:
    ret
ReadPauseKey ENDP

; ============== 主菜单 ==============
DrawMenu PROC
    call ClearScreen

    mov dh, 5
    mov dl, 32
    call SetCursor
    mov si, OFFSET TitleStr
    call PrintString

    mov dh, 10
    mov dl, 34
    call SetCursor
    mov si, OFFSET Menu0Str
    call PrintString

    mov dh, 12
    mov dl, 34
    call SetCursor
    mov si, OFFSET Menu1Str
    call PrintString

    mov al, MenuIndex
    cmp al, 0
    je  MC0
    mov dh, 12
    jmp MCUR
MC0:
    mov dh, 10
MCUR:
    mov dl, 32
    call SetCursor
    mov al, '>'
    call PrintChar
    ret
DrawMenu ENDP

ReadMenuKey PROC
    mov ah, 00h
    int 16h
    cmp ah, 48h
    je  MU
    cmp ah, 50h
    je  MD
    cmp ah, 1Ch
    je  ME
    ret
MU:
    mov MenuIndex, 0
    ret
MD:
    mov MenuIndex, 1
    ret
ME:
    cmp MenuIndex, 0
    je  MG
    mov GameState, STATE_EXIT
    ret
MG:
    mov GameState, STATE_GAME
    ret
ReadMenuKey ENDP

; ===============================
; AX = 数值
; DS:DI -> 5 字符缓冲区
; ===============================
WordToDec5 PROC
    push ax
    push bx
    push cx
    push dx
    push si
    
    mov cx, 5
    mov bx, 10
    
    lea si, [di+4]      ; SI 指向最后一个字符
    
WTD_LOOP:
    xor dx, dx
    div bx              ; AX = AX / 10, DL = 余数
    add dl, '0'
    mov [si], dl        ; 写当前位
    dec si              ; 向前移动
    loop WTD_LOOP
    
    ; 将前面的0替换为空格
    mov cx, 4
    lea si, [di]
    
REMOVE_ZEROS:
    cmp byte ptr [si], '0'
    jne DONE_ZEROS
    mov byte ptr [si], ' '
    inc si
    loop REMOVE_ZEROS
    
DONE_ZEROS:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
WordToDec5 ENDP

END START
