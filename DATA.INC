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
