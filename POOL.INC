; =========================================================
; POOL.INC - 2x2 Average Pool + 4-Bit Quantization
; =========================================================
; Downsamples raw_image (28x28 unsigned bytes) into
; pooled_in[0..195] (14x14 bytes in 0..15 via sum >> 6)
; and appends constant bias unit pooled_in[196] = 16.
; Preserves: AX, BX, CX, DX, SI, DI
; =========================================================

AvgPool28to14 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    LEA SI, raw_image
    LEA DI, pooled_in
    MOV CL, 6
    XOR BH, BH
    MOV DH, POOL_DIM            ; 14 output rows

ap_row_loop:
    MOV DL, POOL_DIM            ; 14 output columns

ap_col_loop:
    XOR AH, AH
    MOV AL, [SI]
    MOV BL, [SI + 1]
    ADD AX, BX
    MOV BL, [SI + RAW_SIZE]
    ADD AX, BX
    MOV BL, [SI + RAW_SIZE + 1]
    ADD AX, BX

    SHR AX, CL                  ; sum (0..1020) >> 6 -> 0..15
    MOV [DI], AL
    INC DI
    ADD SI, 2

    DEC DL
    JNZ ap_col_loop

    ADD SI, RAW_SIZE            ; Skip odd row of 2x2 block
    DEC DH
    JNZ ap_row_loop

    MOV BYTE PTR [DI], 16       ; Append bias input = 16 (1.0)

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

AvgPool28to14 ENDP
