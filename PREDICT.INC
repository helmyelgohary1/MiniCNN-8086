; =========================================================
; PREDICT.INC - 10-Class Argmax Classification Layer
; =========================================================
; Finds class c in 0..9 maximizing signed 32-bit scores_hi[c]:scores_lo[c].
;
; Outputs:
;   AX = winning digit (0..9)
;   pred_class, score_lo, score_hi updated for winning class
; Preserves:
;   BX, CX, DX, SI
; =========================================================

Predict PROC

    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    XOR BX, BX                  ; best_c = 0
    MOV AX, scores_lo[0]        ; best_lo
    MOV DX, scores_hi[0]        ; best_hi
    MOV SI, 2                   ; class byte-offset (2..18)

pred_loop:
    MOV CX, scores_hi[SI]
    CMP CX, DX
    JL  pred_next               ; Signed high < best_hi
    JG  pred_take               ; Signed high > best_hi

    MOV CX, scores_lo[SI]
    CMP CX, AX
    JBE pred_next               ; Unsigned low <= best_lo

pred_take:
    MOV AX, scores_lo[SI]
    MOV DX, scores_hi[SI]
    MOV BX, SI
    SHR BX, 1                   ; best_c = SI / 2

pred_next:
    ADD SI, 2
    CMP SI, NUM_CLASSES * 2
    JB  pred_loop

    MOV score_lo, AX
    MOV score_hi, DX
    MOV pred_class, BX
    MOV AX, BX

    POP SI
    POP DX
    POP CX
    POP BX
    RET

Predict ENDP
