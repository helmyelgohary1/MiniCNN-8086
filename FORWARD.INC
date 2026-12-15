; =========================================================
; FORWARD.INC - End-to-End INT8 Forward Inference
; =========================================================
; 1. 2x2 AvgPool + 4-bit Quantize (28x28 -> 197 bytes)
; 2. Hidden Dense + ReLU (197 -> 101 bytes)
; 3. Output Dense (101 -> 10 signed 32-bit scores)
; 4. Argmax Classification (0..9)
;
; Outputs:
;   AX = predicted digit (0..9)
;   pred_class, score_lo, score_hi updated
; Preserves:
;   BX, CX, DX, SI, DI, BP
; =========================================================

ForwardPass PROC

    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    CALL AvgPool28to14
    CALL DenseHiddenLayer
    CALL DenseOutputLayer
    CALL Predict

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    RET

ForwardPass ENDP
