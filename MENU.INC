; =========================================================
; MENU.INC - Interactive DOS Console Menu
; =========================================================
; Provides a 6-option menu using DOS INT 21H console
; I/O, VGA Mode 13h visualization, and mouse digit drawing:
;   [1] Load & Verify Model (MODEL.BIN)
;   [2] Evaluate on MNIST Test Set
;   [3] Predict New Image
;   [4] Visualize Neural Network Layers
;   [5] Draw Your Own Digit
;   [6] Exit
; =========================================================

; ---------------------------------------------------------
; WaitForKey: Pause until any key is pressed
; Preserves: AX, BX, CX, DX, SI, DI
; ---------------------------------------------------------
WaitForKey PROC

    PUSH AX
    PUSH DX

    LEA DX, msg_press_key
    CALL PrintString

    MOV AH, 08H
    INT 21H
    CMP AL, 0
    JNE wfk_done
    MOV AH, 08H
    INT 21H

wfk_done:
    CALL PrintNewLine
    POP DX
    POP AX
    RET

WaitForKey ENDP


; ---------------------------------------------------------
; ReadBufferedLine: Read line via DOS AH=0AH, trim spaces/tabs,
;                   and null-terminate as ASCIIZ.
; Inputs:
;   DX = offset of DOS 0AH buffer [max_len, actual_len, data...]
; Outputs:
;   DX = offset of trimmed ASCIIZ string inside buffer
;   CX = trimmed string length
; Preserves:
;   AX, BX, SI, DI
; ---------------------------------------------------------
ReadBufferedLine PROC

    PUSH AX
    PUSH BX
    PUSH SI

    MOV AH, 0AH
    INT 21H
    CALL PrintNewLine

    MOV BX, DX
    XOR CH, CH
    MOV CL, [BX + 1]            ; CL = raw length excluding CR
    LEA SI, [BX + 2]            ; SI = start of characters

    ; Null-terminate raw input
    MOV BX, SI
    ADD BX, CX
    MOV BYTE PTR [BX], 0

    ; Trim leading control/space characters (<= ' ')
rbl_trim_lead:
    CMP CX, 0
    JE  rbl_done
    MOV AL, [SI]
    CMP AL, ' '
    JA  rbl_trim_trail
    INC SI
    DEC CX
    JMP SHORT rbl_trim_lead

    ; Trim trailing control/space characters (<= ' ')
rbl_trim_trail:
    CMP CX, 0
    JE  rbl_done
    MOV BX, SI
    ADD BX, CX
    DEC BX
    MOV AL, [BX]
    CMP AL, ' '
    JA  rbl_done
    MOV BYTE PTR [BX], 0
    DEC CX
    JMP SHORT rbl_trim_trail

rbl_done:
    MOV DX, SI
    POP SI
    POP BX
    POP AX
    RET

ReadBufferedLine ENDP


; ---------------------------------------------------------
; MenuVerifyModel: Option 1 - Load & verify MODEL.BIN (20,718 B)
; ---------------------------------------------------------
MenuVerifyModel PROC

    PUSH DX

    CALL PrintNewLine
    CALL LoadModel
    JC  mvm_done

    LEA DX, msg_model_info
    CALL PrintString

mvm_done:
    CALL WaitForKey

    POP DX
    RET

MenuVerifyModel ENDP


; ---------------------------------------------------------
; MenuEvaluateSaved: Option 2 - Ensure MODEL.BIN & evaluate 200 tests
; ---------------------------------------------------------
MenuEvaluateSaved PROC

    PUSH DX

    CALL PrintNewLine
    CALL EnsureModelLoaded
    JC  mes_done

    CALL EnsureTestIndices
    CALL OpenTestFiles

    LEA DX, msg_test_hdr
    CALL PrintString

    CALL TestModel
    CALL CloseTestFiles

mes_done:
    CALL WaitForKey

    POP DX
    RET

MenuEvaluateSaved ENDP


; ---------------------------------------------------------
; MenuPromptLoadForward: Shared helper for Options 3 and 4
;   Ensures MODEL.BIN loaded, prompts BMP filename, loads BMP,
;   and runs ForwardPass on raw_image.
; Outputs:
;   CF = 0 on success, AX = predicted digit (0..9)
;   CF = 1 on error (error message already printed)
; Preserves: BX, CX, DX
; ---------------------------------------------------------
MenuPromptLoadForward PROC

    PUSH BX
    PUSH CX
    PUSH DX

    CALL PrintNewLine
    CALL EnsureModelLoaded
    JC  mplf_fail

    CALL PrintNewLine
    LEA DX, msg_enter_fname
    CALL PrintString

    LEA DX, fname_in_max
    CALL ReadBufferedLine
    CMP CX, 0
    JNE mplf_have_name

    LEA DX, msg_err_fname
    CALL PrintString
    JMP SHORT mplf_fail

mplf_have_name:
    MOV BX, DX                  ; Save ASCIIZ filename pointer

    CALL PrintNewLine
    LEA DX, msg_img_loading
    CALL PrintString

    MOV DX, BX
    CALL LoadBMP
    JC  mplf_fail

    LEA DX, msg_img_loaded
    CALL PrintString
    CALL PrintNewLine

    LEA DX, msg_running_fwd
    CALL PrintString

    CALL ForwardPass            ; AX = predicted digit (0..9)
    CLC
    JMP SHORT mplf_done

mplf_fail:
    STC

mplf_done:
    POP DX
    POP CX
    POP BX
    RET

MenuPromptLoadForward ENDP


; ---------------------------------------------------------
; MenuPredictImage: Option 3 - Load MODEL.BIN, read BMP, run inference
; ---------------------------------------------------------
MenuPredictImage PROC

    PUSH AX
    PUSH BX
    PUSH DX

    CALL MenuPromptLoadForward
    JC  mpi_done
    MOV BX, AX

    ; Display enlarged 28x28 input image + result in Mode 13h
    CALL VgaEnterMode13
    CALL VgaShowPredictScreen
    CALL VgaExitToText

    LEA DX, msg_pred_digit
    CALL PrintString
    MOV AX, BX
    CALL PrintClass
    CALL PrintNewLine

    LEA DX, msg_pred_score
    CALL PrintString
    MOV AX, score_lo
    MOV DX, score_hi
    CALL PrintNumber32
    CALL PrintNewLine

mpi_done:
    CALL WaitForKey

    POP DX
    POP BX
    POP AX
    RET

MenuPredictImage ENDP


; ---------------------------------------------------------
; MenuVisualizeLayers: Option 4 - Load MODEL.BIN, read BMP,
;                      run inference and step through 3 VGA stages
; ---------------------------------------------------------
MenuVisualizeLayers PROC

    PUSH AX

    CALL MenuPromptLoadForward
    JC  mvl_err_wait

    CALL VgaEnterMode13
    MOV viz_return_mode, 0
    CALL VisualizeCurrentForward
    CALL VgaExitToText
    JMP SHORT mvl_done

mvl_err_wait:
    CALL WaitForKey

mvl_done:
    POP AX
    RET

MenuVisualizeLayers ENDP


; ---------------------------------------------------------
; MenuDrawDigit: Option 5 - Ensure MODEL.BIN, verify mouse driver,
;                launch interactive Mode 13h drawing canvas
; ---------------------------------------------------------
MenuDrawDigit PROC

    PUSH AX
    PUSH DX

    CALL PrintNewLine
    CALL EnsureModelLoaded
    JC  mdd_err_wait

    ; Detect DOS mouse driver (INT 33h) before entering Mode 13h
    XOR AX, AX
    INT 33H
    CMP AX, 0
    JNE mdd_launch

    LEA DX, msg_err_mouse
    CALL PrintString

mdd_err_wait:
    CALL WaitForKey
    JMP SHORT mdd_done

mdd_launch:
    CALL RunDrawCanvas

mdd_done:
    POP DX
    POP AX
    RET

MenuDrawDigit ENDP


; ---------------------------------------------------------
; RunMenu: Main interactive console menu loop
; ---------------------------------------------------------
RunMenu PROC

    PUSH AX
    PUSH CX
    PUSH DX
    PUSH SI

menu_loop:
    LEA DX, msg_menu
    CALL PrintString

    LEA DX, menu_in_max
    CALL ReadBufferedLine

    CMP CX, 1
    JNE menu_invalid

    MOV SI, DX
    MOV AL, [SI]
    CMP AL, '1'
    JE  menu_opt1
    CMP AL, '2'
    JE  menu_opt2
    CMP AL, '3'
    JE  menu_opt3
    CMP AL, '4'
    JE  menu_opt4
    CMP AL, '5'
    JE  menu_opt5
    CMP AL, '6'
    JE  menu_opt6

menu_invalid:
    CALL PrintNewLine
    LEA DX, msg_bad_choice
    CALL PrintString
    JMP menu_loop

menu_opt1:
    CALL MenuVerifyModel
    JMP menu_loop

menu_opt2:
    CALL MenuEvaluateSaved
    JMP menu_loop

menu_opt3:
    CALL MenuPredictImage
    JMP menu_loop

menu_opt4:
    CALL MenuVisualizeLayers
    JMP menu_loop

menu_opt5:
    CALL MenuDrawDigit
    JMP menu_loop

menu_opt6:
    CALL PrintNewLine
    LEA DX, msg_goodbye
    CALL PrintString

    POP SI
    POP DX
    POP CX
    POP AX
    RET

RunMenu ENDP
