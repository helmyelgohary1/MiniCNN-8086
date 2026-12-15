.MODEL SMALL
.STACK 200H

.DATA

; =================================
; Network Configuration (INT8 10-Class Neural Network)
; =================================

RAW_SIZE        EQU 28
RAW_ELEMS       EQU 784
POOL_DIM        EQU 14
POOL_IN_SIZE    EQU 197
HIDDEN_SIZE     EQU 100
HIDDEN_IN_SIZE  EQU 101
NUM_CLASSES     EQU 10

; =================================
; Evaluation & Model Constants
; =================================

TEST_PER_CLASS      EQU 20
TEST_TOTAL          EQU 200

INVALID_HANDLE      EQU 0FFFFH

MODEL_HDR_BYTES     EQU 8
MODEL_FORMAT_VER    EQU 6
W_HIDDEN_BYTES      EQU 19700
W_OUTPUT_BYTES      EQU 1010
MODEL_TOTAL_BYTES   EQU 20718

BMP_INFO_HDR_SZ     EQU 40
BMP_TOTAL_HDR_SZ    EQU 54
BMP_SIGNATURE       EQU 4D42H
BMP_BI_RGB          EQU 0
BMP_PAL_MAX         EQU 256

; =================================
; MNIST IDX Constants and Test Dataset Data
; =================================

IDX_IMG_MAGIC   EQU 0803H
IDX_LBL_MAGIC   EQU 0801H
IDX_IMG_HDR_SZ  EQU 16
IDX_LBL_HDR_SZ  EQU 8
LBL_CHUNK_SIZE  EQU 256

path_tst_img    DB 'DATASET\TSTIMG.IDX',0
path_tst_lbl    DB 'DATASET\TSTLBL.IDX',0

tst_img_handle  DW 0
tst_lbl_handle  DW 0
active_img_hdl  DW 0
active_lbl_hdl  DW 0

idx_header      DB 16 DUP (0)
lbl_chunk       DB LBL_CHUNK_SIZE DUP (0)
sample_label    DB 0

tst_item_count  DW 0

test_idx        DW TEST_TOTAL DUP (0)
tst_cls_cnt     DB NUM_CLASSES DUP (0)
tst_done_cls    DB 0
scan_idx        DW 0
tst_idx_ready   DB 0

; =================================
; Model & BMP Loader Buffers
; =================================

path_model      DB 'MODEL.BIN',0
model_handle    DW INVALID_HANDLE
model_hdr       DB MODEL_HDR_BYTES DUP (0)
model_loaded    DB 0

w_hidden        DB W_HIDDEN_BYTES DUP (0)
w_output        DB W_OUTPUT_BYTES DUP (0)

bmp_handle      DW INVALID_HANDLE
bmp_header      DB BMP_TOTAL_HDR_SZ DUP (0)
bmp_pal_buf     DB 256 DUP (0)
bmp_row_buf     DB 32 DUP (0)
bmp_file_sz_lo  DW 0
bmp_file_sz_hi  DW 0
bmp_off_lo      DW 0
bmp_off_hi      DW 0
bmp_pal_count   DW 0
bmp_row_stride  DW 0
bmp_row_dest    DW 0
bmp_row_step    DW 0

; =================================
; Inference Buffers
; =================================

raw_image       DB RAW_ELEMS DUP (0)
pooled_in       DB POOL_IN_SIZE DUP (0)
hidden_act      DB HIDDEN_IN_SIZE DUP (0)

scores_lo       DW NUM_CLASSES DUP (0)
scores_hi       DW NUM_CLASSES DUP (0)
pred_class      DW 0
score_lo        DW 0
score_hi        DW 0

; =================================
; Evaluation Counters & Confusion Matrix
; =================================

correct_count   DW 0

cm_matrix       DW NUM_CLASSES * NUM_CLASSES DUP (0)

; =================================
; DOS Buffered Keyboard Input Buffers
; =================================

menu_in_max     DB 16
menu_in_len     DB 0
menu_in_buf     DB 18 DUP (0)

fname_in_max    DB 80
fname_in_len    DB 0
fname_in_buf    DB 82 DUP (0)

; =================================
; Console Display Strings
; =================================

msg_menu        DB 13,10
                DB '======================================',13,10
                DB '  MiniCNN - INT8 Neural Network (0-9)',13,10
                DB '======================================',13,10,13,10
                DB '[1] Load & Verify Model (MODEL.BIN)',13,10
                DB '[2] Evaluate on MNIST Test Set',13,10
                DB '[3] Predict New Image',13,10
                DB '[4] Visualize Neural Network Layers',13,10
                DB '[5] Draw Your Own Digit',13,10
                DB '[6] Exit',13,10,13,10
                DB 'Enter your choice: $'

msg_bad_choice  DB 'Invalid choice. Please enter 1-6.',13,10,'$'
msg_enter_fname DB 'Enter image filename: $'
msg_err_fname   DB 'Error: Please enter a valid filename.',13,10,'$'
msg_img_loading DB 'Loading image...',13,10,'$'
msg_img_loaded  DB 'Image loaded successfully.',13,10,'$'
msg_running_fwd DB 'Running Forward Pass...',13,10,13,10,'$'
msg_pred_digit  DB 'Predicted Digit: $'
msg_pred_score  DB 'Classification Score: $'
msg_press_key   DB 13,10,'Press any key to return to menu.$'
msg_goodbye     DB 'Exiting MiniCNN.',13,10,'$'

msg_model_loading DB 'Loading MODEL.BIN...',13,10,'$'
msg_model_loaded  DB 'MODEL.BIN loaded successfully.',13,10,'$'
msg_model_info    DB 13,10
                  DB 'Architecture: 28x28 -> 2x2 AvgPool 14x14 -> Dense 100 ReLU -> Dense 10',13,10
                  DB 'Weights:      20,710 INT8 (20,718 bytes)',13,10
                  DB 'Status:       Ready',13,10,'$'

msg_err_mod_open   DB 'Error: MODEL.BIN not found.',13,10,'$'
msg_err_mod_read   DB 'Error: Failed to read MODEL.BIN.',13,10,'$'
msg_err_mod_size   DB 'Error: Invalid MODEL.BIN format (expected 20718 bytes).',13,10,'$'
msg_err_mod_close  DB 'Error: Failed to close MODEL.BIN.',13,10,'$'

msg_test_hdr    DB 13,10,'========== TESTING (200 MNIST SAMPLES) ==========',13,10,13,10,'$'
msg_expected    DB 'Expected: $'
msg_predicted   DB ' | Predicted: $'
msg_pass        DB ' | PASS',13,10,'$'
msg_fail        DB ' | FAIL',13,10,'$'

msg_results_hdr DB 13,10,'========== FINAL RESULTS ==========',13,10,13,10,'$'
msg_correct     DB 'Correct Predictions: $'
msg_slash200    DB '/200',13,10,'$'
msg_incorrect   DB 'Incorrect Predictions: $'
msg_test_acc    DB 'Test Accuracy: $'
msg_percent     DB '%',13,10,'$'

msg_cm_hdr      DB 13,10,'Confusion Matrix (Actual rows x Predicted cols):',13,10,13,10
                DB '             0   1   2   3   4   5   6   7   8   9',13,10
                DB '          ----------------------------------------',13,10,'$'
msg_cm_act      DB 'Actual $'
msg_cm_colon    DB ': $'

msg_err_open    DB 'Error: Could not open MNIST dataset file.',13,10,'$'
msg_err_read    DB 'Error: Failed to read MNIST dataset file.',13,10,'$'
msg_err_seek    DB 'Error: Failed to seek MNIST dataset file.',13,10,'$'
msg_err_idx     DB 'Error: Invalid MNIST IDX header or label.',13,10,'$'
msg_err_count   DB 'Error: Insufficient digit 0-9 samples in IDX file.',13,10,'$'

msg_err_bmp_open DB 'Error: Could not open BMP image file.',13,10,'$'
msg_err_bmp_read DB 'Error: Failed to read BMP image file.',13,10,'$'
msg_err_bmp_sig  DB 'Error: Not a valid BMP file (missing BM signature).',13,10,'$'
msg_err_bmp_hdr  DB 'Error: Unsupported BMP header (requires standard BITMAPINFOHEADER).',13,10,'$'
msg_err_bmp_dim  DB 'Error: Unsupported BMP dimensions (requires 28x28).',13,10,'$'
msg_err_bmp_bpp  DB 'Error: Unsupported BMP format (requires 8-bit uncompressed BI_RGB).',13,10,'$'
msg_err_bmp_pal  DB 'Error: Unsupported BMP palette (requires grayscale identity palette).',13,10,'$'
msg_err_bmp_data DB 'Error: Invalid or truncated BMP pixel data.',13,10,'$'

; =================================
; VGA Mode 13h, Layer Visualizer & Mouse Drawing Data
; =================================

VGA_WIDTH       EQU 320
VGA_HEIGHT      EQU 200
VGA_SEG         EQU 0A000H

COL_DARK_BLUE   EQU 64
COL_CYAN        EQU 65
COL_SLATE       EQU 66
COL_GREEN       EQU 67
COL_RED         EQU 68
COL_YELLOW      EQU 69
COL_GUIDE       EQU 70
COL_LIGHT       EQU 71

DRAW_X0         EQU 16
DRAW_Y0         EQU 16
DRAW_SCALE      EQU 6
DRAW_CANVAS_PX  EQU 168

; 8 RGB DAC triplets (6-bit values 0..63) for palette indices 64..71
vga_accent_pal  DB  8, 12, 36   ; 64: dark blue
                DB  0, 56, 63   ; 65: bright cyan
                DB 14, 18, 24   ; 66: dim slate
                DB 12, 58, 18   ; 67: bright green
                DB 60, 16, 16   ; 68: red/amber accent
                DB 63, 54, 10   ; 69: yellow highlight
                DB 22, 22, 26   ; 70: dim gray guide
                DB 50, 52, 56   ; 71: light neutral UI text

; Grid renderer working variables
vga_grid_x0     DW 0
vga_grid_y0     DW 0
vga_grid_n      DW 0
vga_grid_scale  DW 0
vga_cur_x       DW 0
vga_cur_y       DW 0
vga_pred_cls    DW 0

; Layer visualizer state
viz_return_mode DB 0            ; 0 = menu, 1 = draw canvas
viz_stage       DB 0            ; 0, 1, 2
viz_active_cnt  DW 0
viz_max_lo      DW 0
viz_max_hi      DW 0
viz_shift_cnt   DW 0

; Mouse drawing buffers & state
draw_tmp        DB RAW_ELEMS DUP (0)
draw_brush_vals DB 110, 200, 110
                DB 200, 255, 200
                DB 110, 200, 110

draw_min_r      DW 0
draw_max_r      DW 0
draw_min_c      DW 0
draw_max_c      DW 0
draw_src_h      DW 0
draw_src_w      DW 0
draw_new_h      DW 0
draw_new_w      DW 0
draw_dst_r0     DW 0
draw_dst_c0     DW 0
draw_last_r     DW 0
draw_last_c     DW 0
draw_stroke_act DB 0
draw_stroke_btn DB 0            ; 1 = LMB draw, 2 = RMB erase
draw_prev_lmb   DB 0
draw_has_pred   DB 0
draw_empty_flag DB 0
draw_pred_digit DW 0
draw_step_cnt   DW 0
draw_step_i     DW 0
draw_start_r    DW 0
draw_start_c    DW 0
draw_delta_r    DW 0
draw_delta_c    DW 0

; Mode 13h strings (ASCIIZ)
msg_vga_pred_hdr  DB 'INPUT IMAGE (28x28)',0
msg_vga_pred_lbl  DB 'PREDICTED DIGIT: ',0
msg_vga_score_lbl DB 'SCORE: ',0
msg_vga_press_key DB 'PRESS ANY KEY TO CONTINUE...',0

msg_viz_s1_hdr    DB 'STAGE 1/3: INPUT & 2x2 AVG POOL',0
msg_viz_raw_lbl   DB 'RAW 28x28',0
msg_viz_pool_lbl  DB 'AVGPOOL 14x14',0
msg_viz_s2_hdr    DB 'HIDDEN LAYER: 100 RELU NEURONS',0
msg_viz_s3_hdr    DB 'STAGE 3/3: OUTPUT LOGITS (0-9)',0
msg_viz_act_hid   DB 'ACTIVE NEURONS: ',0
msg_viz_of100     DB ' / 100',0
msg_viz_pred_short DB 'PREDICTED: ',0
msg_viz_score_par DB ' (SCORE: ',0
msg_viz_close_par DB ')',0
msg_viz_nav       DB '[KEY] NEXT   [B] BACK   [ESC] EXIT',0
msg_viz_ret_menu  DB '[KEY] MENU   [B] BACK   [ESC] EXIT',0
msg_viz_ret_draw  DB '[KEY] DRAW   [B] BACK   [ESC] EXIT',0

msg_err_mouse     DB 'Error: Mouse driver (INT 33h) not detected.',13,10,'$'
msg_draw_title    DB 'DRAW DIGIT 0-9',0
msg_draw_btn_p    DB '[P] PREDICT',0
msg_draw_btn_c    DB '[C] CLEAR',0
msg_draw_btn_v    DB '[V] LAYERS',0
msg_draw_btn_e    DB '[ESC] EXIT',0
msg_draw_pred     DB 'PRED: ',0
msg_draw_score    DB 'SCORE: ',0
msg_draw_dash     DB '-',0
msg_draw_empty    DB 'DRAW FIRST!',0
msg_draw_hint     DB 'LMB:DRAW  RMB:ERASE  P/C/V/ESC',0

.CODE

MAIN PROC

    ; Initialize DS and ES to point to the data segment
    MOV AX, @DATA
    MOV DS, AX
    MOV ES, AX

    ; Launch interactive console menu
    CALL RunMenu

    ; Exit cleanly to DOS
    MOV AX, 4C00H
    INT 21H

MAIN ENDP

; =========================================================
; LOADER.INC - MNIST IDX Reader & BMP Image Loader
; =========================================================
; Reads IDX3 image files and IDX1 label files via INT 21H,
; parses big-endian 32-bit headers, deterministically selects
; 10-class (0..9) test indices, and loads one 28x28 image
; directly into raw_image.
;
; Also provides LoadBMP to read and validate 28x28 8-bit
; uncompressed grayscale BMP files (bottom-up or top-down)
; with a grayscale identity palette into raw_image.
; =========================================================

; ---------------------------------------------------------
; Fatal Error Handlers for IDX Dataset Files
; ---------------------------------------------------------
ErrOpenFile:
    LEA DX, msg_err_open
    JMP SHORT FatalExit

ErrReadFile:
    LEA DX, msg_err_read
    JMP SHORT FatalExit

ErrSeekFile:
    LEA DX, msg_err_seek
    JMP SHORT FatalExit

ErrIdxHeader:
    LEA DX, msg_err_idx
    JMP SHORT FatalExit

ErrIdxCount:
    LEA DX, msg_err_count

FatalExit:
    CALL PrintString
    MOV AX, 4C01H
    INT 21H


; ---------------------------------------------------------
; ReadBigEndian32: Convert 4 big-endian bytes at [SI] to DX:AX
; Inputs:  SI = offset of 4-byte big-endian field
; Outputs: DX:AX = unsigned 32-bit integer
; Preserves: SI
; ---------------------------------------------------------
ReadBigEndian32 PROC

    MOV DX, WORD PTR [SI]
    XCHG DH, DL
    MOV AX, WORD PTR [SI + 2]
    XCHG AH, AL
    RET

ReadBigEndian32 ENDP


; ---------------------------------------------------------
; OpenFileRead: Open ASCIIZ filename at DX in read-only mode
; Outputs: AX = DOS file handle
; ---------------------------------------------------------
OpenFileRead PROC

    MOV AX, 3D00H
    INT 21H
    JNC open_ok
    JMP ErrOpenFile
open_ok:
    RET

OpenFileRead ENDP


; ---------------------------------------------------------
; CloseFile: Close DOS file handle in BX (if non-zero)
; ---------------------------------------------------------
CloseFile PROC

    PUSH AX
    CMP BX, 0
    JE  close_skip
    MOV AH, 3EH
    INT 21H
close_skip:
    POP AX
    RET

CloseFile ENDP


; ---------------------------------------------------------
; ReadExact: Read CX bytes from handle BX into DS:DX
; Preserves: BX, CX, DX
; ---------------------------------------------------------
ReadExact PROC

    PUSH AX
    MOV AH, 3FH
    INT 21H
    JNC read_cf_ok
    JMP ErrReadFile
read_cf_ok:
    CMP AX, CX
    JE  read_len_ok
    JMP ErrReadFile
read_len_ok:
    POP AX
    RET

ReadExact ENDP


; ---------------------------------------------------------
; SeekFile: Seek handle BX to 32-bit offset CX:DX from start
; Preserves: AX, BX, CX, DX
; ---------------------------------------------------------
SeekFile PROC

    PUSH AX
    MOV AX, 4200H
    INT 21H
    JNC seek_cf_ok
    JMP ErrSeekFile
seek_cf_ok:
    POP AX
    RET

SeekFile ENDP


; ---------------------------------------------------------
; ReadVerifyImageHeader: Validate IDX3 header on handle BX
; Outputs: AX = item count
; ---------------------------------------------------------
ReadVerifyImageHeader PROC

    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV CX, IDX_IMG_HDR_SZ
    LEA DX, idx_header
    CALL ReadExact

    LEA SI, idx_header
    CALL ReadBigEndian32        ; Magic number == 2051 (0803H)
    CMP DX, 0
    JNE img_hdr_bad
    CMP AX, IDX_IMG_MAGIC
    JNE img_hdr_bad

    ADD SI, 4
    CALL ReadBigEndian32        ; Item count (1..65535)
    CMP DX, 0
    JNE img_hdr_bad
    CMP AX, 0
    JE  img_hdr_bad
    MOV DI, AX                  ; Save item count in DI

    ADD SI, 4
    CALL ReadBigEndian32        ; Rows == 28
    CMP DX, 0
    JNE img_hdr_bad
    CMP AX, RAW_SIZE
    JNE img_hdr_bad

    ADD SI, 4
    CALL ReadBigEndian32        ; Cols == 28
    CMP DX, 0
    JNE img_hdr_bad
    CMP AX, RAW_SIZE
    JNE img_hdr_bad

    MOV AX, DI
    POP DI
    POP SI
    POP DX
    POP CX
    RET

img_hdr_bad:
    JMP ErrIdxHeader

ReadVerifyImageHeader ENDP


; ---------------------------------------------------------
; ReadVerifyLabelHeader: Validate IDX1 header on handle BX
; Outputs: AX = item count
; ---------------------------------------------------------
ReadVerifyLabelHeader PROC

    PUSH CX
    PUSH DX
    PUSH SI

    MOV CX, IDX_LBL_HDR_SZ
    LEA DX, idx_header
    CALL ReadExact

    LEA SI, idx_header
    CALL ReadBigEndian32        ; Magic number == 2049 (0801H)
    CMP DX, 0
    JNE lbl_hdr_bad
    CMP AX, IDX_LBL_MAGIC
    JNE lbl_hdr_bad

    ADD SI, 4
    CALL ReadBigEndian32        ; Item count (1..65535)
    CMP DX, 0
    JNE lbl_hdr_bad
    CMP AX, 0
    JE  lbl_hdr_bad

    POP SI
    POP DX
    POP CX
    RET

lbl_hdr_bad:
    JMP ErrIdxHeader

ReadVerifyLabelHeader ENDP


; ---------------------------------------------------------
; OpenTestFiles / CloseTestFiles
; ---------------------------------------------------------
OpenTestFiles PROC

    PUSH AX
    PUSH BX
    PUSH DX

    LEA DX, path_tst_img
    CALL OpenFileRead
    MOV tst_img_handle, AX
    MOV BX, AX
    CALL ReadVerifyImageHeader
    MOV tst_item_count, AX

    LEA DX, path_tst_lbl
    CALL OpenFileRead
    MOV tst_lbl_handle, AX
    MOV BX, AX
    CALL ReadVerifyLabelHeader
    CMP AX, tst_item_count
    JE  tst_cnt_ok
    JMP ErrIdxHeader
tst_cnt_ok:
    MOV AX, tst_img_handle
    MOV active_img_hdl, AX
    MOV AX, tst_lbl_handle
    MOV active_lbl_hdl, AX

    POP DX
    POP BX
    POP AX
    RET

OpenTestFiles ENDP


CloseTestFiles PROC

    PUSH BX
    MOV BX, tst_img_handle
    CALL CloseFile
    MOV tst_img_handle, 0
    MOV BX, tst_lbl_handle
    CALL CloseFile
    MOV tst_lbl_handle, 0
    POP BX
    RET

CloseTestFiles ENDP


; ---------------------------------------------------------
; ScanTestLabels: Select first 20/class digit 0..9 indices
;                 from TSTLBL.IDX
; ---------------------------------------------------------
ScanTestLabels PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    XOR BX, BX
    MOV CX, NUM_CLASSES
scan_tst_zero_cnt:
    MOV tst_cls_cnt[BX], 0
    INC BX
    LOOP scan_tst_zero_cnt

    MOV tst_done_cls, 0
    MOV scan_idx, 0

scan_tst_read:
    MOV AH, 3FH
    MOV BX, tst_lbl_handle
    MOV CX, LBL_CHUNK_SIZE
    LEA DX, lbl_chunk
    INT 21H
    JNC scan_tst_cf_ok
    JMP ErrReadFile
scan_tst_cf_ok:
    CMP AX, 0
    JNE scan_tst_got_bytes
    JMP ErrIdxCount
scan_tst_got_bytes:
    MOV CX, AX
    LEA SI, lbl_chunk

scan_tst_byte:
    MOV AX, scan_idx
    CMP AX, tst_item_count
    JB  scan_tst_idx_ok
    JMP ErrIdxCount
scan_tst_idx_ok:
    MOV AL, [SI]
    CMP AL, NUM_CLASSES
    JAE scan_tst_next

    XOR AH, AH
    MOV BX, AX                  ; BX = digit (0..9)
    CMP tst_cls_cnt[BX], TEST_PER_CLASS
    JAE scan_tst_next

    PUSH CX
    MOV AX, BX
    MOV CX, TEST_PER_CLASS
    MUL CX
    XOR CH, CH
    MOV CL, tst_cls_cnt[BX]
    ADD AX, CX
    SHL AX, 1
    MOV DI, AX
    MOV AX, scan_idx
    MOV test_idx[DI], AX
    INC tst_cls_cnt[BX]
    CMP tst_cls_cnt[BX], TEST_PER_CLASS
    JNE scan_tst_pop
    INC tst_done_cls
scan_tst_pop:
    POP CX

scan_tst_next:
    INC scan_idx
    CMP tst_done_cls, NUM_CLASSES
    JAE scan_tst_done

    INC SI
    DEC CX
    JZ  scan_tst_chunk_end
    JMP scan_tst_byte

scan_tst_chunk_end:
    JMP scan_tst_read

scan_tst_done:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

ScanTestLabels ENDP


; ---------------------------------------------------------
; EnsureTestIndices: Populate test_idx once from TSTLBL.IDX
; ---------------------------------------------------------
EnsureTestIndices PROC

    CMP tst_idx_ready, 0
    JNE etsi_done
    CALL OpenTestFiles
    CALL ScanTestLabels
    CALL CloseTestFiles
    MOV tst_idx_ready, 1
etsi_done:
    RET

EnsureTestIndices ENDP


; ---------------------------------------------------------
; LoadMNISTSample: Load one 28x28 image and label into raw_image
; Inputs:
;   AX = sample index inside active_img_hdl / active_lbl_hdl
; Outputs:
;   'raw_image' filled (784 bytes)
;   AX = digit label (0..9)
; Preserves:
;   BX, CX, DX, SI, DI
; ---------------------------------------------------------
LoadMNISTSample PROC

    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV SI, AX                  ; Save sample_idx

    ; Seek and read 28x28 image: offset = 16 + sample_idx * 784
    MOV DX, RAW_ELEMS
    MUL DX                      ; DX:AX = sample_idx * 784
    ADD AX, IDX_IMG_HDR_SZ
    ADC DX, 0
    MOV CX, DX
    MOV DX, AX
    MOV BX, active_img_hdl
    CALL SeekFile

    MOV CX, RAW_ELEMS
    LEA DX, raw_image
    CALL ReadExact

    ; Seek and read 1-byte label: offset = 8 + sample_idx
    MOV AX, SI
    XOR DX, DX
    ADD AX, IDX_LBL_HDR_SZ
    ADC DX, 0
    MOV CX, DX
    MOV DX, AX
    MOV BX, active_lbl_hdl
    CALL SeekFile

    MOV CX, 1
    LEA DX, sample_label
    CALL ReadExact

    ; Validate label byte (0..9) and return in AX
    XOR AH, AH
    MOV AL, sample_label
    CMP AL, NUM_CLASSES
    JB  load_done
    JMP ErrIdxHeader

load_done:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    RET

LoadMNISTSample ENDP


; ---------------------------------------------------------
; CloseBmpHandle: Close bmp_handle if open (!= INVALID_HANDLE)
; Outputs: CF = 1 if DOS close failed
; Preserves: AX, BX
; ---------------------------------------------------------
CloseBmpHandle PROC

    PUSH AX
    PUSH BX

    MOV BX, bmp_handle
    CMP BX, INVALID_HANDLE
    JE  cbh_not_open

    MOV AH, 3EH
    INT 21H
    MOV bmp_handle, INVALID_HANDLE
    JMP SHORT cbh_done

cbh_not_open:
    CLC

cbh_done:
    POP BX
    POP AX
    RET

CloseBmpHandle ENDP


; ---------------------------------------------------------
; LoadBMP: Read and validate an uncompressed 8-bit grayscale
;          28x28 BMP file into 'raw_image' (top-to-bottom).
; Supports:
;   - Standard BITMAPINFOHEADER (biSize = 40)
;   - Width = 28, Height = +28 (bottom-up) or -28 (top-down)
;   - biPlanes = 1, biBitCount = 8, biCompression = BI_RGB (0)
;   - Grayscale identity palette (B=i, G=i, R=i)
;   - Pixel data offset bfOffBits from BITMAPFILEHEADER
;   - 4-byte scanline row padding
; Inputs:
;   DX = offset of ASCIIZ BMP filename
; Outputs:
;   CF = 0 on success ('raw_image' populated with 784 bytes)
;   CF = 1 on error (clear error message printed, handle closed)
; Preserves:
;   AX, BX, CX, DX, SI, DI
; ---------------------------------------------------------
LoadBMP PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV bmp_handle, INVALID_HANDLE

    ; Open BMP file in read-only mode
    MOV AX, 3D00H
    INT 21H
    JNC bmp_opened
    LEA DX, msg_err_bmp_open
    JMP bmp_fail_no_close

bmp_opened:
    MOV bmp_handle, AX
    MOV BX, AX

    ; Determine actual file size via seek to EOF (4202H)
    MOV AX, 4202H
    XOR CX, CX
    XOR DX, DX
    INT 21H
    JC  bmp_err_read_jmp

    MOV bmp_file_sz_lo, AX
    MOV bmp_file_sz_hi, DX

    CMP DX, 0
    JNE bmp_sz_hdr_ok
    CMP AX, BMP_TOTAL_HDR_SZ
    JAE bmp_sz_hdr_ok
    JMP bmp_err_hdr_jmp

bmp_err_read_jmp:
    JMP bmp_err_read

bmp_err_hdr_jmp:
    JMP bmp_err_hdr

bmp_sz_hdr_ok:
    ; Rewind to file start and read 54-byte BMP headers
    MOV AX, 4200H
    XOR CX, CX
    XOR DX, DX
    INT 21H
    JC  bmp_err_read_jmp

    MOV AH, 3FH
    MOV CX, BMP_TOTAL_HDR_SZ
    LEA DX, bmp_header
    INT 21H
    JC  bmp_err_read_jmp
    CMP AX, BMP_TOTAL_HDR_SZ
    JNE bmp_err_read_jmp

    ; Validate BITMAPFILEHEADER: bfType == 'BM' (4D42H)
    CMP WORD PTR bmp_header[0], BMP_SIGNATURE
    JE  bmp_sig_ok
    JMP bmp_err_sig

bmp_sig_ok:
    ; Save pixel data offset bfOffBits (DWORD at offset 10)
    MOV AX, WORD PTR bmp_header[10]
    MOV bmp_off_lo, AX
    MOV AX, WORD PTR bmp_header[12]
    MOV bmp_off_hi, AX

    ; Validate BITMAPINFOHEADER: biSize == 40
    CMP WORD PTR bmp_header[16], 0
    JNE bmp_err_hdr_jmp
    CMP WORD PTR bmp_header[14], BMP_INFO_HDR_SZ
    JNE bmp_err_hdr_jmp

    ; Validate biWidth == 28
    CMP WORD PTR bmp_header[20], 0
    JNE bmp_err_dim_jmp
    CMP WORD PTR bmp_header[18], RAW_SIZE
    JNE bmp_err_dim_jmp

    ; Validate biHeight == +28 (bottom-up) or -28 (top-down)
    MOV AX, WORD PTR bmp_header[22]
    MOV DX, WORD PTR bmp_header[24]
    CMP DX, 0
    JNE bmp_chk_topdown
    CMP AX, RAW_SIZE
    JNE bmp_err_dim_jmp

    ; Bottom-up: first row in file is image row 27
    LEA AX, raw_image
    ADD AX, (RAW_SIZE - 1) * RAW_SIZE
    MOV bmp_row_dest, AX
    MOV AX, -RAW_SIZE
    MOV bmp_row_step, AX
    JMP SHORT bmp_height_ok

bmp_chk_topdown:
    CMP DX, 0FFFFH
    JNE bmp_err_dim_jmp
    CMP AX, -RAW_SIZE
    JNE bmp_err_dim_jmp

    ; Top-down: first row in file is image row 0
    LEA AX, raw_image
    MOV bmp_row_dest, AX
    MOV bmp_row_step, RAW_SIZE
    JMP SHORT bmp_height_ok

bmp_err_dim_jmp:
    JMP bmp_err_dim

bmp_height_ok:
    ; Validate biPlanes == 1
    CMP WORD PTR bmp_header[26], 1
    JE  bmp_planes_ok
    JMP bmp_err_hdr

bmp_planes_ok:

    ; Validate biBitCount == 8 and biCompression == BI_RGB (0)
    CMP WORD PTR bmp_header[28], 8
    JNE bmp_err_bpp_jmp
    CMP WORD PTR bmp_header[30], BMP_BI_RGB
    JNE bmp_err_bpp_jmp
    CMP WORD PTR bmp_header[32], 0
    JNE bmp_err_bpp_jmp
    JMP SHORT bmp_fmt_ok

bmp_err_bpp_jmp:
    JMP bmp_err_bpp

bmp_fmt_ok:
    ; Validate biClrUsed (0 -> 256, else 1..256)
    CMP WORD PTR bmp_header[48], 0
    JNE bmp_err_pal_jmp
    MOV AX, WORD PTR bmp_header[46]
    CMP AX, 0
    JNE bmp_clr_nonzero
    MOV AX, BMP_PAL_MAX
    JMP SHORT bmp_clr_ok

bmp_clr_nonzero:
    CMP AX, BMP_PAL_MAX
    JBE bmp_clr_ok

bmp_err_pal_jmp:
    JMP bmp_err_pal

bmp_clr_ok:
    MOV bmp_pal_count, AX

    ; Ensure bfOffBits >= 54 + bmp_pal_count * 4
    SHL AX, 1
    SHL AX, 1
    ADD AX, BMP_TOTAL_HDR_SZ
    CMP bmp_off_hi, 0
    JNE bmp_off_hdr_ok
    CMP bmp_off_lo, AX
    JB  bmp_err_pal_jmp

bmp_off_hdr_ok:
    ; Compute 4-byte aligned row stride: ((width + 3) AND 0FFFCH)
    MOV AX, RAW_SIZE
    ADD AX, 3
    AND AX, 0FFFCH
    MOV bmp_row_stride, AX

    ; Check bfOffBits + row_stride * 28 <= file_size
    MOV BX, RAW_SIZE
    MUL BX                      ; DX:AX = total pixel data bytes
    ADD AX, bmp_off_lo
    ADC DX, bmp_off_hi
    JC  bmp_err_data_jmp
    CMP DX, bmp_file_sz_hi
    JA  bmp_err_data_jmp
    JB  bmp_bounds_ok
    CMP AX, bmp_file_sz_lo
    JBE bmp_bounds_ok

bmp_err_data_jmp:
    JMP bmp_err_data

bmp_bounds_ok:
    ; Read and validate grayscale identity palette (RGBQUAD: B=i, G=i, R=i)
    XOR SI, SI                  ; Palette entry index i

bmp_pal_chunk_loop:
    MOV AX, bmp_pal_count
    SUB AX, SI
    JZ  bmp_pal_done

    CMP AX, 64                  ; Read up to 64 RGBQUAD entries (256 bytes)
    JBE bmp_pal_cnt_ok
    MOV AX, 64

bmp_pal_cnt_ok:
    MOV DI, AX                  ; Entries in this chunk
    SHL AX, 1
    SHL AX, 1                   ; Byte count = entries * 4
    MOV CX, AX

    MOV AH, 3FH
    MOV BX, bmp_handle
    LEA DX, bmp_pal_buf
    INT 21H
    JC  bmp_pal_read_bad
    CMP AX, CX
    JE  bmp_pal_read_ok

bmp_pal_read_bad:
    JMP bmp_err_read

bmp_pal_read_ok:
    LEA BX, bmp_pal_buf
    MOV CX, DI

bmp_pal_entry_loop:
    MOV AX, SI
    CMP BYTE PTR [BX], AL       ; rgbBlue == i
    JNE bmp_pal_bad
    CMP BYTE PTR [BX + 1], AL   ; rgbGreen == i
    JNE bmp_pal_bad
    CMP BYTE PTR [BX + 2], AL   ; rgbRed == i
    JNE bmp_pal_bad
    ADD BX, 4
    INC SI
    LOOP bmp_pal_entry_loop
    JMP SHORT bmp_pal_chunk_loop

bmp_pal_bad:
    JMP bmp_err_pal

bmp_pal_done:
    ; Seek to pixel-data offset from BITMAPFILEHEADER
    MOV AX, 4200H
    MOV BX, bmp_handle
    MOV CX, bmp_off_hi
    MOV DX, bmp_off_lo
    INT 21H
    JC  bmp_err_data_jmp

    ; Read 28 scanline rows into raw_image (honoring row order & padding)
    CLD
    MOV DI, bmp_row_dest
    MOV CX, RAW_SIZE

bmp_row_loop:
    PUSH CX
    MOV AH, 3FH
    MOV BX, bmp_handle
    MOV CX, bmp_row_stride
    LEA DX, bmp_row_buf
    INT 21H
    JC  bmp_row_bad
    CMP AX, bmp_row_stride
    JE  bmp_row_ok

bmp_row_bad:
    POP CX
    JMP SHORT bmp_err_data

bmp_row_ok:
    ; If palette has fewer than 256 entries, verify pixel indices < bmp_pal_count
    CMP bmp_pal_count, BMP_PAL_MAX
    JAE bmp_row_copy

    LEA SI, bmp_row_buf
    MOV CX, RAW_SIZE
    MOV DX, bmp_pal_count

bmp_pix_chk:
    LODSB
    CMP AL, DL
    JB  bmp_pix_ok
    POP CX
    JMP SHORT bmp_err_pal

bmp_pix_ok:
    LOOP bmp_pix_chk

bmp_row_copy:
    PUSH ES
    PUSH DS
    POP ES
    LEA SI, bmp_row_buf
    MOV DX, DI
    MOV CX, RAW_SIZE
    REP MOVSB
    MOV DI, DX
    POP ES

    ADD DI, bmp_row_step
    POP CX
    LOOP bmp_row_loop

    ; Close BMP file handle cleanly
    CALL CloseBmpHandle
    JC  bmp_err_read
    CLC
    JMP SHORT bmp_ret

bmp_err_sig:
    LEA DX, msg_err_bmp_sig
    JMP SHORT bmp_fail

bmp_err_hdr:
    LEA DX, msg_err_bmp_hdr
    JMP SHORT bmp_fail

bmp_err_dim:
    LEA DX, msg_err_bmp_dim
    JMP SHORT bmp_fail

bmp_err_bpp:
    LEA DX, msg_err_bmp_bpp
    JMP SHORT bmp_fail

bmp_err_pal:
    LEA DX, msg_err_bmp_pal
    JMP SHORT bmp_fail

bmp_err_data:
    LEA DX, msg_err_bmp_data
    JMP SHORT bmp_fail

bmp_err_read:
    LEA DX, msg_err_bmp_read

bmp_fail:
    CALL CloseBmpHandle

bmp_fail_no_close:
    CALL PrintString
    STC

bmp_ret:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

LoadBMP ENDP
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
; =========================================================
; VGA.INC - Shared VGA Mode 13h (320x200x256) Primitives
; =========================================================
; Provides palette setup, clipped rectangle/border drawing,
; byte grid rendering, Mode 13h BIOS text/number output,
; and the Predict Image screen.
;
; All procedures use strict 8086 instructions, preserve
; modified registers, and restore ES before returning.
; =========================================================

; ---------------------------------------------------------
; VgaInitPalette: Program 64 grayscale + 8 UI accent colors
;   0..63  -> linear grayscale (i, i, i)
;   64..71 -> UI accent colors from vga_accent_pal
; Preserves: AX, BX, CX, DX, SI
; ---------------------------------------------------------
VgaInitPalette PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV DX, 03C8H
    XOR AL, AL
    OUT DX, AL

    MOV DX, 03C9H
    XOR BL, BL
    MOV CX, 64

vga_pal_gray_loop:
    MOV AL, BL
    OUT DX, AL
    OUT DX, AL
    OUT DX, AL
    INC BL
    LOOP vga_pal_gray_loop

    LEA SI, vga_accent_pal
    MOV CX, 24

vga_pal_ui_loop:
    MOV AL, [SI]
    OUT DX, AL
    INC SI
    LOOP vga_pal_ui_loop

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaInitPalette ENDP


; ---------------------------------------------------------
; VgaEnterMode13: Switch to 320x200x256 Mode 13h & init DAC
; Preserves: AX, BX, CX, DX
; ---------------------------------------------------------
VgaEnterMode13 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    MOV AX, 0013H
    INT 10H
    CALL VgaInitPalette

    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaEnterMode13 ENDP


; ---------------------------------------------------------
; VgaExitToText: Restore standard 80x25 DOS text Mode 03h
; Preserves: AX, BX, CX, DX
; ---------------------------------------------------------
VgaExitToText PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    MOV AX, 0003H
    INT 10H

    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaExitToText ENDP


; ---------------------------------------------------------
; VgaClearScreen: Fill 320x200 VGA framebuffer with color AL
; Inputs: AL = palette color
; Preserves: AX, CX, DI, ES
; ---------------------------------------------------------
VgaClearScreen PROC

    PUSH AX
    PUSH CX
    PUSH DI
    PUSH ES

    MOV AH, AL
    MOV CX, VGA_SEG
    MOV ES, CX
    XOR DI, DI
    MOV CX, 32000
    CLD
    REP STOSW

    POP ES
    POP DI
    POP CX
    POP AX
    RET

VgaClearScreen ENDP


; ---------------------------------------------------------
; VgaFillRect: Draw clipped filled rectangle in Mode 13h
; Inputs:
;   AX = x, BX = y, CX = width, DX = height, BP = color (low byte)
; Preserves: AX, BX, CX, DX, SI, DI, BP, ES
; ---------------------------------------------------------
VgaFillRect PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP
    PUSH ES

    CMP CX, 0
    JLE vga_fr_done_jmp
    CMP DX, 0
    JLE vga_fr_done_jmp

    ; Clip X to [0, VGA_WIDTH)
    CMP AX, 0
    JGE vga_fr_x_nonneg
    ADD CX, AX
    JLE vga_fr_done_jmp
    XOR AX, AX

vga_fr_x_nonneg:
    CMP AX, VGA_WIDTH
    JAE vga_fr_done_jmp
    MOV SI, AX
    ADD SI, CX
    CMP SI, VGA_WIDTH
    JBE vga_fr_x_ok
    MOV CX, VGA_WIDTH
    SUB CX, AX

vga_fr_x_ok:
    ; Clip Y to [0, VGA_HEIGHT)
    CMP BX, 0
    JGE vga_fr_y_nonneg
    ADD DX, BX
    JLE vga_fr_done_jmp
    XOR BX, BX

vga_fr_y_nonneg:
    CMP BX, VGA_HEIGHT
    JAE vga_fr_done_jmp
    MOV SI, BX
    ADD SI, DX
    CMP SI, VGA_HEIGHT
    JBE vga_fr_y_ok
    MOV DX, VGA_HEIGHT
    SUB DX, BX
    JMP SHORT vga_fr_y_ok

vga_fr_done_jmp:
    JMP SHORT vga_fr_done

vga_fr_y_ok:
    ; Save width in SI; compute DI = y * 320 + x = (y << 8) + (y << 6) + x
    MOV SI, CX
    MOV DI, BX
    MOV CL, 6
    SHL DI, CL
    MOV BH, BL
    XOR BL, BL
    ADD DI, BX
    ADD DI, AX

    MOV AX, VGA_SEG
    MOV ES, AX
    MOV AX, BP
    CLD

vga_fr_row_loop:
    PUSH DI
    MOV CX, SI
    REP STOSB
    POP DI
    ADD DI, VGA_WIDTH
    DEC DX
    JNZ vga_fr_row_loop

vga_fr_done:
    POP ES
    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaFillRect ENDP


; ---------------------------------------------------------
; VgaDrawBorder: Draw 1px rectangle outline around (x, y, w, h)
; Inputs:
;   AX = x, BX = y, CX = width, DX = height, BP = color (low byte)
; Preserves: AX, BX, CX, DX, SI, DI, BP
; ---------------------------------------------------------
VgaDrawBorder PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    CMP CX, 0
    JLE vga_db_done
    CMP DX, 0
    JLE vga_db_done

    ; Top edge: (x, y, w, 1)
    PUSH DX
    MOV DX, 1
    CALL VgaFillRect
    POP DX

    ; Bottom edge: (x, y + h - 1, w, 1)
    CMP DX, 1
    JBE vga_db_sides
    PUSH BX
    PUSH DX
    ADD BX, DX
    DEC BX
    MOV DX, 1
    CALL VgaFillRect
    POP DX
    POP BX

vga_db_sides:
    ; Left edge: (x, y, 1, h)
    PUSH CX
    MOV CX, 1
    CALL VgaFillRect
    POP CX

    ; Right edge: (x + w - 1, y, 1, h)
    CMP CX, 1
    JBE vga_db_done
    ADD AX, CX
    DEC AX
    MOV CX, 1
    CALL VgaFillRect

vga_db_done:
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaDrawBorder ENDP


; ---------------------------------------------------------
; VgaDrawByteGrid: Render N x N unsigned byte grid (0..255)
; Inputs:
;   SI = offset of byte grid (N*N bytes)
;   AX = x0, BX = y0, CX = N, DX = scale
; Preserves: AX, BX, CX, DX, SI, DI, BP
; ---------------------------------------------------------
VgaDrawByteGrid PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    MOV vga_grid_x0, AX
    MOV vga_grid_y0, BX
    MOV vga_grid_n, CX
    MOV vga_grid_scale, DX

    MOV vga_cur_y, BX
    MOV DI, CX

vga_bg_row_loop:
    MOV AX, vga_grid_x0
    MOV vga_cur_x, AX
    MOV CX, vga_grid_n

vga_bg_col_loop:
    MOV AL, [SI]
    INC SI
    XOR AH, AH
    SHR AL, 1
    SHR AL, 1
    MOV BP, AX

    PUSH CX
    MOV AX, vga_cur_x
    MOV BX, vga_cur_y
    MOV CX, vga_grid_scale
    MOV DX, CX
    CALL VgaFillRect
    POP CX

    MOV AX, vga_grid_scale
    ADD vga_cur_x, AX
    LOOP vga_bg_col_loop

    MOV AX, vga_grid_scale
    ADD vga_cur_y, AX
    DEC DI
    JNZ vga_bg_row_loop

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaDrawByteGrid ENDP


; ---------------------------------------------------------
; VgaSetCursor: Set Mode 13h BIOS text cursor (row DH, col DL)
; Preserves: AX, BX, DX
; ---------------------------------------------------------
VgaSetCursor PROC

    PUSH AX
    PUSH BX

    MOV AH, 02H
    XOR BH, BH
    INT 10H

    POP BX
    POP AX
    RET

VgaSetCursor ENDP


; ---------------------------------------------------------
; VgaPrintChar: Print character AL in color BL at cursor
; Preserves: AX, BX
; ---------------------------------------------------------
VgaPrintChar PROC

    PUSH AX
    PUSH BX

    MOV AH, 0EH
    XOR BH, BH
    INT 10H

    POP BX
    POP AX
    RET

VgaPrintChar ENDP


; ---------------------------------------------------------
; VgaDrawTextCur: Print ASCIIZ/'$' string at current cursor
; Inputs:
;   SI = string offset, BL = color
; Preserves: AX, BX, DX, SI
; ---------------------------------------------------------
VgaDrawTextCur PROC

    PUSH AX
    PUSH SI

vga_dtc_loop:
    MOV AL, [SI]
    CMP AL, 0
    JE  vga_dtc_done
    CMP AL, '$'
    JE  vga_dtc_done
    CALL VgaPrintChar
    INC SI
    JMP SHORT vga_dtc_loop

vga_dtc_done:
    POP SI
    POP AX
    RET

VgaDrawTextCur ENDP


; ---------------------------------------------------------
; VgaDrawTextAt: Print ASCIIZ or '$'-terminated string at (DH, DL)
; Inputs:
;   SI = string offset, DH = row (0..24), DL = col (0..39), BL = color
; Preserves: AX, BX, DX, SI
; ---------------------------------------------------------
VgaDrawTextAt PROC

    CALL VgaSetCursor
    CALL VgaDrawTextCur
    RET

VgaDrawTextAt ENDP


; ---------------------------------------------------------
; VgaPrintNum32: Print signed 32-bit integer DX:AX in color BL
; Preserves: AX, BX, CX, DX, SI, DI
; ---------------------------------------------------------
VgaPrintNum32 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    TEST DX, DX
    JNS vga_p32_pos

    PUSH AX
    PUSH DX
    MOV AL, '-'
    CALL VgaPrintChar
    POP DX
    POP AX

    NEG AX
    ADC DX, 0
    NEG DX

vga_p32_pos:
    XOR CX, CX
    MOV DI, 10

vga_p32_div:
    MOV SI, AX
    MOV AX, DX
    XOR DX, DX
    DIV DI
    XCHG AX, SI
    DIV DI
    PUSH DX
    INC CX
    MOV DX, SI

    PUSH AX
    OR  AX, DX
    POP AX
    JNE vga_p32_div

vga_p32_print:
    POP AX
    ADD AL, '0'
    CALL VgaPrintChar
    LOOP vga_p32_print

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaPrintNum32 ENDP


; ---------------------------------------------------------
; VgaPrintNum16: Print unsigned 16-bit integer AX in color BL
; Preserves: AX, BX, CX, DX, SI, DI
; ---------------------------------------------------------
VgaPrintNum16 PROC

    PUSH DX
    XOR DX, DX
    CALL VgaPrintNum32
    POP DX
    RET

VgaPrintNum16 ENDP


; ---------------------------------------------------------
; VgaShowPredictScreen: Mode 13h Predict Image View
; Inputs:
;   AX = predicted digit (0..9)
;   Uses raw_image, score_lo, score_hi
; Preserves: AX, BX, CX, DX, SI, BP
; ---------------------------------------------------------
VgaShowPredictScreen PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH BP

    MOV vga_pred_cls, AX

    XOR AL, AL
    CALL VgaClearScreen

    ; Header: Row 1, Col 10
    LEA SI, msg_vga_pred_hdr
    MOV DH, 1
    MOV DL, 10
    MOV BL, COL_YELLOW
    CALL VgaDrawTextAt

    ; Cyan 1px border around 140x140 image
    MOV AX, 89
    MOV BX, 19
    MOV CX, 142
    MOV DX, 142
    MOV BP, COL_CYAN
    CALL VgaDrawBorder

    ; Render raw_image (28x28 @ scale 5 = 140x140) at (90, 20)
    LEA SI, raw_image
    MOV AX, 90
    MOV BX, 20
    MOV CX, RAW_SIZE
    MOV DX, 5
    CALL VgaDrawByteGrid

    ; Predicted Digit at Row 21, Col 10
    LEA SI, msg_vga_pred_lbl
    MOV DH, 21
    MOV DL, 10
    MOV BL, 63
    CALL VgaDrawTextAt

    MOV AX, vga_pred_cls
    ADD AL, '0'
    MOV BL, COL_GREEN
    CALL VgaPrintChar

    ; Score at Row 22, Col 10
    LEA SI, msg_vga_score_lbl
    MOV DH, 22
    MOV DL, 10
    MOV BL, 63
    CALL VgaDrawTextAt

    MOV AX, score_lo
    MOV DX, score_hi
    MOV BL, COL_YELLOW
    CALL VgaPrintNum32

    ; Prompt at Row 24, Col 6
    LEA SI, msg_vga_press_key
    MOV DH, 24
    MOV DL, 6
    MOV BL, COL_CYAN
    CALL VgaDrawTextAt

    ; Wait for any keypress
    XOR AH, AH
    INT 16H

    POP BP
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VgaShowPredictScreen ENDP
; =========================================================
; VIZ.INC - 3-Stage Neural Network Visualizer (Mode 13h)
; =========================================================
; Interactive Mode 13h viewer for INT8 10-class (0-9) network:
;   Stage 1/3: Raw 28x28 vs 2x2 AvgPool 14x14 (0..15)
;   Stage 2/3: Hidden Layer (100 ReLU neurons as 10x10 grid)
;   Stage 3/3: Output Logits (0-9 bar chart) + Prediction
;
; Navigation: [Any forward key] Next, [B]/Backspace Back, [ESC] Exit
; =========================================================

; ---------------------------------------------------------
; VizStage1: Raw 28x28 (4x) vs AvgPool 14x14 (8x)
; ---------------------------------------------------------
VizStage1 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    XOR AL, AL
    CALL VgaClearScreen

    LEA SI, msg_viz_s1_hdr
    MOV DH, 1
    MOV DL, 4
    MOV BL, COL_YELLOW
    CALL VgaDrawTextAt

    MOV BL, 63
    MOV DH, 4
    LEA SI, msg_viz_raw_lbl
    MOV DL, 6
    CALL VgaDrawTextAt

    LEA SI, msg_viz_pool_lbl
    MOV DL, 24
    CALL VgaDrawTextAt

    ; Left: raw_image (28x28 @ scale 4 = 112x112) at (24, 44)
    MOV AX, 23
    MOV BX, 43
    MOV CX, 114
    MOV DX, 114
    MOV BP, COL_CYAN
    CALL VgaDrawBorder

    LEA SI, raw_image
    MOV AX, 24
    MOV BX, 44
    MOV CX, RAW_SIZE
    MOV DX, 4
    CALL VgaDrawByteGrid

    ; Right: pooled_in[0..195] (14x14 @ scale 8 = 112x112) at (184, 44)
    MOV AX, 183
    MOV BX, 43
    MOV CX, 114
    MOV DX, 114
    MOV BP, COL_CYAN
    CALL VgaDrawBorder

    LEA SI, pooled_in
    MOV AX, 44
    MOV vga_cur_y, AX
    MOV DI, POOL_DIM

viz_s1_row:
    MOV AX, 184
    MOV vga_cur_x, AX
    MOV CX, POOL_DIM

viz_s1_col:
    MOV AL, [SI]
    INC SI
    XOR AH, AH
    CMP AL, 0
    JE  viz_s1_zero

    SHL AX, 1
    SHL AX, 1
    ADD AX, 16
    CMP AX, 63
    JBE viz_s1_draw
    MOV AX, 63
    JMP SHORT viz_s1_draw

viz_s1_zero:
    XOR AX, AX

viz_s1_draw:
    MOV BP, AX
    PUSH CX
    MOV AX, vga_cur_x
    MOV BX, vga_cur_y
    MOV CX, 8
    MOV DX, 8
    CALL VgaFillRect
    POP CX

    ADD vga_cur_x, 8
    LOOP viz_s1_col

    ADD vga_cur_y, 8
    DEC DI
    JNZ viz_s1_row

    LEA SI, msg_viz_nav
    MOV DH, 23
    MOV DL, 3
    MOV BL, COL_CYAN
    CALL VgaDrawTextAt

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VizStage1 ENDP


; ---------------------------------------------------------
; VizStage2: Hidden Layer (100 ReLU neurons as 10x10 heatmap)
; ---------------------------------------------------------
VizStage2 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    XOR AL, AL
    CALL VgaClearScreen
    MOV viz_active_cnt, 0

    LEA SI, msg_viz_s2_hdr
    MOV DH, 1
    MOV DL, 5
    MOV BL, COL_YELLOW
    CALL VgaDrawTextAt

    ; Centered 10x10 grid: 12px pitch, 11x11 cells -> (100, 36), border (99, 35, 121, 121)
    MOV AX, 99
    MOV BX, 35
    MOV CX, 121
    MOV DX, 121
    MOV BP, COL_CYAN
    CALL VgaDrawBorder

    LEA SI, hidden_act
    MOV AX, 36
    MOV vga_cur_y, AX
    MOV DI, 10

viz_s2_row:
    MOV AX, 100
    MOV vga_cur_x, AX
    MOV CX, 10

viz_s2_col:
    MOV AL, [SI]
    INC SI
    XOR AH, AH
    CMP AL, 0
    JLE viz_s2_inactive

    INC viz_active_cnt
    SHR AL, 1
    ADD AX, 16
    CMP AX, 63
    JBE viz_s2_draw
    MOV AX, 63
    JMP SHORT viz_s2_draw

viz_s2_inactive:
    MOV AX, COL_SLATE

viz_s2_draw:
    MOV BP, AX
    PUSH CX
    MOV AX, vga_cur_x
    MOV BX, vga_cur_y
    MOV CX, 11
    MOV DX, 11
    CALL VgaFillRect
    POP CX

    ADD vga_cur_x, 12
    LOOP viz_s2_col

    ADD vga_cur_y, 12
    DEC DI
    JNZ viz_s2_row

    ; Active neuron counter at Row 21, Col 9
    LEA SI, msg_viz_act_hid
    MOV DH, 21
    MOV DL, 9
    MOV BL, 63
    CALL VgaDrawTextAt

    MOV AX, viz_active_cnt
    MOV BL, COL_CYAN
    CALL VgaPrintNum16

    LEA SI, msg_viz_of100
    MOV BL, 63
    CALL VgaDrawTextCur

    LEA SI, msg_viz_nav
    MOV DH, 23
    MOV DL, 3
    MOV BL, COL_CYAN
    CALL VgaDrawTextAt

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VizStage2 ENDP


; ---------------------------------------------------------
; VizStage3: Output Logits (0-9) Horizontal Bar Chart
; ---------------------------------------------------------
VizStage3 PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP

    XOR AL, AL
    CALL VgaClearScreen

    LEA SI, msg_viz_s3_hdr
    MOV DH, 1
    MOV DL, 5
    MOV BL, COL_YELLOW
    CALL VgaDrawTextAt

    ; Pass 1: find maximum positive 32-bit logit across classes 0..9
    MOV viz_max_lo, 0
    MOV viz_max_hi, 0
    XOR SI, SI

viz_s3_max_loop:
    MOV AX, scores_lo[SI]
    MOV DX, scores_hi[SI]
    CMP DX, 0
    JL  viz_s3_max_next
    CMP DX, viz_max_hi
    JL  viz_s3_max_next
    JG  viz_s3_max_take
    CMP AX, viz_max_lo
    JBE viz_s3_max_next

viz_s3_max_take:
    MOV viz_max_lo, AX
    MOV viz_max_hi, DX

viz_s3_max_next:
    ADD SI, 2
    CMP SI, NUM_CLASSES * 2
    JB  viz_s3_max_loop

    ; Scale max down so viz_max_lo <= 360 (prevents 16-bit MUL overflow on * 180)
    MOV viz_shift_cnt, 0

viz_s3_shift_max:
    CMP viz_max_hi, 0
    JA  viz_s3_do_shift
    CMP viz_max_lo, 360
    JBE viz_s3_bars_start

viz_s3_do_shift:
    SHR viz_max_hi, 1
    RCR viz_max_lo, 1
    INC viz_shift_cnt
    JMP SHORT viz_s3_shift_max

viz_s3_bars_start:
    XOR DI, DI                  ; Digit 0..9

viz_s3_bar_row:
    ; Digit label at Row (4 + DI), Col 2
    MOV DX, DI
    MOV DH, DL
    ADD DH, 4
    MOV DL, 2
    CALL VgaSetCursor

    MOV BL, 63
    CMP DI, pred_class
    JNE viz_s3_lbl_col_ok
    MOV BL, COL_GREEN
viz_s3_lbl_col_ok:
    MOV AX, DI
    ADD AL, '0'
    CALL VgaPrintChar

    ; Compute bar width & color for digit DI
    MOV SI, DI
    SHL SI, 1
    MOV AX, scores_lo[SI]
    MOV DX, scores_hi[SI]

    CMP DX, 0
    JL  viz_s3_nonpos
    JNE viz_s3_pos
    OR  AX, AX
    JNZ viz_s3_pos

viz_s3_nonpos:
    MOV CX, 2
    MOV BP, COL_SLATE
    JMP SHORT viz_s3_draw_bar

viz_s3_pos:
    MOV CX, viz_shift_cnt
    JCXZ viz_s3_scale_bar
viz_s3_shr_val:
    SHR DX, 1
    RCR AX, 1
    LOOP viz_s3_shr_val

viz_s3_scale_bar:
    CMP viz_max_lo, 0
    JE  viz_s3_min_bar
    MOV CX, 180
    MUL CX
    DIV viz_max_lo
    CMP AX, 2
    JAE viz_s3_w_min_ok
viz_s3_min_bar:
    MOV AX, 2
viz_s3_w_min_ok:
    CMP AX, 180
    JBE viz_s3_w_ok
    MOV AX, 180
viz_s3_w_ok:
    MOV CX, AX
    MOV BP, COL_CYAN
    CMP DI, pred_class
    JNE viz_s3_draw_bar
    MOV BP, COL_GREEN

viz_s3_draw_bar:
    ; Bar at x=30, y=(4+DI)*8 + 1, w=CX, h=6
    MOV AX, DI
    ADD AX, 4
    SHL AX, 1
    SHL AX, 1
    SHL AX, 1
    INC AX
    MOV BX, AX
    MOV AX, 30
    MOV DX, 6
    CALL VgaFillRect

    ; Exact 32-bit logit at Row (4 + DI), Col 28
    MOV DX, DI
    MOV DH, DL
    ADD DH, 4
    MOV DL, 28
    CALL VgaSetCursor

    MOV AX, scores_lo[SI]
    MOV DX, scores_hi[SI]
    MOV BL, COL_LIGHT
    CMP DI, pred_class
    JNE viz_s3_num_col_ok
    MOV BL, COL_GREEN
viz_s3_num_col_ok:
    CALL VgaPrintNum32

    INC DI
    CMP DI, NUM_CLASSES
    JAE viz_s3_bars_done
    JMP viz_s3_bar_row

viz_s3_bars_done:

    ; Summary line at Row 16, Col 4: PREDICTED: X (SCORE: NNN)
    LEA SI, msg_viz_pred_short
    MOV DH, 16
    MOV DL, 4
    MOV BL, 63
    CALL VgaDrawTextAt

    MOV AX, pred_class
    ADD AL, '0'
    MOV BL, COL_GREEN
    CALL VgaPrintChar

    LEA SI, msg_viz_score_par
    MOV BL, 63
    CALL VgaDrawTextCur

    MOV AX, score_lo
    MOV DX, score_hi
    MOV BL, COL_YELLOW
    CALL VgaPrintNum32

    LEA SI, msg_viz_close_par
    MOV BL, 63
    CALL VgaDrawTextCur

    ; Footer at Row 23, Col 3
    LEA SI, msg_viz_ret_menu
    CMP viz_return_mode, 0
    JE  viz_s3_footer_ok
    LEA SI, msg_viz_ret_draw
viz_s3_footer_ok:
    MOV DH, 23
    MOV DL, 3
    MOV BL, COL_CYAN
    CALL VgaDrawTextAt

    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

VizStage3 ENDP


; ---------------------------------------------------------
; VisualizeCurrentForward: Interactive 3-stage viewer
;   Forward: Space / Enter / any non-back key
;   Back:    'b' / 'B' / Backspace / Left Arrow
;   Exit:    ESC (1BH)
; Preserves: AX
; ---------------------------------------------------------
VisualizeCurrentForward PROC

    PUSH AX

    MOV viz_stage, 0

viz_vcf_loop:
    CMP viz_stage, 0
    JNE viz_vcf_chk1
    CALL VizStage1
    JMP SHORT viz_vcf_wait

viz_vcf_chk1:
    CMP viz_stage, 1
    JNE viz_vcf_do2
    CALL VizStage2
    JMP SHORT viz_vcf_wait

viz_vcf_do2:
    CALL VizStage3

viz_vcf_wait:
    XOR AH, AH
    INT 16H

    CMP AL, 1BH
    JE  viz_vcf_done

    CMP AL, 'b'
    JE  viz_vcf_back
    CMP AL, 'B'
    JE  viz_vcf_back
    CMP AL, 08H
    JE  viz_vcf_back
    CMP AL, 0
    JNE viz_vcf_next
    CMP AH, 4BH                 ; Left arrow extended scan code
    JE  viz_vcf_back

viz_vcf_next:
    CMP viz_stage, 2
    JAE viz_vcf_done
    INC viz_stage
    JMP SHORT viz_vcf_loop

viz_vcf_back:
    CMP viz_stage, 0
    JE  viz_vcf_wait
    DEC viz_stage
    JMP SHORT viz_vcf_loop

viz_vcf_done:
    POP AX
    RET

VisualizeCurrentForward ENDP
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

END MAIN
