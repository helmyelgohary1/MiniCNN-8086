; =========================================================
; MODEL.INC - Model Loader (MODEL.BIN)
; =========================================================
; Streams and validates the INT8 10-class (0-9) neural network model:
;   - 8-byte header ("MCNN", ver=6, hidden=100, classes=10, 0)
;   - 19,700 bytes w_hidden (100 x 197 signed INT8)
;   - 1,010 bytes  w_output (10 x 101 signed INT8)
;   - Total file size: 20,718 bytes
;
; Validates exact file size and header before loading weights
; directly into w_hidden and w_output (no 20 KB staging buffer).
; =========================================================

; ---------------------------------------------------------
; CloseModelHandle: Close model_handle if open (!= 0FFFFH)
; Outputs: CF = 1 if DOS close failed on normal path
; Preserves: AX, BX, DX
; ---------------------------------------------------------
CloseModelHandle PROC

    PUSH AX
    PUSH BX

    MOV BX, model_handle
    CMP BX, INVALID_HANDLE
    JE  cmh_not_open

    MOV AH, 3EH
    INT 21H
    MOV model_handle, INVALID_HANDLE
    JMP SHORT cmh_done

cmh_not_open:
    CLC

cmh_done:
    POP BX
    POP AX
    RET

CloseModelHandle ENDP


; ---------------------------------------------------------
; LoadModel: Validate and stream MODEL.BIN (20,718 bytes)
; Outputs:
;   CF = 0 on success (model_loaded = 1)
;   CF = 1 on error (error message printed, handle closed)
; Preserves:
;   AX, BX, CX, DX
; ---------------------------------------------------------
LoadModel PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    MOV model_handle, INVALID_HANDLE

    LEA DX, msg_model_loading
    CALL PrintString

    ; Open MODEL.BIN read-only
    MOV AX, 3D00H
    LEA DX, path_model
    INT 21H
    JNC load_mod_opened
    LEA DX, msg_err_mod_open
    JMP load_mod_fail

load_mod_opened:
    MOV model_handle, AX
    MOV BX, AX

    ; Determine exact file size via seek to EOF (4202H)
    MOV AX, 4202H
    XOR CX, CX
    XOR DX, DX
    INT 21H
    JC  load_mod_read_err_jmp

    CMP DX, 0
    JNE load_mod_size_err_jmp
    CMP AX, MODEL_TOTAL_BYTES
    JNE load_mod_size_err_jmp

    ; Rewind to file start (4200H)
    MOV AX, 4200H
    XOR CX, CX
    XOR DX, DX
    INT 21H
    JC  load_mod_read_err_jmp

    ; Read and validate 8-byte header
    MOV AH, 3FH
    MOV CX, MODEL_HDR_BYTES
    LEA DX, model_hdr
    INT 21H
    JC  load_mod_read_err_jmp
    CMP AX, MODEL_HDR_BYTES
    JNE load_mod_size_err

    CMP WORD PTR model_hdr[0], 434DH    ; 'MC'
    JNE load_mod_size_err
    CMP WORD PTR model_hdr[2], 4E4EH    ; 'NN'
    JNE load_mod_size_err
    CMP BYTE PTR model_hdr[4], MODEL_FORMAT_VER
    JNE load_mod_size_err
    CMP BYTE PTR model_hdr[5], HIDDEN_SIZE
    JNE load_mod_size_err
    CMP BYTE PTR model_hdr[6], NUM_CLASSES
    JNE load_mod_size_err

    ; Stream 19,700 bytes directly into w_hidden
    MOV AH, 3FH
    MOV CX, W_HIDDEN_BYTES
    LEA DX, w_hidden
    INT 21H
    JC  load_mod_partial_err
    CMP AX, W_HIDDEN_BYTES
    JNE load_mod_partial_err

    ; Stream 1,010 bytes directly into w_output
    MOV AH, 3FH
    MOV CX, W_OUTPUT_BYTES
    LEA DX, w_output
    INT 21H
    JC  load_mod_partial_err
    CMP AX, W_OUTPUT_BYTES
    JNE load_mod_partial_err

    CALL CloseModelHandle
    JNC load_mod_ok
    LEA DX, msg_err_mod_close
    JMP SHORT load_mod_fail

load_mod_read_err_jmp:
    JMP SHORT load_mod_read_err

load_mod_size_err_jmp:
    JMP SHORT load_mod_size_err

load_mod_ok:
    MOV model_loaded, 1
    LEA DX, msg_model_loaded
    CALL PrintString
    CLC
    JMP SHORT load_mod_ret

load_mod_partial_err:
    MOV model_loaded, 0
    CALL CloseModelHandle
    LEA DX, msg_err_mod_read
    JMP SHORT load_mod_fail

load_mod_size_err:
    CALL CloseModelHandle
    LEA DX, msg_err_mod_size
    JMP SHORT load_mod_fail

load_mod_read_err:
    CALL CloseModelHandle
    LEA DX, msg_err_mod_read

load_mod_fail:
    CALL PrintString
    STC

load_mod_ret:
    POP DX
    POP CX
    POP BX
    POP AX
    RET

LoadModel ENDP


; ---------------------------------------------------------
; EnsureModelLoaded: Load MODEL.BIN only if not yet loaded
; Outputs: CF = 0 if ready, CF = 1 on load failure
; ---------------------------------------------------------
EnsureModelLoaded PROC

    CMP model_loaded, 1
    JNE eml_do_load
    CLC
    RET

eml_do_load:
    CALL LoadModel
    RET

EnsureModelLoaded ENDP
