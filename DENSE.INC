; =========================================================
; DENSE.INC - INT8 Dense Hidden (197->100) & Output (101->10)
; =========================================================

; ---------------------------------------------------------
; DenseHiddenLayer: pooled_in[0..196] x w_hidden[100][197]
;                   + ReLU + (acc >> 6) clamp 127
; Outputs: hidden_act[0..99] in 0..127, hidden_act[100] = 15
; Preserves: AX, BX, CX, DX, SI, DI, BP
; ---------------------------------------------------------
DenseHiddenLayer PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    LEA SI, w_hidden
    LEA DI, hidden_act
    MOV CL, 6
    MOV DH, HIDDEN_SIZE         ; 100 hidden neurons

dhl_neuron_loop:
    XOR BP, BP                  ; Signed 16-bit accumulator
    XOR BX, BX                  ; Feature index j = 0..196

dhl_feat_loop:
    MOV AL, pooled_in[BX]
    TEST AL, AL
    JZ  dhl_skip_mul
    IMUL BYTE PTR [SI]          ; AL (0..16) * INT8 weight -> AX
    ADD BP, AX

dhl_skip_mul:
    INC SI
    INC BX
    CMP BX, POOL_IN_SIZE
    JB  dhl_feat_loop

    CMP BP, 0
    JLE dhl_store_zero
    MOV AX, BP
    SHR AX, CL                  ; acc >> 6
    CMP AX, 127
    JBE dhl_store_act
    MOV AX, 127
    JMP SHORT dhl_store_act

dhl_store_zero:
    XOR AL, AL

dhl_store_act:
    MOV [DI], AL
    INC DI

    DEC DH
    JNZ dhl_neuron_loop

    MOV BYTE PTR [DI], 15       ; Append hidden bias = 15 ((16*60)/64)

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

DenseHiddenLayer ENDP


; ---------------------------------------------------------
; DenseOutputLayer: hidden_act[0..100] x w_output[10][101]
; Outputs: signed 32-bit scores_lo[0..9], scores_hi[0..9]
; Preserves: AX, BX, CX, DX, SI, DI, BP
; ---------------------------------------------------------
DenseOutputLayer PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    LEA SI, w_output
    XOR CX, CX                  ; Class word-offset (0, 2, ..., 18)

dol_class_loop:
    XOR BX, BX                  ; Score low 16 bits
    XOR BP, BP                  ; Score high 16 bits
    XOR DI, DI                  ; Input index j = 0..100

dol_feat_loop:
    MOV AL, hidden_act[DI]
    TEST AL, AL
    JZ  dol_skip_mul
    IMUL BYTE PTR [SI]          ; AL (0..127) * INT8 weight -> AX
    CWD                         ; Sign-extend AX to DX:AX
    ADD BX, AX
    ADC BP, DX

dol_skip_mul:
    INC SI
    INC DI
    CMP DI, HIDDEN_IN_SIZE
    JB  dol_feat_loop

    MOV DI, CX
    MOV scores_lo[DI], BX
    MOV scores_hi[DI], BP

    ADD CX, 2
    CMP CX, NUM_CLASSES * 2
    JB  dol_class_loop

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

DenseOutputLayer ENDP
