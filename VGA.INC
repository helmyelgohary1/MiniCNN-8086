; =========================================================
; VGA.INC - Shared VGA Mode 13h (320x200x256) Primitives
; =========================================================
; Provides palette setup, clipped rectangle/border drawing,
; byte grid rendering, Mode 13h BIOS text/number output,
; and the Predict Image screen.
;
; All procedures use strict 8086 instructions, preserve
; modified registers, and restore ES before returning.
; =========================================================

; ---------------------------------------------------------
; VgaInitPalette: Program 64 grayscale + 8 UI accent colors
;   0..63  -> linear grayscale (i, i, i)
;   64..71 -> UI accent colors from vga_accent_pal
; Preserves: AX, BX, CX, DX, SI
; ---------------------------------------------------------
VgaInitPalette PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV DX, 03C8H
    XOR AL, AL
    OUT DX, AL

    MOV DX, 03C9H
    XOR BL, BL
    MOV CX, 64

vga_pal_gray_loop:
    MOV AL, BL
    OUT DX, AL
    OUT DX, AL
    OUT DX, AL
    INC BL
    LOOP vga_pal_gray_loop

    LEA SI, vga_accent_pal
    MOV CX, 24

vga_pal_ui_loop:
    MOV AL, [SI]
    OUT DX, AL
    INC SI
    LOOP vga_pal_ui_loop

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaInitPalette ENDP


; ---------------------------------------------------------
; VgaEnterMode13: Switch to 320x200x256 Mode 13h & init DAC
; Preserves: AX, BX, CX, DX
; ---------------------------------------------------------
VgaEnterMode13 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    MOV AX, 0013H
    INT 10H
    CALL VgaInitPalette

    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaEnterMode13 ENDP


; ---------------------------------------------------------
; VgaExitToText: Restore standard 80x25 DOS text Mode 03h
; Preserves: AX, BX, CX, DX
; ---------------------------------------------------------
VgaExitToText PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    MOV AX, 0003H
    INT 10H

    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaExitToText ENDP


; ---------------------------------------------------------
; VgaClearScreen: Fill 320x200 VGA framebuffer with color AL
; Inputs: AL = palette color
; Preserves: AX, CX, DI, ES
; ---------------------------------------------------------
VgaClearScreen PROC

    PUSH AX
    PUSH CX
    PUSH DI
    PUSH ES

    MOV AH, AL
    MOV CX, VGA_SEG
    MOV ES, CX
    XOR DI, DI
    MOV CX, 32000
    CLD
    REP STOSW

    POP ES
    POP DI
    POP CX
    POP AX
    RET

VgaClearScreen ENDP


; ---------------------------------------------------------
; VgaFillRect: Draw clipped filled rectangle in Mode 13h
; Inputs:
;   AX = x, BX = y, CX = width, DX = height, BP = color (low byte)
; Preserves: AX, BX, CX, DX, SI, DI, BP, ES
; ---------------------------------------------------------
VgaFillRect PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP
    PUSH ES

    CMP CX, 0
    JLE vga_fr_done_jmp
    CMP DX, 0
    JLE vga_fr_done_jmp

    ; Clip X to [0, VGA_WIDTH)
    CMP AX, 0
    JGE vga_fr_x_nonneg
    ADD CX, AX
    JLE vga_fr_done_jmp
    XOR AX, AX

vga_fr_x_nonneg:
    CMP AX, VGA_WIDTH
    JAE vga_fr_done_jmp
    MOV SI, AX
    ADD SI, CX
    CMP SI, VGA_WIDTH
    JBE vga_fr_x_ok
    MOV CX, VGA_WIDTH
    SUB CX, AX

vga_fr_x_ok:
    ; Clip Y to [0, VGA_HEIGHT)
    CMP BX, 0
    JGE vga_fr_y_nonneg
    ADD DX, BX
    JLE vga_fr_done_jmp
    XOR BX, BX

vga_fr_y_nonneg:
    CMP BX, VGA_HEIGHT
    JAE vga_fr_done_jmp
    MOV SI, BX
    ADD SI, DX
    CMP SI, VGA_HEIGHT
    JBE vga_fr_y_ok
    MOV DX, VGA_HEIGHT
    SUB DX, BX
    JMP SHORT vga_fr_y_ok

vga_fr_done_jmp:
    JMP SHORT vga_fr_done

vga_fr_y_ok:
    ; Save width in SI; compute DI = y * 320 + x = (y << 8) + (y << 6) + x
    MOV SI, CX
    MOV DI, BX
    MOV CL, 6
    SHL DI, CL
    MOV BH, BL
    XOR BL, BL
    ADD DI, BX
    ADD DI, AX

    MOV AX, VGA_SEG
    MOV ES, AX
    MOV AX, BP
    CLD

vga_fr_row_loop:
    PUSH DI
    MOV CX, SI
    REP STOSB
    POP DI
    ADD DI, VGA_WIDTH
    DEC DX
    JNZ vga_fr_row_loop

vga_fr_done:
    POP ES
    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaFillRect ENDP


; ---------------------------------------------------------
; VgaDrawBorder: Draw 1px rectangle outline around (x, y, w, h)
; Inputs:
;   AX = x, BX = y, CX = width, DX = height, BP = color (low byte)
; Preserves: AX, BX, CX, DX, SI, DI, BP
; ---------------------------------------------------------
VgaDrawBorder PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    CMP CX, 0
    JLE vga_db_done
    CMP DX, 0
    JLE vga_db_done

    ; Top edge: (x, y, w, 1)
    PUSH DX
    MOV DX, 1
    CALL VgaFillRect
    POP DX

    ; Bottom edge: (x, y + h - 1, w, 1)
    CMP DX, 1
    JBE vga_db_sides
    PUSH BX
    PUSH DX
    ADD BX, DX
    DEC BX
    MOV DX, 1
    CALL VgaFillRect
    POP DX
    POP BX

vga_db_sides:
    ; Left edge: (x, y, 1, h)
    PUSH CX
    MOV CX, 1
    CALL VgaFillRect
    POP CX

    ; Right edge: (x + w - 1, y, 1, h)
    CMP CX, 1
    JBE vga_db_done
    ADD AX, CX
    DEC AX
    MOV CX, 1
    CALL VgaFillRect

vga_db_done:
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaDrawBorder ENDP


; ---------------------------------------------------------
; VgaDrawByteGrid: Render N x N unsigned byte grid (0..255)
; Inputs:
;   SI = offset of byte grid (N*N bytes)
;   AX = x0, BX = y0, CX = N, DX = scale
; Preserves: AX, BX, CX, DX, SI, DI, BP
; ---------------------------------------------------------
VgaDrawByteGrid PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    MOV vga_grid_x0, AX
    MOV vga_grid_y0, BX
    MOV vga_grid_n, CX
    MOV vga_grid_scale, DX

    MOV vga_cur_y, BX
    MOV DI, CX

vga_bg_row_loop:
    MOV AX, vga_grid_x0
    MOV vga_cur_x, AX
    MOV CX, vga_grid_n

vga_bg_col_loop:
    MOV AL, [SI]
    INC SI
    XOR AH, AH
    SHR AL, 1
    SHR AL, 1
    MOV BP, AX

    PUSH CX
    MOV AX, vga_cur_x
    MOV BX, vga_cur_y
    MOV CX, vga_grid_scale
    MOV DX, CX
    CALL VgaFillRect
    POP CX

    MOV AX, vga_grid_scale
    ADD vga_cur_x, AX
    LOOP vga_bg_col_loop

    MOV AX, vga_grid_scale
    ADD vga_cur_y, AX
    DEC DI
    JNZ vga_bg_row_loop

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaDrawByteGrid ENDP


; ---------------------------------------------------------
; VgaSetCursor: Set Mode 13h BIOS text cursor (row DH, col DL)
; Preserves: AX, BX, DX
; ---------------------------------------------------------
VgaSetCursor PROC

    PUSH AX
    PUSH BX

    MOV AH, 02H
    XOR BH, BH
    INT 10H

    POP BX
    POP AX
    RET

VgaSetCursor ENDP


; ---------------------------------------------------------
; VgaPrintChar: Print character AL in color BL at cursor
; Preserves: AX, BX
; ---------------------------------------------------------
VgaPrintChar PROC

    PUSH AX
    PUSH BX

    MOV AH, 0EH
    XOR BH, BH
    INT 10H

    POP BX
    POP AX
    RET

VgaPrintChar ENDP


; ---------------------------------------------------------
; VgaDrawTextCur: Print ASCIIZ/'$' string at current cursor
; Inputs:
;   SI = string offset, BL = color
; Preserves: AX, BX, DX, SI
; ---------------------------------------------------------
VgaDrawTextCur PROC

    PUSH AX
    PUSH SI

vga_dtc_loop:
    MOV AL, [SI]
    CMP AL, 0
    JE  vga_dtc_done
    CMP AL, '$'
    JE  vga_dtc_done
    CALL VgaPrintChar
    INC SI
    JMP SHORT vga_dtc_loop

vga_dtc_done:
    POP SI
    POP AX
    RET

VgaDrawTextCur ENDP


; ---------------------------------------------------------
; VgaDrawTextAt: Print ASCIIZ or '$'-terminated string at (DH, DL)
; Inputs:
;   SI = string offset, DH = row (0..24), DL = col (0..39), BL = color
; Preserves: AX, BX, DX, SI
; ---------------------------------------------------------
VgaDrawTextAt PROC

    CALL VgaSetCursor
    CALL VgaDrawTextCur
    RET

VgaDrawTextAt ENDP


; ---------------------------------------------------------
; VgaPrintNum32: Print signed 32-bit integer DX:AX in color BL
; Preserves: AX, BX, CX, DX, SI, DI
; ---------------------------------------------------------
VgaPrintNum32 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    TEST DX, DX
    JNS vga_p32_pos

    PUSH AX
    PUSH DX
    MOV AL, '-'
    CALL VgaPrintChar
    POP DX
    POP AX

    NEG AX
    ADC DX, 0
    NEG DX

vga_p32_pos:
    XOR CX, CX
    MOV DI, 10

vga_p32_div:
    MOV SI, AX
    MOV AX, DX
    XOR DX, DX
    DIV DI
    XCHG AX, SI
    DIV DI
    PUSH DX
    INC CX
    MOV DX, SI

    PUSH AX
    OR  AX, DX
    POP AX
    JNE vga_p32_div

vga_p32_print:
    POP AX
    ADD AL, '0'
    CALL VgaPrintChar
    LOOP vga_p32_print

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaPrintNum32 ENDP


; ---------------------------------------------------------
; VgaPrintNum16: Print unsigned 16-bit integer AX in color BL
; Preserves: AX, BX, CX, DX, SI, DI
; ---------------------------------------------------------
VgaPrintNum16 PROC

    PUSH DX
    XOR DX, DX
    CALL VgaPrintNum32
    POP DX
    RET

VgaPrintNum16 ENDP


; ---------------------------------------------------------
; VgaShowPredictScreen: Mode 13h Predict Image View
; Inputs:
;   AX = predicted digit (0..9)
;   Uses raw_image, score_lo, score_hi
; Preserves: AX, BX, CX, DX, SI, BP
; ---------------------------------------------------------
VgaShowPredictScreen PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH BP

    MOV vga_pred_cls, AX

    XOR AL, AL
    CALL VgaClearScreen

    ; Header: Row 1, Col 10
    LEA SI, msg_vga_pred_hdr
    MOV DH, 1
    MOV DL, 10
    MOV BL, COL_YELLOW
    CALL VgaDrawTextAt

    ; Cyan 1px border around 140x140 image
    MOV AX, 89
    MOV BX, 19
    MOV CX, 142
    MOV DX, 142
    MOV BP, COL_CYAN
    CALL VgaDrawBorder

    ; Render raw_image (28x28 @ scale 5 = 140x140) at (90, 20)
    LEA SI, raw_image
    MOV AX, 90
    MOV BX, 20
    MOV CX, RAW_SIZE
    MOV DX, 5
    CALL VgaDrawByteGrid

    ; Predicted Digit at Row 21, Col 10
    LEA SI, msg_vga_pred_lbl
    MOV DH, 21
    MOV DL, 10
    MOV BL, 63
    CALL VgaDrawTextAt

    MOV AX, vga_pred_cls
    ADD AL, '0'
    MOV BL, COL_GREEN
    CALL VgaPrintChar

    ; Score at Row 22, Col 10
    LEA SI, msg_vga_score_lbl
    MOV DH, 22
    MOV DL, 10
    MOV BL, 63
    CALL VgaDrawTextAt

    MOV AX, score_lo
    MOV DX, score_hi
    MOV BL, COL_YELLOW
    CALL VgaPrintNum32

    ; Prompt at Row 24, Col 6
    LEA SI, msg_vga_press_key
    MOV DH, 24
    MOV DL, 6
    MOV BL, COL_CYAN
    CALL VgaDrawTextAt

    ; Wait for any keypress
    XOR AH, AH
    INT 16H

    POP BP
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaShowPredictScreen ENDP
