; =========================================================
; EXPORT.ASM - Standalone MNIST Test Image to BMP Exporter
; =========================================================
; Deterministically exports 20 real handwritten MNIST test
; images into IMAGES\ outside the 200-image (20/class) evaluation
; split: DIGIT0..9.BMP (21st occurrence per class) and
; ZERO1..5.BMP / ONE1..5.BMP (occurrences 26..30).
;
; Output format: 28x28, 8-bit uncompressed BI_RGB, standard
; BITMAPINFOHEADER (bottom-up), grayscale identity palette.
; =========================================================

.MODEL SMALL
.STACK 200H

.DATA

RAW_SIZE        EQU 28
RAW_ELEMS       EQU 784
IDX_IMG_MAGIC   EQU 0803H
IDX_LBL_MAGIC   EQU 0801H
IDX_IMG_HDR_SZ  EQU 16
IDX_LBL_HDR_SZ  EQU 8
SKIP_PER_CLASS  EQU 25
DEMO_PER_CLASS  EQU 5
NUM_CLASSES     EQU 10
DEMO_SKIP_10    EQU 20
LBL_CHUNK_SIZE  EQU 256
INVALID_HANDLE  EQU 0FFFFH

path_tst_img    DB 'DATASET\TSTIMG.IDX',0
path_tst_lbl    DB 'DATASET\TSTLBL.IDX',0

tst_img_handle  DW 0FFFFH
tst_lbl_handle  DW 0FFFFH
bmp_out_handle  DW 0FFFFH

tst_item_count  DW 0
idx_header      DB 16 DUP (0)
lbl_chunk       DB LBL_CHUNK_SIZE DUP (0)
raw_image       DB RAW_ELEMS DUP (0)

seen_zero       DW 0
seen_one        DW 0
saved_zero      DW 0
saved_one       DW 0
scan_idx        DW 0

zero_indices    DW DEMO_PER_CLASS DUP (0)
one_indices     DW DEMO_PER_CLASS DUP (0)
digit_seen      DB NUM_CLASSES DUP (0)
digit_indices   DW NUM_CLASSES DUP (0)
digit_saved_cnt DB 0

p_zero1         DB 'IMAGES\ZERO1.BMP',0
p_zero2         DB 'IMAGES\ZERO2.BMP',0
p_zero3         DB 'IMAGES\ZERO3.BMP',0
p_zero4         DB 'IMAGES\ZERO4.BMP',0
p_zero5         DB 'IMAGES\ZERO5.BMP',0

p_one1          DB 'IMAGES\ONE1.BMP',0
p_one2          DB 'IMAGES\ONE2.BMP',0
p_one3          DB 'IMAGES\ONE3.BMP',0
p_one4          DB 'IMAGES\ONE4.BMP',0
p_one5          DB 'IMAGES\ONE5.BMP',0

p_digit0        DB 'IMAGES\DIGIT0.BMP',0
p_digit1        DB 'IMAGES\DIGIT1.BMP',0
p_digit2        DB 'IMAGES\DIGIT2.BMP',0
p_digit3        DB 'IMAGES\DIGIT3.BMP',0
p_digit4        DB 'IMAGES\DIGIT4.BMP',0
p_digit5        DB 'IMAGES\DIGIT5.BMP',0
p_digit6        DB 'IMAGES\DIGIT6.BMP',0
p_digit7        DB 'IMAGES\DIGIT7.BMP',0
p_digit8        DB 'IMAGES\DIGIT8.BMP',0
p_digit9        DB 'IMAGES\DIGIT9.BMP',0

zero_paths      DW OFFSET p_zero1, OFFSET p_zero2, OFFSET p_zero3
                DW OFFSET p_zero4, OFFSET p_zero5
one_paths       DW OFFSET p_one1, OFFSET p_one2, OFFSET p_one3
                DW OFFSET p_one4, OFFSET p_one5
digit_paths     DW OFFSET p_digit0, OFFSET p_digit1, OFFSET p_digit2
                DW OFFSET p_digit3, OFFSET p_digit4, OFFSET p_digit5
                DW OFFSET p_digit6, OFFSET p_digit7, OFFSET p_digit8
                DW OFFSET p_digit9

; Standard 54-byte BMP Header (14-byte FILEHEADER + 40-byte INFOHEADER)
bmp_hdr         DB 'B','M'              ; bfType = 'BM'
                DW 1862, 0              ; bfSize = 54 + 1024 + 784 = 1862
                DW 0, 0                 ; bfReserved1, bfReserved2
                DW 1078, 0              ; bfOffBits = 54 + 1024 = 1078
                DW 40, 0                ; biSize = 40 (BITMAPINFOHEADER)
                DW 28, 0                ; biWidth = 28
                DW 28, 0                ; biHeight = +28 (bottom-up)
                DW 1                    ; biPlanes = 1
                DW 8                    ; biBitCount = 8 (8-bit grayscale)
                DW 0, 0                 ; biCompression = BI_RGB (0)
                DW 784, 0               ; biSizeImage = 784
                DW 0, 0                 ; biXPelsPerMeter
                DW 0, 0                 ; biYPelsPerMeter
                DW 256, 0               ; biClrUsed = 256
                DW 0, 0                 ; biClrImportant = 0

pal_buf         DB 1024 DUP (0)

msg_banner      DB 'Exporting MNIST test images (ZERO1-5, ONE1-5, DIGIT0-9) to IMAGES\...',13,10,'$'
msg_exp_item    DB 'Exported $'
msg_exp_idx     DB ' (TSTIMG index: $'
msg_exp_end     DB ')',13,10,'$'
msg_done        DB 'Done exporting 20 BMP images.',13,10,'$'
msg_err         DB 'Error during BMP export.',13,10,'$'


.CODE

; ---------------------------------------------------------
; Print helpers (DOS INT 21H)
; ---------------------------------------------------------
PrintString PROC
    PUSH AX
    MOV AH, 09H
    INT 21H
    POP AX
    RET
PrintString ENDP


PrintASCIIZ PROC
    PUSH AX
    PUSH DX
    PUSH SI
    MOV SI, DX
pa_loop:
    MOV AL, [SI]
    CMP AL, 0
    JE  pa_done
    MOV DL, AL
    MOV AH, 02H
    INT 21H
    INC SI
    JMP SHORT pa_loop
pa_done:
    POP SI
    POP DX
    POP AX
    RET
PrintASCIIZ ENDP


PrintNumber PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    XOR CX, CX
    MOV BX, 10
pn_div:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE pn_div
pn_out:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    LOOP pn_out

    POP DX
    POP CX
    POP BX
    POP AX
    RET
PrintNumber ENDP


; ---------------------------------------------------------
; Cleanup & Fatal Exit
; ---------------------------------------------------------
CloseHandleSafe PROC
    PUSH AX
    CMP BX, INVALID_HANDLE
    JE  chs_skip
    MOV AH, 3EH
    INT 21H
chs_skip:
    POP AX
    RET
CloseHandleSafe ENDP


CloseAllAndExitErr PROC
    MOV BX, bmp_out_handle
    CALL CloseHandleSafe
    MOV bmp_out_handle, INVALID_HANDLE

    MOV BX, tst_img_handle
    CALL CloseHandleSafe
    MOV tst_img_handle, INVALID_HANDLE

    MOV BX, tst_lbl_handle
    CALL CloseHandleSafe
    MOV tst_lbl_handle, INVALID_HANDLE

    LEA DX, msg_err
    CALL PrintString
    MOV AX, 4C01H
    INT 21H
CloseAllAndExitErr ENDP


; ---------------------------------------------------------
; Big-endian 32-bit helper and exact I/O helpers
; ---------------------------------------------------------
ReadBigEndian32 PROC
    MOV DX, WORD PTR [SI]
    XCHG DH, DL
    MOV AX, WORD PTR [SI + 2]
    XCHG AH, AL
    RET
ReadBigEndian32 ENDP


ReadExact PROC
    PUSH AX
    MOV AH, 3FH
    INT 21H
    JC  re_err
    CMP AX, CX
    JNE re_err
    POP AX
    RET
re_err:
    JMP CloseAllAndExitErr
ReadExact ENDP


WriteExact PROC
    PUSH AX
    MOV AH, 40H
    INT 21H
    JC  we_err
    CMP AX, CX
    JNE we_err
    POP AX
    RET
we_err:
    JMP CloseAllAndExitErr
WriteExact ENDP


; ---------------------------------------------------------
; Build 256-entry grayscale identity palette in pal_buf
; ---------------------------------------------------------
BuildIdentityPalette PROC
    PUSH AX
    PUSH CX
    PUSH DI

    LEA DI, pal_buf
    XOR AX, AX
    MOV CX, 256
bip_loop:
    MOV [DI], AL
    MOV [DI + 1], AL
    MOV [DI + 2], AL
    MOV BYTE PTR [DI + 3], 0
    ADD DI, 4
    INC AL
    LOOP bip_loop

    POP DI
    POP CX
    POP AX
    RET
BuildIdentityPalette ENDP


; ---------------------------------------------------------
; Open & validate MNIST test IDX files
; ---------------------------------------------------------
OpenValidateTestIDX PROC
    MOV AX, 3D00H
    LEA DX, path_tst_img
    INT 21H
    JNC ov_img_open
    JMP CloseAllAndExitErr
ov_img_open:
    MOV tst_img_handle, AX
    MOV BX, AX

    MOV CX, IDX_IMG_HDR_SZ
    LEA DX, idx_header
    CALL ReadExact

    LEA SI, idx_header
    CALL ReadBigEndian32
    CMP DX, 0
    JNE ov_bad
    CMP AX, IDX_IMG_MAGIC
    JNE ov_bad

    ADD SI, 4
    CALL ReadBigEndian32
    CMP DX, 0
    JNE ov_bad
    CMP AX, 0
    JE  ov_bad
    MOV tst_item_count, AX

    ADD SI, 4
    CALL ReadBigEndian32
    CMP DX, 0
    JNE ov_bad
    CMP AX, RAW_SIZE
    JNE ov_bad

    ADD SI, 4
    CALL ReadBigEndian32
    CMP DX, 0
    JNE ov_bad
    CMP AX, RAW_SIZE
    JNE ov_bad

    MOV AX, 3D00H
    LEA DX, path_tst_lbl
    INT 21H
    JNC ov_lbl_open
ov_bad:
    JMP CloseAllAndExitErr
ov_lbl_open:
    MOV tst_lbl_handle, AX
    MOV BX, AX

    MOV CX, IDX_LBL_HDR_SZ
    LEA DX, idx_header
    CALL ReadExact

    LEA SI, idx_header
    CALL ReadBigEndian32
    CMP DX, 0
    JNE ov_bad
    CMP AX, IDX_LBL_MAGIC
    JNE ov_bad

    ADD SI, 4
    CALL ReadBigEndian32
    CMP DX, 0
    JNE ov_bad
    CMP AX, tst_item_count
    JNE ov_bad
    RET
OpenValidateTestIDX ENDP


; ---------------------------------------------------------
; Scan TSTLBL.IDX skipping first 25 of each digit, collecting next 5 each
; ---------------------------------------------------------
CollectDemoIndices PROC
    MOV seen_zero, 0
    MOV seen_one, 0
    MOV saved_zero, 0
    MOV saved_one, 0
    MOV digit_saved_cnt, 0
    MOV scan_idx, 0

    XOR BX, BX
    MOV CX, NUM_CLASSES
cdi_zero_ds:
    MOV digit_seen[BX], 0
    INC BX
    LOOP cdi_zero_ds

cdi_read:
    MOV AH, 3FH
    MOV BX, tst_lbl_handle
    MOV CX, LBL_CHUNK_SIZE
    LEA DX, lbl_chunk
    INT 21H
    JNC cdi_cf_ok
    JMP CloseAllAndExitErr
cdi_cf_ok:
    CMP AX, 0
    JNE cdi_len_ok
    JMP CloseAllAndExitErr
cdi_len_ok:

    MOV CX, AX
    LEA SI, lbl_chunk

cdi_byte:
    MOV AX, scan_idx
    CMP AX, tst_item_count
    JB  cdi_idx_ok
    JMP cdi_err
cdi_idx_ok:

    MOV AL, [SI]
    CMP AL, NUM_CLASSES
    JAE cdi_chk_01

    XOR AH, AH
    MOV BX, AX
    CMP digit_seen[BX], DEMO_SKIP_10
    JA  cdi_chk_01
    JE  cdi_take_digit
    INC digit_seen[BX]
    JMP SHORT cdi_chk_01

cdi_take_digit:
    INC digit_seen[BX]          ; Mark as > DEMO_SKIP_10 so captured once
    SHL BX, 1
    MOV DX, scan_idx
    MOV digit_indices[BX], DX
    INC digit_saved_cnt

cdi_chk_01:
    CMP AL, 0
    JNE cdi_chk1

    CMP seen_zero, SKIP_PER_CLASS
    JB  cdi_skip0
    MOV BX, saved_zero
    CMP BX, DEMO_PER_CLASS
    JAE cdi_next
    SHL BX, 1
    MOV AX, scan_idx
    MOV zero_indices[BX], AX
    INC saved_zero
    JMP SHORT cdi_next

cdi_skip0:
    INC seen_zero
    JMP SHORT cdi_next

cdi_chk1:
    CMP AL, 1
    JNE cdi_next

    CMP seen_one, SKIP_PER_CLASS
    JB  cdi_skip1
    MOV BX, saved_one
    CMP BX, DEMO_PER_CLASS
    JAE cdi_next
    SHL BX, 1
    MOV AX, scan_idx
    MOV one_indices[BX], AX
    INC saved_one
    JMP SHORT cdi_next

cdi_skip1:
    INC seen_one

cdi_next:
    INC scan_idx
    CMP saved_zero, DEMO_PER_CLASS
    JB  cdi_cont
    CMP saved_one, DEMO_PER_CLASS
    JB  cdi_cont
    CMP digit_saved_cnt, NUM_CLASSES
    JAE cdi_done

cdi_cont:
    INC SI
    DEC CX
    JZ  cdi_read_next
    JMP cdi_byte

cdi_read_next:
    JMP cdi_read

cdi_err:
    JMP CloseAllAndExitErr

cdi_done:
    RET
CollectDemoIndices ENDP


; ---------------------------------------------------------
; ExportSampleToBMP: Export 1 MNIST test sample to 8-bit BMP
; Inputs:
;   AX = sample index in TSTIMG.IDX
;   DX = offset of ASCIIZ output BMP path
; ---------------------------------------------------------
ExportSampleToBMP PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV SI, AX                  ; Save sample index
    PUSH DX                     ; Save output path pointer

    ; Seek to 16 + sample_idx * 784 in TSTIMG.IDX
    MOV DX, RAW_ELEMS
    MUL DX
    ADD AX, IDX_IMG_HDR_SZ
    ADC DX, 0
    MOV CX, DX
    MOV DX, AX
    MOV AX, 4200H
    MOV BX, tst_img_handle
    INT 21H
    JNC esb_seek_ok
    JMP CloseAllAndExitErr
esb_seek_ok:

    MOV CX, RAW_ELEMS
    LEA DX, raw_image
    CALL ReadExact

    ; Create output BMP file
    POP DX                      ; Restore output path pointer
    PUSH DX
    MOV AH, 3CH
    XOR CX, CX
    INT 21H
    JNC esb_created
    JMP CloseAllAndExitErr
esb_created:
    MOV bmp_out_handle, AX
    MOV BX, AX

    ; Write 54-byte BMP header
    MOV CX, 54
    LEA DX, bmp_hdr
    CALL WriteExact

    ; Write 1024-byte grayscale identity palette
    MOV CX, 1024
    LEA DX, pal_buf
    CALL WriteExact

    ; Write 28 rows bottom-up (row 27 down to row 0)
    LEA DX, raw_image
    ADD DX, (RAW_SIZE - 1) * RAW_SIZE
    MOV CX, RAW_SIZE

esb_row_loop:
    PUSH CX
    MOV CX, RAW_SIZE
    CALL WriteExact
    SUB DX, RAW_SIZE
    POP CX
    LOOP esb_row_loop

    ; Close BMP file handle
    MOV AH, 3EH
    MOV BX, bmp_out_handle
    INT 21H
    MOV bmp_out_handle, INVALID_HANDLE
    JNC esb_closed
    JMP CloseAllAndExitErr
esb_closed:

    ; Print confirmation line
    LEA DX, msg_exp_item
    CALL PrintString
    POP DX
    CALL PrintASCIIZ
    LEA DX, msg_exp_idx
    CALL PrintString
    MOV AX, SI
    CALL PrintNumber
    LEA DX, msg_exp_end
    CALL PrintString

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
ExportSampleToBMP ENDP


MAIN PROC
    MOV AX, @DATA
    MOV DS, AX
    MOV ES, AX

    LEA DX, msg_banner
    CALL PrintString

    CALL BuildIdentityPalette
    CALL OpenValidateTestIDX
    CALL CollectDemoIndices

    XOR SI, SI
    MOV CX, DEMO_PER_CLASS
exp_zeros:
    MOV AX, zero_indices[SI]
    MOV DX, zero_paths[SI]
    CALL ExportSampleToBMP
    ADD SI, 2
    LOOP exp_zeros

    XOR SI, SI
    MOV CX, DEMO_PER_CLASS
exp_ones:
    MOV AX, one_indices[SI]
    MOV DX, one_paths[SI]
    CALL ExportSampleToBMP
    ADD SI, 2
    LOOP exp_ones

    XOR SI, SI
    MOV CX, NUM_CLASSES
exp_digits:
    MOV AX, digit_indices[SI]
    MOV DX, digit_paths[SI]
    CALL ExportSampleToBMP
    ADD SI, 2
    LOOP exp_digits

    MOV BX, tst_img_handle
    CALL CloseHandleSafe
    MOV tst_img_handle, INVALID_HANDLE
    MOV BX, tst_lbl_handle
    CALL CloseHandleSafe
    MOV tst_lbl_handle, INVALID_HANDLE

    LEA DX, msg_done
    CALL PrintString

    MOV AX, 4C00H
    INT 21H
MAIN ENDP

END MAIN
