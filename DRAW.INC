; =========================================================
; DRAW.INC - Interactive Mouse Drawing Canvas (Mode 13h)
; =========================================================
; Allows freehand digit drawing on a 28x28 canvas (6x6 scale)
; using DOS mouse driver INT 33h, with:
;   - Thick 3x3 soft MNIST brush + segment interpolation
;   - Right-click erase & 20x20 MNIST bounding guide
;   - Automatic bounding-box centering (CenterRawImage)
;   - Live prediction, [C] clear, [V] layer visualizer, [ESC] exit
;
; Critical Mode 13h rules enforced:
;   - INT 33h AX=0003h returns CX in 0..639 -> always SHR CX, 1
;   - Hide cursor (AX=0002h) before any 0A000h write, show (AX=0001h) after
;   - Re-reset mouse driver after entering Mode 13h so cursor renders cleanly
; =========================================================

; ---------------------------------------------------------
; DrawMouseHide / DrawMouseShow: Safe INT 33h cursor toggles
; Preserves: all registers
; ---------------------------------------------------------
DrawMouseHide PROC

    PUSH AX
    MOV AX, 0002H
    INT 33H
    POP AX
    RET

DrawMouseHide ENDP


DrawMouseShow PROC

    PUSH AX
    MOV AX, 0001H
    INT 33H
    POP AX
    RET

DrawMouseShow ENDP


; ---------------------------------------------------------
; DrawWaitRelease: Debounce until left mouse button is released
; Preserves: AX, BX, CX, DX
; ---------------------------------------------------------
DrawWaitRelease PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

draw_wr_loop:
    MOV AX, 0003H
    INT 33H
    TEST BX, 1
    JNZ draw_wr_loop

    POP DX
    POP CX
    POP BX
    POP AX
    RET

DrawWaitRelease ENDP


; ---------------------------------------------------------
; DrawGuideSpan: Draw COL_GUIDE pixels onto empty (0) VGA pixels
; Inputs:
;   AX = x, BX = y, CX = pixel count, DX = step (1 for H, 320 for V)
; Preserves: AX, BX, CX, DX, DI, ES
; ---------------------------------------------------------
DrawGuideSpan PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI
    PUSH ES

    MOV DI, BX
    PUSH CX
    MOV CL, 6
    SHL DI, CL
    POP CX
    MOV BH, BL
    XOR BL, BL
    ADD DI, BX
    ADD DI, AX

    MOV AX, VGA_SEG
    MOV ES, AX

draw_gs_loop:
    CMP BYTE PTR ES:[DI], 0
    JNE draw_gs_skip
    MOV BYTE PTR ES:[DI], COL_GUIDE

draw_gs_skip:
    ADD DI, DX
    LOOP draw_gs_loop

    POP ES
    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

DrawGuideSpan ENDP


; ---------------------------------------------------------
; DrawGuideOverlay: Draw subtle 20x20 MNIST bounding corners
;                   along (40,40)-(159,159) over blank pixels
; Preserves: AX, BX, CX, DX
; ---------------------------------------------------------
DrawGuideOverlay PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    ; Top-left corner (40, 40)
    MOV AX, 40
    MOV BX, 40
    MOV CX, 18
    MOV DX, 1
    CALL DrawGuideSpan
    MOV DX, VGA_WIDTH
    CALL DrawGuideSpan

    ; Top-right corner (159, 40)
    MOV AX, 142
    MOV BX, 40
    MOV CX, 18
    MOV DX, 1
    CALL DrawGuideSpan
    MOV AX, 159
    MOV DX, VGA_WIDTH
    CALL DrawGuideSpan

    ; Bottom-left corner (40, 159)
    MOV AX, 40
    MOV BX, 159
    MOV CX, 18
    MOV DX, 1
    CALL DrawGuideSpan
    MOV BX, 142
    MOV DX, VGA_WIDTH
    CALL DrawGuideSpan

    ; Bottom-right corner (159, 159)
    MOV AX, 142
    MOV BX, 159
    MOV CX, 18
    MOV DX, 1
    CALL DrawGuideSpan
    MOV AX, 159
    MOV BX, 142
    MOV DX, VGA_WIDTH
    CALL DrawGuideSpan

    ; Subtle mid-edge center ticks
    MOV AX, 96
    MOV BX, 40
    MOV CX, 8
    MOV DX, 1
    CALL DrawGuideSpan
    MOV BX, 159
    CALL DrawGuideSpan

    MOV AX, 40
    MOV BX, 96
    MOV DX, VGA_WIDTH
    CALL DrawGuideSpan
    MOV AX, 159
    CALL DrawGuideSpan

    POP DX
    POP CX
    POP BX
    POP AX
    RET

DrawGuideOverlay ENDP


; ---------------------------------------------------------
; DrawBrushAt: Apply 3x3 soft brush (or 3x3 erase) at (row, col)
;              and redraw only the affected 3x3 screen cells.
; Inputs:
;   AL = row (0..27), AH = col (0..27), BL = mode (1=draw, 2=erase)
; Note: Caller must keep mouse cursor hidden during call.
; Preserves: AX, BX, CX, DX, SI, DI, BP
; ---------------------------------------------------------
DrawBrushAt PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    MOV CX, AX
    XCHG CH, CL                 ; CH = target row, CL = target col
    XOR SI, SI                  ; Kernel index 0..8
    MOV DI, -1                  ; dr = -1..+1

draw_ba_row:
    MOV AL, CH
    CBW
    ADD AX, DI                  ; AX = rr
    CMP AX, 0
    JL  draw_ba_row_oob
    CMP AX, RAW_SIZE
    JL  draw_ba_row_ok
draw_ba_row_oob:
    JMP draw_ba_skip_row
draw_ba_row_ok:

    PUSH AX                     ; Stack: [rr]
    MOV BP, -1                  ; dc = -1..+1

draw_ba_col:
    POP AX
    PUSH AX                     ; AX = rr, Stack: [rr]
    MOV DX, AX                  ; DX = rr
    MOV AL, CL
    CBW
    ADD AX, BP                  ; AX = cc
    CMP AX, 0
    JL  draw_ba_skip_col
    CMP AX, RAW_SIZE
    JGE draw_ba_skip_col

    PUSH BX                     ; Stack: [rr, BX(mode)]
    PUSH CX                     ; Stack: [rr, BX, CX(row/col)]
    PUSH DX                     ; Stack: [rr, BX, CX, rr]
    PUSH AX                     ; Stack: [rr, BX, CX, rr, cc]

    MOV AX, DX                  ; AX = rr
    MOV CL, RAW_SIZE
    MUL CL                      ; AX = rr * 28
    POP CX                      ; CX = cc, Stack: [rr, BX, CX, rr]
    ADD AX, CX                  ; AX = rr * 28 + cc

    PUSH DI                     ; Save dr
    MOV DI, AX
    CMP BL, 2
    JE  draw_ba_erase_pix

    MOV AL, draw_brush_vals[SI]
    CMP raw_image[DI], AL
    JAE draw_ba_keep_val
    MOV raw_image[DI], AL

draw_ba_keep_val:
    MOV AL, raw_image[DI]
    XOR AH, AH
    SHR AL, 1
    SHR AL, 1
    JMP SHORT draw_ba_paint

draw_ba_erase_pix:
    MOV raw_image[DI], 0
    XOR AX, AX

draw_ba_paint:
    POP DI                      ; Restore dr
    POP DX                      ; DX = rr, Stack: [rr, BX, CX]
    PUSH BP                     ; Stack: [rr, BX, CX, dc]
    MOV BP, AX                  ; BP = palette color (0..63)

    ; Screen X = DRAW_X0 + cc * 6
    MOV AX, CX
    MOV CL, DRAW_SCALE
    MUL CL
    ADD AX, DRAW_X0
    PUSH AX                     ; Stack: [rr, BX, CX, dc, screen_x]

    ; Screen Y = DRAW_Y0 + rr * 6
    MOV AX, DX
    MUL CL
    ADD AX, DRAW_Y0
    MOV BX, AX                  ; BX = screen_y
    POP AX                      ; AX = screen_x

    MOV CX, DRAW_SCALE
    MOV DX, DRAW_SCALE
    CALL VgaFillRect

    POP BP                      ; Restore dc
    POP CX                      ; Restore CH=row, CL=col
    POP BX                      ; Restore BL=mode

draw_ba_skip_col:
    INC SI
    INC BP
    CMP BP, 1
    JLE draw_ba_col
    POP AX                      ; Consume [rr]
    JMP SHORT draw_ba_next_row

draw_ba_skip_row:
    ADD SI, 3

draw_ba_next_row:
    INC DI
    CMP DI, 1
    JG  draw_ba_end
    JMP draw_ba_row
draw_ba_end:

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

DrawBrushAt ENDP


; ---------------------------------------------------------
; DrawStrokeSegment: Smoothly connect previous cell to (row, col)
; Inputs:
;   AL = target row (0..27), AH = target col (0..27), BL = mode (1/2)
; Preserves: AX, BX, CX, DX, SI, DI
; ---------------------------------------------------------
DrawStrokeSegment PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    ; Save target_r in SI, target_c in DI
    PUSH AX
    XOR AH, AH
    MOV SI, AX
    POP AX
    MOV AL, AH
    XOR AH, AH
    MOV DI, AX

    CMP draw_stroke_act, 0
    JNE draw_ss_chk_btn
    JMP draw_ss_single
draw_ss_chk_btn:
    CMP draw_stroke_btn, BL
    JE  draw_ss_chk_same
    JMP draw_ss_single
draw_ss_chk_same:

    CMP SI, draw_last_r
    JNE draw_ss_moved
    CMP DI, draw_last_c
    JNE draw_ss_moved
    JMP draw_ss_done

draw_ss_moved:
    MOV AX, SI
    SUB AX, draw_last_r
    MOV draw_delta_r, AX
    CMP AX, 0
    JGE draw_ss_abs_r_ok
    NEG AX
draw_ss_abs_r_ok:
    MOV CX, AX                  ; CX = |delta_r|

    MOV AX, DI
    SUB AX, draw_last_c
    MOV draw_delta_c, AX
    CMP AX, 0
    JGE draw_ss_abs_c_ok
    NEG AX
draw_ss_abs_c_ok:
    CMP AX, CX
    JBE draw_ss_steps_ok
    MOV CX, AX                  ; CX = max(|delta_r|, |delta_c|)

draw_ss_steps_ok:
    CMP CX, 1
    JA  draw_ss_do_interp
    JMP draw_ss_single
draw_ss_do_interp:

    CALL DrawMouseHide
    MOV draw_step_cnt, CX
    MOV AX, draw_last_r
    MOV draw_start_r, AX
    MOV AX, draw_last_c
    MOV draw_start_c, AX
    MOV draw_step_i, 1

draw_ss_interp_loop:
    MOV AX, draw_delta_r
    IMUL draw_step_i
    IDIV draw_step_cnt
    ADD AX, draw_start_r
    MOV DL, AL                  ; DL = r_i

    MOV AX, draw_delta_c
    IMUL draw_step_i
    IDIV draw_step_cnt
    ADD AX, draw_start_c
    MOV DH, AL                  ; DH = c_i

    MOV AX, DX                  ; AL = r_i, AH = c_i
    CALL DrawBrushAt

    INC draw_step_i
    MOV AX, draw_step_i
    CMP AX, draw_step_cnt
    JBE draw_ss_interp_loop
    JMP SHORT draw_ss_finish

draw_ss_single:
    CALL DrawMouseHide
    MOV AX, SI
    MOV DX, DI
    MOV AH, DL                  ; AL = target_r, AH = target_c
    CALL DrawBrushAt

draw_ss_finish:
    CALL DrawGuideOverlay
    CALL DrawMouseShow
    MOV draw_last_r, SI
    MOV draw_last_c, DI
    MOV draw_stroke_act, 1
    MOV draw_stroke_btn, BL

draw_ss_done:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

DrawStrokeSegment ENDP


; ---------------------------------------------------------
; CenterRawImage: Aspect-preserving scale & center of drawn
;                 bounding box into a 20x20 box inside raw_image
;                 (28x28) using scratch buffer draw_tmp.
; Outputs:
;   CF = 1 if canvas is completely empty (all zeros)
;   CF = 0 if raw_image is non-empty (scaled & centered in-place)
; Preserves: AX, BX, CX, DX, SI, DI, BP, ES
; ---------------------------------------------------------
CenterRawImage PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP
    PUSH ES

    MOV draw_min_r, RAW_SIZE
    MOV draw_max_r, 0
    MOV draw_min_c, RAW_SIZE
    MOV draw_max_c, 0
    XOR BP, BP                  ; found = 0

    LEA SI, raw_image
    XOR BX, BX                  ; BX = row (0..27)

ctr_scan_row:
    XOR DX, DX                  ; DX = col (0..27)

ctr_scan_col:
    MOV AL, [SI]
    INC SI
    CMP AL, 0
    JE  ctr_scan_next

    MOV BP, 1
    CMP BX, draw_min_r
    JAE ctr_chk_max_r
    MOV draw_min_r, BX
ctr_chk_max_r:
    CMP BX, draw_max_r
    JBE ctr_chk_min_c
    MOV draw_max_r, BX
ctr_chk_min_c:
    CMP DX, draw_min_c
    JAE ctr_chk_max_c
    MOV draw_min_c, DX
ctr_chk_max_c:
    CMP DX, draw_max_c
    JBE ctr_scan_next
    MOV draw_max_c, DX

ctr_scan_next:
    INC DX
    CMP DX, RAW_SIZE
    JB  ctr_scan_col

    INC BX
    CMP BX, RAW_SIZE
    JB  ctr_scan_row

    CMP BP, 0
    JNE ctr_non_empty
    STC
    JMP ctr_done

ctr_non_empty:
    ; src_h = max_r - min_r + 1, src_w = max_c - min_c + 1
    MOV AX, draw_max_r
    SUB AX, draw_min_r
    INC AX
    MOV draw_src_h, AX

    MOV BX, draw_max_c
    SUB BX, draw_min_c
    INC BX
    MOV draw_src_w, BX

    ; M = max(src_h, src_w) in BX
    CMP AX, BX
    JBE ctr_m_ok
    MOV BX, AX
ctr_m_ok:
    MOV BP, BX
    SHR BP, 1                   ; BP = M / 2 for rounding

    ; new_h = clamp((src_h * 20 + M/2) / M, 1, 20)
    MOV AX, draw_src_h
    MOV CX, 20
    MUL CX
    ADD AX, BP
    DIV BX
    CMP AX, 1
    JAE ctr_nh_min
    MOV AX, 1
ctr_nh_min:
    CMP AX, 20
    JBE ctr_nh_ok
    MOV AX, 20
ctr_nh_ok:
    MOV draw_new_h, AX

    ; new_w = clamp((src_w * 20 + M/2) / M, 1, 20)
    MOV AX, draw_src_w
    MOV CX, 20
    MUL CX
    ADD AX, BP
    DIV BX
    CMP AX, 1
    JAE ctr_nw_min
    MOV AX, 1
ctr_nw_min:
    CMP AX, 20
    JBE ctr_nw_ok
    MOV AX, 20
ctr_nw_ok:
    MOV draw_new_w, AX

    ; dst_r0 = (28 - new_h) / 2, dst_c0 = (28 - new_w) / 2
    MOV AX, RAW_SIZE
    SUB AX, draw_new_h
    SHR AX, 1
    MOV draw_dst_r0, AX

    MOV AX, RAW_SIZE
    SUB AX, draw_new_w
    SHR AX, 1
    MOV draw_dst_c0, AX

    ; Clear draw_tmp (784 bytes = 392 words)
    PUSH DS
    POP ES
    LEA DI, draw_tmp
    XOR AX, AX
    MOV CX, RAW_ELEMS / 2
    CLD
    REP STOSW

    ; Resample bounding box into centered 20x20 box inside draw_tmp
    XOR BX, BX                  ; dr = 0..new_h-1

ctr_res_row:
    ; sr = min_r + (dr * src_h) / new_h
    MOV AX, BX
    MUL draw_src_h
    DIV draw_new_h
    ADD AX, draw_min_r
    MOV DX, RAW_SIZE
    MUL DX
    MOV SI, AX                  ; SI = sr * 28

    ; dst_row_off = (dst_r0 + dr) * 28
    MOV AX, draw_dst_r0
    ADD AX, BX
    MOV DX, RAW_SIZE
    MUL DX
    MOV DI, AX
    ADD DI, draw_dst_c0         ; DI = dst_row_off + dst_c0

    XOR CX, CX                  ; dc = 0..new_w-1

ctr_res_col:
    MOV AX, CX
    MUL draw_src_w
    DIV draw_new_w
    ADD AX, draw_min_c          ; AX = sc
    PUSH BX
    MOV BX, SI
    ADD BX, AX
    MOV AL, raw_image[BX]
    CMP AL, 180
    JB  ctr_pix_ok
    MOV AL, 255
ctr_pix_ok:
    MOV BX, DI
    ADD BX, CX
    MOV draw_tmp[BX], AL
    POP BX

    INC CX
    CMP CX, draw_new_w
    JB  ctr_res_col

    INC BX
    CMP BX, draw_new_h
    JB  ctr_res_row

    ; Copy draw_tmp back into raw_image (ES already = DS)
    LEA SI, draw_tmp
    LEA DI, raw_image
    MOV CX, RAW_ELEMS / 2
    CLD
    REP MOVSW
    CLC

ctr_done:
    POP ES
    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

CenterRawImage ENDP


; ---------------------------------------------------------
; DrawButton: Render one right-panel button at x=200, w=108, h=20
; Inputs:
;   BX = y, BP = border color, SI = text ptr, DH = text row
; Preserves: AX, BX, CX, DX, SI, BP
; ---------------------------------------------------------
DrawButton PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH BP

    ; Fill button interior in dark blue (preserve DH = text row)
    PUSH BX
    PUSH DX
    PUSH BP
    MOV AX, 201
    INC BX
    MOV CX, 106
    MOV DX, 18
    MOV BP, COL_DARK_BLUE
    CALL VgaFillRect
    POP BP
    POP DX
    POP BX

    ; Draw colored 1px border (preserve DH = text row)
    PUSH DX
    MOV AX, 200
    MOV CX, 108
    MOV DX, 20
    CALL VgaDrawBorder
    POP DX

    ; Draw button label at (DH, Col 26) in bright white
    MOV DL, 26
    MOV BL, 63
    CALL VgaDrawTextAt

    POP BP
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

DrawButton ENDP


; ---------------------------------------------------------
; DrawUpdateResultBox: Clear result box interior and draw
;                      PRED / SCORE or DRAW FIRST!
; Preserves: AX, BX, CX, DX, SI, BP
; ---------------------------------------------------------
DrawUpdateResultBox PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH BP

    ; Clear box interior to prevent Mode 13h transparent glyph overlap
    MOV AX, 202
    MOV BX, 142
    MOV CX, 110
    MOV DX, 42
    XOR BP, BP
    CALL VgaFillRect

    CMP draw_empty_flag, 0
    JE  draw_urb_check_pred

    LEA SI, msg_draw_empty
    MOV DH, 19
    MOV DL, 26
    MOV BL, COL_RED
    CALL VgaDrawTextAt

    LEA SI, msg_draw_score
    MOV DH, 21
    MOV DL, 26
    MOV BL, 63
    CALL VgaDrawTextAt
    LEA SI, msg_draw_dash
    MOV BL, COL_LIGHT
    CALL VgaDrawTextCur
    JMP SHORT draw_urb_done

draw_urb_check_pred:
    LEA SI, msg_draw_pred
    MOV DH, 19
    MOV DL, 26
    MOV BL, 63
    CALL VgaDrawTextAt

    CMP draw_has_pred, 0
    JNE draw_urb_show_vals

    LEA SI, msg_draw_dash
    MOV BL, COL_LIGHT
    CALL VgaDrawTextCur

    LEA SI, msg_draw_score
    MOV DH, 21
    MOV DL, 26
    MOV BL, 63
    CALL VgaDrawTextAt
    LEA SI, msg_draw_dash
    MOV BL, COL_LIGHT
    CALL VgaDrawTextCur
    JMP SHORT draw_urb_done

draw_urb_show_vals:
    MOV AX, draw_pred_digit
    ADD AL, '0'
    MOV BL, COL_GREEN
    CALL VgaPrintChar

    LEA SI, msg_draw_score
    MOV DH, 21
    MOV DL, 26
    MOV BL, 63
    CALL VgaDrawTextAt

    MOV AX, score_lo
    MOV DX, score_hi
    MOV BL, COL_YELLOW
    CALL VgaPrintNum32

draw_urb_done:
    POP BP
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

DrawUpdateResultBox ENDP


; ---------------------------------------------------------
; DrawRefreshCanvas: Redraw full 28x28 canvas + guide overlay
; Note: Caller manages mouse hide/show.
; Preserves: AX, BX, CX, DX, SI
; ---------------------------------------------------------
DrawRefreshCanvas PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    LEA SI, raw_image
    MOV AX, DRAW_X0
    MOV BX, DRAW_Y0
    MOV CX, RAW_SIZE
    MOV DX, DRAW_SCALE
    CALL VgaDrawByteGrid
    CALL DrawGuideOverlay

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

DrawRefreshCanvas ENDP


; ---------------------------------------------------------
; DrawRenderScreen: Render entire drawing screen UI
; Note: Caller manages mouse hide/show.
; Preserves: AX, BX, CX, DX, SI, BP
; ---------------------------------------------------------
DrawRenderScreen PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH BP

    XOR AL, AL
    CALL VgaClearScreen

    ; Outer canvas border (15, 15, 170, 170)
    MOV AX, 15
    MOV BX, 15
    MOV CX, 170
    MOV DX, 170
    MOV BP, COL_CYAN
    CALL VgaDrawBorder

    CALL DrawRefreshCanvas

    ; Panel Title
    LEA SI, msg_draw_title
    MOV DH, 2
    MOV DL, 25
    MOV BL, COL_YELLOW
    CALL VgaDrawTextAt

    ; Control Buttons
    MOV BX, 32
    MOV BP, COL_GREEN
    LEA SI, msg_draw_btn_p
    MOV DH, 5
    CALL DrawButton

    MOV BX, 58
    MOV BP, COL_YELLOW
    LEA SI, msg_draw_btn_c
    MOV DH, 8
    CALL DrawButton

    MOV BX, 84
    MOV BP, COL_CYAN
    LEA SI, msg_draw_btn_v
    MOV DH, 11
    CALL DrawButton

    MOV BX, 110
    MOV BP, COL_RED
    LEA SI, msg_draw_btn_e
    MOV DH, 14
    CALL DrawButton

    ; Result Box Border
    MOV AX, 200
    MOV BX, 140
    MOV CX, 114
    MOV DX, 46
    MOV BP, COL_LIGHT
    CALL VgaDrawBorder
    CALL DrawUpdateResultBox

    ; Bottom Hint
    LEA SI, msg_draw_hint
    MOV DH, 24
    MOV DL, 5
    MOV BL, COL_LIGHT
    CALL VgaDrawTextAt

    POP BP
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

DrawRenderScreen ENDP


; ---------------------------------------------------------
; DrawClearRawBuffer: Zero all 784 bytes of raw_image
; Preserves: AX, CX, DI, ES
; ---------------------------------------------------------
DrawClearRawBuffer PROC

    PUSH AX
    PUSH CX
    PUSH DI
    PUSH ES

    PUSH DS
    POP ES
    LEA DI, raw_image
    XOR AX, AX
    MOV CX, RAW_ELEMS / 2
    CLD
    REP STOSW

    POP ES
    POP DI
    POP CX
    POP AX
    RET

DrawClearRawBuffer ENDP


; ---------------------------------------------------------
; DrawDoPredict: Center digit, refresh canvas, run inference, show result
; ---------------------------------------------------------
DrawDoPredict PROC

    PUSH AX

    CALL CenterRawImage
    JNC draw_dp_ok

    MOV draw_empty_flag, 1
    MOV draw_has_pred, 0
    CALL DrawMouseHide
    CALL DrawUpdateResultBox
    CALL DrawMouseShow
    JMP SHORT draw_dp_done

draw_dp_ok:
    MOV draw_empty_flag, 0
    CALL ForwardPass
    MOV draw_pred_digit, AX
    MOV draw_has_pred, 1

    CALL DrawMouseHide
    CALL DrawRefreshCanvas
    CALL DrawUpdateResultBox
    CALL DrawMouseShow

draw_dp_done:
    POP AX
    RET

DrawDoPredict ENDP


; ---------------------------------------------------------
; DrawDoClear: Reset canvas, guide overlay, and result box
; ---------------------------------------------------------
DrawDoClear PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH BP

    CALL DrawClearRawBuffer
    MOV draw_has_pred, 0
    MOV draw_empty_flag, 0
    MOV draw_stroke_act, 0
    MOV draw_stroke_btn, 0

    CALL DrawMouseHide
    MOV AX, DRAW_X0
    MOV BX, DRAW_Y0
    MOV CX, DRAW_CANVAS_PX
    MOV DX, DRAW_CANVAS_PX
    XOR BP, BP
    CALL VgaFillRect
    CALL DrawGuideOverlay
    CALL DrawUpdateResultBox
    CALL DrawMouseShow

    POP BP
    POP DX
    POP CX
    POP BX
    POP AX
    RET

DrawDoClear ENDP


; ---------------------------------------------------------
; DrawDoLayers: Center digit, run inference, open 3-stage visualizer,
;               then restore interactive drawing screen
; ---------------------------------------------------------
DrawDoLayers PROC

    PUSH AX

    CALL CenterRawImage
    JNC draw_dl_ok

    MOV draw_empty_flag, 1
    MOV draw_has_pred, 0
    CALL DrawMouseHide
    CALL DrawUpdateResultBox
    CALL DrawMouseShow
    JMP SHORT draw_dl_done

draw_dl_ok:
    MOV draw_empty_flag, 0
    CALL ForwardPass
    MOV draw_pred_digit, AX
    MOV draw_has_pred, 1

    CALL DrawMouseHide
    MOV viz_return_mode, 1
    CALL VisualizeCurrentForward
    CALL DrawRenderScreen
    CALL DrawMouseShow

    ; Prevent leftover drag state after returning from visualizer
    MOV draw_stroke_act, 0
    MOV draw_stroke_btn, 0

draw_dl_done:
    POP AX
    RET

DrawDoLayers ENDP


; ---------------------------------------------------------
; DrawScreenToCell: Convert Mode 13h (mx, my) into canvas cell
; Inputs:
;   CX = mx (0..319), DX = my (0..199)
; Outputs:
;   CF = 0 if inside canvas, AL = row (0..27), AH = col (0..27)
;   CF = 1 if outside canvas
; Preserves: BX, CX, DX
; ---------------------------------------------------------
DrawScreenToCell PROC

    PUSH BX

    CMP CX, DRAW_X0
    JB  draw_stc_outside
    CMP CX, DRAW_X0 + DRAW_CANVAS_PX
    JAE draw_stc_outside
    CMP DX, DRAW_Y0
    JB  draw_stc_outside
    CMP DX, DRAW_Y0 + DRAW_CANVAS_PX
    JAE draw_stc_outside

    MOV AX, CX
    SUB AX, DRAW_X0
    MOV BL, DRAW_SCALE
    DIV BL
    MOV AH, AL                  ; AH = col (0..27)

    PUSH AX
    MOV AX, DX
    SUB AX, DRAW_Y0
    DIV BL
    MOV BL, AL                  ; BL = row (0..27)
    POP AX
    MOV AL, BL                  ; AL = row, AH = col
    CLC
    JMP SHORT draw_stc_done

draw_stc_outside:
    STC

draw_stc_done:
    POP BX
    RET

DrawScreenToCell ENDP


; ---------------------------------------------------------
; RunDrawCanvas: Main Mode 13h interactive mouse draw loop
; Preserves: AX, BX, CX, DX, SI, DI
; ---------------------------------------------------------
RunDrawCanvas PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    CALL DrawClearRawBuffer
    MOV draw_has_pred, 0
    MOV draw_empty_flag, 0
    MOV draw_stroke_act, 0
    MOV draw_stroke_btn, 0
    MOV draw_prev_lmb, 0

    CALL VgaEnterMode13

    ; Re-initialize mouse driver in Mode 13h so cursor & bounds match
    XOR AX, AX
    INT 33H
    MOV AX, 0007H
    XOR CX, CX
    MOV DX, 638
    INT 33H
    MOV AX, 0008H
    XOR CX, CX
    MOV DX, 199
    INT 33H

    CALL DrawRenderScreen
    CALL DrawMouseShow

draw_main_loop:
    ; Non-blocking keyboard check
    MOV AH, 01H
    INT 16H
    JZ  draw_poll_mouse

    XOR AH, AH
    INT 16H
    CMP AL, 1BH
    JNE draw_chk_key_p
    JMP draw_exit_clean

draw_chk_key_p:
    CMP AL, 'p'
    JE  draw_key_p
    CMP AL, 'P'
    JE  draw_key_p
    CMP AL, 'c'
    JE  draw_key_c
    CMP AL, 'C'
    JE  draw_key_c
    CMP AL, 'v'
    JE  draw_key_v
    CMP AL, 'V'
    JE  draw_key_v
    JMP SHORT draw_poll_mouse

draw_key_p:
    CALL DrawDoPredict
    JMP SHORT draw_main_loop

draw_key_c:
    CALL DrawDoClear
    JMP SHORT draw_main_loop

draw_key_v:
    CALL DrawDoLayers
    JMP SHORT draw_main_loop

draw_poll_mouse:
    MOV AX, 0003H
    INT 33H
    SHR CX, 1                   ; Mode 13h virtual X (0..639) -> screen X (0..319)

    TEST BX, 1
    JNZ draw_lmb_down
    JMP draw_lmb_up
draw_lmb_down:

    CALL DrawScreenToCell
    JC  draw_chk_buttons

    MOV draw_empty_flag, 0
    MOV BL, 1
    CALL DrawStrokeSegment
    MOV draw_prev_lmb, 1
    JMP draw_main_loop

draw_chk_buttons:
    CMP draw_prev_lmb, 0
    JNE draw_lmb_held_outside
    MOV draw_prev_lmb, 1

    ; Hit-test control buttons: x in [200..307]
    CMP CX, 200
    JB  draw_loop_tramp
    CMP CX, 308
    JAE draw_loop_tramp

    ; [P] PREDICT: y in [32..51]
    CMP DX, 32
    JB  draw_loop_tramp
    CMP DX, 52
    JAE draw_chk_btn_c
    CALL DrawDoPredict
    CALL DrawWaitRelease
    MOV draw_prev_lmb, 0
    JMP draw_main_loop

draw_chk_btn_c:
    ; [C] CLEAR: y in [58..77]
    CMP DX, 58
    JB  draw_loop_tramp
    CMP DX, 78
    JAE draw_chk_btn_v
    CALL DrawDoClear
    CALL DrawWaitRelease
    MOV draw_prev_lmb, 0
    JMP draw_main_loop

draw_chk_btn_v:
    ; [V] LAYERS: y in [84..103]
    CMP DX, 84
    JB  draw_loop_tramp
    CMP DX, 104
    JAE draw_chk_btn_e
    CALL DrawDoLayers
    CALL DrawWaitRelease
    MOV draw_prev_lmb, 0
    JMP draw_main_loop

draw_chk_btn_e:
    ; [ESC] EXIT: y in [110..129]
    CMP DX, 110
    JB  draw_loop_tramp
    CMP DX, 130
    JAE draw_loop_tramp
    CALL DrawWaitRelease

draw_exit_clean:
    CALL DrawMouseHide
    CALL VgaExitToText

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

draw_loop_tramp:
    JMP draw_main_loop

draw_lmb_held_outside:
    MOV draw_stroke_act, 0
    JMP draw_main_loop

draw_lmb_up:
    MOV draw_prev_lmb, 0

    TEST BX, 2
    JZ  draw_no_btn

    CALL DrawScreenToCell
    JC  draw_no_btn

    MOV draw_empty_flag, 0
    MOV BL, 2
    CALL DrawStrokeSegment
    JMP draw_main_loop

draw_no_btn:
    MOV draw_stroke_act, 0
    MOV draw_stroke_btn, 0
    JMP draw_main_loop

RunDrawCanvas ENDP
