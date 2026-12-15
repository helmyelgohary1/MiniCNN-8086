; =========================================================
; TEST.INC - 10-Class MNIST Test Set Evaluation
; =========================================================

; ---------------------------------------------------------
; EvaluateSingle: Run inference on one MNIST sample
; Inputs:
;   AX = sample index inside active IDX files
; Preserves:
;   AX, BX, CX, DX, SI, DI
; ---------------------------------------------------------
EvaluateSingle PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    CALL LoadMNISTSample
    MOV BX, AX                  ; BX = expected digit (0..9)

    CALL ForwardPass
    MOV SI, AX                  ; SI = predicted digit (0..9)

    ; Increment cm_matrix[actual * 10 + pred]
    MOV AX, BX
    MOV CX, NUM_CLASSES
    MUL CX
    ADD AX, SI
    SHL AX, 1
    MOV DI, AX
    INC cm_matrix[DI]

    LEA DX, msg_expected
    CALL PrintString
    MOV AX, BX
    CALL PrintClass

    LEA DX, msg_predicted
    CALL PrintString
    MOV AX, SI
    CALL PrintClass

    CMP SI, BX
    JNE eval_is_fail

    INC correct_count
    LEA DX, msg_pass
    CALL PrintString
    JMP SHORT eval_done

eval_is_fail:
    LEA DX, msg_fail
    CALL PrintString

eval_done:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

EvaluateSingle ENDP


; ---------------------------------------------------------
; EvaluateSplit: Evaluate all 200 test samples across digits 0..9
; ---------------------------------------------------------
EvaluateSplit PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV correct_count, 0

    ; Zero 10x10 confusion matrix (100 words)
    PUSH ES
    PUSH DS
    POP ES
    CLD
    LEA DI, cm_matrix
    XOR AX, AX
    MOV CX, NUM_CLASSES * NUM_CLASSES
    REP STOSW
    POP ES

    MOV DX, TEST_PER_CLASS
    SHL DX, 1
    XOR SI, SI
    MOV CX, TEST_PER_CLASS

eval_k_loop:
    PUSH CX
    XOR DI, DI
    MOV CX, NUM_CLASSES

eval_cls_loop:
    LEA BX, test_idx
    ADD BX, DI
    MOV AX, [BX + SI]
    CALL EvaluateSingle
    ADD DI, DX
    LOOP eval_cls_loop

    ADD SI, 2
    POP CX
    LOOP eval_k_loop

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

EvaluateSplit ENDP


; ---------------------------------------------------------
; TestModel: Evaluate all 200 balanced test samples and
;            print summary + 10x10 confusion matrix
; ---------------------------------------------------------
TestModel PROC

    PUSH AX
    PUSH BX
    PUSH DX

    CALL EvaluateSplit

    LEA DX, msg_results_hdr
    CALL PrintString

    LEA DX, msg_correct
    CALL PrintString
    MOV AX, correct_count
    CALL PrintNumber
    LEA DX, msg_slash200
    CALL PrintString

    LEA DX, msg_incorrect
    CALL PrintString
    MOV AX, TEST_TOTAL
    SUB AX, correct_count
    CALL PrintNumber
    CALL PrintNewLine

    LEA DX, msg_test_acc
    CALL PrintString
    MOV AX, correct_count
    MOV BX, TEST_TOTAL
    CALL PrintAccuracy

    CALL PrintConfusionMatrix

    POP DX
    POP BX
    POP AX
    RET

TestModel ENDP
