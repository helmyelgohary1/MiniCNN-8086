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
