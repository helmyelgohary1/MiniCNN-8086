; =========================================================
; DISPLAY.INC - Console Output Helpers
; =========================================================

PrintNumber PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    TEST AX, AX
    JNS positive_number

    PUSH AX
    MOV DL, '-'
    MOV AH, 02H
    INT 21H
    POP AX
    NEG AX

positive_number:
    XOR CX, CX
    MOV BX, 10

convert_digit:
    XOR DX, DX
    DIV BX

    PUSH DX
    INC CX

    CMP AX, 0
    JNE convert_digit

print_digit:
    POP DX
    ADD DL, '0'

    MOV AH, 02H
    INT 21H

    LOOP print_digit

    POP DX
    POP CX
    POP BX
    POP AX
    RET

PrintNumber ENDP


; ---------------------------------------------------------
; PrintNumber32: Print signed 32-bit integer in DX:AX
; Inputs:  DX:AX = 32-bit signed integer (high:low)
; Preserves: AX, BX, CX, DX, SI
; ---------------------------------------------------------
PrintNumber32 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    TEST DX, DX
    JNS p32_positive

    PUSH AX
    PUSH DX
    MOV DL, '-'
    MOV AH, 02H
    INT 21H
    POP DX
    POP AX

    NEG AX
    ADC DX, 0
    NEG DX

p32_positive:
    XOR CX, CX
    MOV BX, 10

p32_div_loop:
    MOV SI, AX
    MOV AX, DX
    XOR DX, DX
    DIV BX
    XCHG AX, SI
    DIV BX
    PUSH DX
    INC CX
    MOV DX, SI

    PUSH AX
    OR  AX, DX
    POP AX
    JNE p32_div_loop

p32_print_loop:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP p32_print_loop

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

PrintNumber32 ENDP


PrintString PROC

    PUSH AX

    MOV AH, 09H
    INT 21H

    POP AX
    RET

PrintString ENDP


PrintNewLine PROC

    PUSH AX
    PUSH DX

    MOV DL, 13
    MOV AH, 02H
    INT 21H

    MOV DL, 10
    MOV AH, 02H
    INT 21H

    POP DX
    POP AX
    RET

PrintNewLine ENDP


; ---------------------------------------------------------
; PrintClass: Print decimal digit character '0'..'9'
; Inputs: AX = class label (0..9)
; ---------------------------------------------------------
PrintClass PROC

    PUSH AX
    PUSH DX

    ADD AL, '0'
    MOV DL, AL
    MOV AH, 02H
    INT 21H

    POP DX
    POP AX
    RET

PrintClass ENDP


; ---------------------------------------------------------
; PrintAccuracy: Print integer percentage (AX * 100 / BX) + '%'
; Inputs: AX = correct count, BX = total count
; ---------------------------------------------------------
PrintAccuracy PROC

    PUSH AX
    PUSH DX

    MOV DX, 100
    MUL DX
    DIV BX
    CALL PrintNumber

    LEA DX, msg_percent
    CALL PrintString

    POP DX
    POP AX
    RET

PrintAccuracy ENDP


; ---------------------------------------------------------
; PrintConfusionMatrix: Print compact 10x10 confusion matrix
; ---------------------------------------------------------
PrintConfusionMatrix PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    LEA DX, msg_cm_hdr
    CALL PrintString

    LEA SI, cm_matrix
    XOR BX, BX                  ; BX = actual digit (0..9)

pcm_row_loop:
    LEA DX, msg_cm_act
    CALL PrintString
    MOV AX, BX
    CALL PrintClass
    LEA DX, msg_cm_colon
    CALL PrintString

    MOV CX, NUM_CLASSES

pcm_col_loop:
    MOV AX, [SI]
    ADD SI, 2

    MOV DX, 3
    CMP AX, 10
    JB  pcm_pad
    DEC DX
    CMP AX, 100
    JB  pcm_pad
    DEC DX

pcm_pad:
    PUSH CX
    PUSH AX
    MOV CX, DX
    MOV AH, 02H
    MOV DL, ' '
pcm_sp_loop:
    INT 21H
    LOOP pcm_sp_loop
    POP AX
    POP CX

    CALL PrintNumber
    LOOP pcm_col_loop

    CALL PrintNewLine
    INC BX
    CMP BX, NUM_CLASSES
    JB  pcm_row_loop

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

PrintConfusionMatrix ENDP
