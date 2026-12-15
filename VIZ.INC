; =========================================================
; VIZ.INC - 3-Stage Neural Network Visualizer (Mode 13h)
; =========================================================
; Interactive Mode 13h viewer for INT8 10-class (0-9) network:
;   Stage 1/3: Raw 28x28 vs 2x2 AvgPool 14x14 (0..15)
;   Stage 2/3: Hidden Layer (100 ReLU neurons as 10x10 grid)
;   Stage 3/3: Output Logits (0-9 bar chart) + Prediction
;
; Navigation: [Any forward key] Next, [B]/Backspace Back, [ESC] Exit
; =========================================================

; ---------------------------------------------------------
; VizStage1: Raw 28x28 (4x) vs AvgPool 14x14 (8x)
; ---------------------------------------------------------
VizStage1 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    XOR AL, AL
    CALL VgaClearScreen

    LEA SI, msg_viz_s1_hdr
    MOV DH, 1
    MOV DL, 4
    MOV BL, COL_YELLOW
    CALL VgaDrawTextAt

    MOV BL, 63
    MOV DH, 4
    LEA SI, msg_viz_raw_lbl
    MOV DL, 6
    CALL VgaDrawTextAt

    LEA SI, msg_viz_pool_lbl
    MOV DL, 24
    CALL VgaDrawTextAt

    ; Left: raw_image (28x28 @ scale 4 = 112x112) at (24, 44)
    MOV AX, 23
    MOV BX, 43
    MOV CX, 114
    MOV DX, 114
    MOV BP, COL_CYAN
    CALL VgaDrawBorder

    LEA SI, raw_image
    MOV AX, 24
    MOV BX, 44
    MOV CX, RAW_SIZE
    MOV DX, 4
    CALL VgaDrawByteGrid

    ; Right: pooled_in[0..195] (14x14 @ scale 8 = 112x112) at (184, 44)
    MOV AX, 183
    MOV BX, 43
    MOV CX, 114
    MOV DX, 114
    MOV BP, COL_CYAN
    CALL VgaDrawBorder

    LEA SI, pooled_in
    MOV AX, 44
    MOV vga_cur_y, AX
    MOV DI, POOL_DIM

viz_s1_row:
    MOV AX, 184
    MOV vga_cur_x, AX
    MOV CX, POOL_DIM

viz_s1_col:
    MOV AL, [SI]
    INC SI
    XOR AH, AH
    CMP AL, 0
    JE  viz_s1_zero

    SHL AX, 1
    SHL AX, 1
    ADD AX, 16
    CMP AX, 63
    JBE viz_s1_draw
    MOV AX, 63
    JMP SHORT viz_s1_draw

viz_s1_zero:
    XOR AX, AX

viz_s1_draw:
    MOV BP, AX
    PUSH CX
    MOV AX, vga_cur_x
    MOV BX, vga_cur_y
    MOV CX, 8
    MOV DX, 8
    CALL VgaFillRect
    POP CX

    ADD vga_cur_x, 8
    LOOP viz_s1_col

    ADD vga_cur_y, 8
    DEC DI
    JNZ viz_s1_row

    LEA SI, msg_viz_nav
    MOV DH, 23
    MOV DL, 3
    MOV BL, COL_CYAN
    CALL VgaDrawTextAt

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VizStage1 ENDP


; ---------------------------------------------------------
; VizStage2: Hidden Layer (100 ReLU neurons as 10x10 heatmap)
; ---------------------------------------------------------
VizStage2 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    XOR AL, AL
    CALL VgaClearScreen
    MOV viz_active_cnt, 0

    LEA SI, msg_viz_s2_hdr
    MOV DH, 1
    MOV DL, 5
    MOV BL, COL_YELLOW
    CALL VgaDrawTextAt

    ; Centered 10x10 grid: 12px pitch, 11x11 cells -> (100, 36), border (99, 35, 121, 121)
    MOV AX, 99
    MOV BX, 35
    MOV CX, 121
    MOV DX, 121
    MOV BP, COL_CYAN
    CALL VgaDrawBorder

    LEA SI, hidden_act
    MOV AX, 36
    MOV vga_cur_y, AX
    MOV DI, 10

viz_s2_row:
    MOV AX, 100
    MOV vga_cur_x, AX
    MOV CX, 10

viz_s2_col:
    MOV AL, [SI]
    INC SI
    XOR AH, AH
    CMP AL, 0
    JLE viz_s2_inactive

    INC viz_active_cnt
    SHR AL, 1
    ADD AX, 16
    CMP AX, 63
    JBE viz_s2_draw
    MOV AX, 63
    JMP SHORT viz_s2_draw

viz_s2_inactive:
    MOV AX, COL_SLATE

viz_s2_draw:
    MOV BP, AX
    PUSH CX
    MOV AX, vga_cur_x
    MOV BX, vga_cur_y
    MOV CX, 11
    MOV DX, 11
    CALL VgaFillRect
    POP CX

    ADD vga_cur_x, 12
    LOOP viz_s2_col

    ADD vga_cur_y, 12
    DEC DI
    JNZ viz_s2_row

    ; Active neuron counter at Row 21, Col 9
    LEA SI, msg_viz_act_hid
    MOV DH, 21
    MOV DL, 9
    MOV BL, 63
    CALL VgaDrawTextAt

    MOV AX, viz_active_cnt
    MOV BL, COL_CYAN
    CALL VgaPrintNum16

    LEA SI, msg_viz_of100
    MOV BL, 63
    CALL VgaDrawTextCur

    LEA SI, msg_viz_nav
    MOV DH, 23
    MOV DL, 3
    MOV BL, COL_CYAN
    CALL VgaDrawTextAt

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VizStage2 ENDP


; ---------------------------------------------------------
; VizStage3: Output Logits (0-9) Horizontal Bar Chart
; ---------------------------------------------------------
VizStage3 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    XOR AL, AL
    CALL VgaClearScreen

    LEA SI, msg_viz_s3_hdr
    MOV DH, 1
    MOV DL, 5
    MOV BL, COL_YELLOW
    CALL VgaDrawTextAt

    ; Pass 1: find maximum positive 32-bit logit across classes 0..9
    MOV viz_max_lo, 0
    MOV viz_max_hi, 0
    XOR SI, SI

viz_s3_max_loop:
    MOV AX, scores_lo[SI]
    MOV DX, scores_hi[SI]
    CMP DX, 0
    JL  viz_s3_max_next
    CMP DX, viz_max_hi
    JL  viz_s3_max_next
    JG  viz_s3_max_take
    CMP AX, viz_max_lo
    JBE viz_s3_max_next

viz_s3_max_take:
    MOV viz_max_lo, AX
    MOV viz_max_hi, DX

viz_s3_max_next:
    ADD SI, 2
    CMP SI, NUM_CLASSES * 2
    JB  viz_s3_max_loop

    ; Scale max down so viz_max_lo <= 360 (prevents 16-bit MUL overflow on * 180)
    MOV viz_shift_cnt, 0

viz_s3_shift_max:
    CMP viz_max_hi, 0
    JA  viz_s3_do_shift
    CMP viz_max_lo, 360
    JBE viz_s3_bars_start

viz_s3_do_shift:
    SHR viz_max_hi, 1
    RCR viz_max_lo, 1
    INC viz_shift_cnt
    JMP SHORT viz_s3_shift_max

viz_s3_bars_start:
    XOR DI, DI                  ; Digit 0..9

viz_s3_bar_row:
    ; Digit label at Row (4 + DI), Col 2
    MOV DX, DI
    MOV DH, DL
    ADD DH, 4
    MOV DL, 2
    CALL VgaSetCursor

    MOV BL, 63
    CMP DI, pred_class
    JNE viz_s3_lbl_col_ok
    MOV BL, COL_GREEN
viz_s3_lbl_col_ok:
    MOV AX, DI
    ADD AL, '0'
    CALL VgaPrintChar

    ; Compute bar width & color for digit DI
    MOV SI, DI
    SHL SI, 1
    MOV AX, scores_lo[SI]
    MOV DX, scores_hi[SI]

    CMP DX, 0
    JL  viz_s3_nonpos
    JNE viz_s3_pos
    OR  AX, AX
    JNZ viz_s3_pos

viz_s3_nonpos:
    MOV CX, 2
    MOV BP, COL_SLATE
    JMP SHORT viz_s3_draw_bar

viz_s3_pos:
    MOV CX, viz_shift_cnt
    JCXZ viz_s3_scale_bar
viz_s3_shr_val:
    SHR DX, 1
    RCR AX, 1
    LOOP viz_s3_shr_val

viz_s3_scale_bar:
    CMP viz_max_lo, 0
    JE  viz_s3_min_bar
    MOV CX, 180
    MUL CX
    DIV viz_max_lo
    CMP AX, 2
    JAE viz_s3_w_min_ok
viz_s3_min_bar:
    MOV AX, 2
viz_s3_w_min_ok:
    CMP AX, 180
    JBE viz_s3_w_ok
    MOV AX, 180
viz_s3_w_ok:
    MOV CX, AX
    MOV BP, COL_CYAN
    CMP DI, pred_class
    JNE viz_s3_draw_bar
    MOV BP, COL_GREEN

viz_s3_draw_bar:
    ; Bar at x=30, y=(4+DI)*8 + 1, w=CX, h=6
    MOV AX, DI
    ADD AX, 4
    SHL AX, 1
    SHL AX, 1
    SHL AX, 1
    INC AX
    MOV BX, AX
    MOV AX, 30
    MOV DX, 6
    CALL VgaFillRect

    ; Exact 32-bit logit at Row (4 + DI), Col 28
    MOV DX, DI
    MOV DH, DL
    ADD DH, 4
    MOV DL, 28
    CALL VgaSetCursor

    MOV AX, scores_lo[SI]
    MOV DX, scores_hi[SI]
    MOV BL, COL_LIGHT
    CMP DI, pred_class
    JNE viz_s3_num_col_ok
    MOV BL, COL_GREEN
viz_s3_num_col_ok:
    CALL VgaPrintNum32

    INC DI
    CMP DI, NUM_CLASSES
    JAE viz_s3_bars_done
    JMP viz_s3_bar_row

viz_s3_bars_done:

    ; Summary line at Row 16, Col 4: PREDICTED: X (SCORE: NNN)
    LEA SI, msg_viz_pred_short
    MOV DH, 16
    MOV DL, 4
    MOV BL, 63
    CALL VgaDrawTextAt

    MOV AX, pred_class
    ADD AL, '0'
    MOV BL, COL_GREEN
    CALL VgaPrintChar

    LEA SI, msg_viz_score_par
    MOV BL, 63
    CALL VgaDrawTextCur

    MOV AX, score_lo
    MOV DX, score_hi
    MOV BL, COL_YELLOW
    CALL VgaPrintNum32

    LEA SI, msg_viz_close_par
    MOV BL, 63
    CALL VgaDrawTextCur

    ; Footer at Row 23, Col 3
    LEA SI, msg_viz_ret_menu
    CMP viz_return_mode, 0
    JE  viz_s3_footer_ok
    LEA SI, msg_viz_ret_draw
viz_s3_footer_ok:
    MOV DH, 23
    MOV DL, 3
    MOV BL, COL_CYAN
    CALL VgaDrawTextAt

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VizStage3 ENDP


; ---------------------------------------------------------
; VisualizeCurrentForward: Interactive 3-stage viewer
;   Forward: Space / Enter / any non-back key
;   Back:    'b' / 'B' / Backspace / Left Arrow
;   Exit:    ESC (1BH)
; Preserves: AX
; ---------------------------------------------------------
VisualizeCurrentForward PROC

    PUSH AX

    MOV viz_stage, 0

viz_vcf_loop:
    CMP viz_stage, 0
    JNE viz_vcf_chk1
    CALL VizStage1
    JMP SHORT viz_vcf_wait

viz_vcf_chk1:
    CMP viz_stage, 1
    JNE viz_vcf_do2
    CALL VizStage2
    JMP SHORT viz_vcf_wait

viz_vcf_do2:
    CALL VizStage3

viz_vcf_wait:
    XOR AH, AH
    INT 16H

    CMP AL, 1BH
    JE  viz_vcf_done

    CMP AL, 'b'
    JE  viz_vcf_back
    CMP AL, 'B'
    JE  viz_vcf_back
    CMP AL, 08H
    JE  viz_vcf_back
    CMP AL, 0
    JNE viz_vcf_next
    CMP AH, 4BH                 ; Left arrow extended scan code
    JE  viz_vcf_back

viz_vcf_next:
    CMP viz_stage, 2
    JAE viz_vcf_done
    INC viz_stage
    JMP SHORT viz_vcf_loop

viz_vcf_back:
    CMP viz_stage, 0
    JE  viz_vcf_wait
    DEC viz_stage
    JMP SHORT viz_vcf_loop

viz_vcf_done:
    POP AX
    RET

VisualizeCurrentForward ENDP
