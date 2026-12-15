# MiniCNN — 10-Class Neural Network in Pure 16-Bit 8086 Assembly

An interactive handwritten digit recognition (`0`–`9`) engine implemented from scratch in **strict 16-bit Intel 8086 assembly** (`.MODEL SMALL`, TASM 4.1 / MS-DOS) using pure integer quantized `INT8` arithmetic, VGA Mode `13h` (`320×200×256`) graphics, and DOS `INT 33h` mouse input.

---

## Highlights

- **Pure 16-Bit `.8086` Integer Math:** Zero floating-point instructions, zero FPU/SSE dependencies, and no 32-bit `386+` opcodes — runs inside a standard DOS `.MODEL SMALL` memory footprint (`< 34 KB` total code, data, and stack).
- **High MNIST Accuracy:**
  - **`99.5%` (`199/200`)** on the balanced `200`-image MNIST test split (`20` samples per digit `0–9`; reported as `99%` in integer arithmetic).
  - **`98.95%` (`9,895/10,000`)** across the full `10,000`-image MNIST test set (`TSTIMG.IDX` / `TSTLBL.IDX`).
- **Compact Binary Model (`MODEL.BIN`):** `20,718`-byte quantized `INT8` parameter file validated and streamed directly into static `DATA` buffers (`20,710` weights + `8`-byte header).
- **Interactive VGA Mode `13h` UI:** Custom bitmap/DAC palette (`64` grayscale levels + `8` UI accent colors), enlarged BMP prediction view, 3-stage internal activation/logit inspector, and an interactive mouse drawing pad with aspect-preserving `20×20` bounding-box auto-centering.

---

## Architecture & 8086 Quantization Math

The network implements an `INT8`-quantized multi-layer classifier loaded from `MODEL.BIN`:

```text
Input Image (28x28 uint8, 0..255)
        |
2x2 AvgPool + 4-bit Quantization (POOL.INC)
        |  pooled[k] = (p0 + p1 + p2 + p3) >> 6   [0..15]
        |  append bias input pooled[196] = 16
        v
197 Inputs -> Dense Hidden Layer (197 -> 100) + ReLU (DENSE.INC)
        |  acc = sum_{j=0..196} pooled[j] * w_hidden[i][j]  (signed 16-bit)
        |  if acc <= 0: hidden[i] = 0; else min(acc >> 6, 127)
        |  append bias input hidden[100] = 15
        v
101 Inputs -> Dense Output Layer (101 -> 10) (DENSE.INC)
        |  score[c] = sum_{j=0..100} hidden[j] * w_output[c][j]  (signed 32-bit DX:AX)
        v
10-Class Argmax Classification (PREDICT.INC)
        |
        v
Predicted Digit (0..9) + 32-Bit Signed Logit Score
```

### Fixed-Point & Integer Optimization Notes
- **Bias Scaling:** Both dense layers fold biases directly into matrix multiplication via fixed virtual inputs (`pooled_in[196] = 16` and `hidden_act[100] = 15`).
- **16-Bit Accumulator Safety:** In the hidden layer, `sum(|pooled[j]| * 127)` stays well inside signed 16-bit integer range (`BP`) on typical sparse digit inputs; output logits accumulate into full signed 32-bit `DX:AX` (`ADD` / `ADC` with `CWD`) to avoid overflow.
- **Zero-Activation Skip:** Because ReLU activations and background pixels are frequently zero, `DenseHiddenLayer` and `DenseOutputLayer` bypass `IMUL` on zero inputs (`TEST AL, AL / JZ`) for responsive inference in DOSBox.

### Binary Format (`MODEL.BIN`, `20,718` bytes)
| Offset | Size | Field |
| :--- | :--- | :--- |
| `0x0000` | `8` bytes | Header: `"MCNN"` magic (`4` B), format version `6` (`1` B), hidden units `100` (`1` B), output classes `10` (`1` B), reserved `0` (`1` B) |
| `0x0008` | `19,700` bytes | `w_hidden` (`100 × 197` signed `INT8`, row-major) |
| `0x4CFC` | `1,010` bytes | `w_output` (`10 × 101` signed `INT8`, row-major) |

### `.MODEL SMALL` Memory Layout
| Segment | Class | Size (`RUN.MAP`) | Contents |
| :--- | :--- | :--- | :--- |
| `_TEXT` | `CODE` | `01833H` (`6,195` B) | Assembly procedures, IDX/BMP parsers, Mode `13h` renderer, menu & mouse UI |
| `_DATA` | `DATA` | `06819H` (`26,649` B) | `w_hidden` (`19,700` B), `w_output` (`1,010` B), activations, test indices, `10×10` matrix, UI strings |
| `STACK` | `STACK` | `00200H` (`512` B) | Hardware/software call stack |

---

## Features

Run `RUN.EXE` to open the 6-option DOS menu:

1. **`[1] Load & Verify Model (MODEL.BIN)`**  
   Validates exact file size (`20,718` bytes) and `"MCNN"` header fields, streams `w_hidden` and `w_output` directly without a staging copy, and prints network architecture and parameter counts.
2. **`[2] Evaluate on MNIST Test Set`**  
   Deterministically selects `200` balanced samples (`20` per digit `0–9`) from `DATASET\TSTIMG.IDX` and `DATASET\TSTLBL.IDX`, runs inference on each image, reports accuracy (`199/200`, `99%`), and prints an aligned `10×10` confusion matrix (`Actual × Predicted`).
3. **`[3] Predict New Image`**  
   Loads any `28×28`, 8-bit uncompressed `BI_RGB` grayscale BMP with an identity grayscale palette (top-down or bottom-up scanlines), runs forward inference, displays the enlarged `28×28` digit and predicted score in VGA Mode `13h`, and prints exact 32-bit logit results to the DOS console.
4. **`[4] Visualize Neural Network Layers`**  
   Interactive 3-stage VGA Mode `13h` inspector (`[Key]` next, `[B]`/`Backspace`/Left Arrow back, `[ESC]` exit):
   - **Stage 1/3:** Side-by-side `RAW 28x28` input and `AVGPOOL 14x14` (`4-bit`) grid.
   - **Stage 2/3:** `10×10` heatmap of all `100` ReLU hidden neurons with active neuron count.
   - **Stage 3/3:** Horizontal bar chart of signed 32-bit output logits (`0–9`) with winning class highlighted in green.
5. **`[5] Draw Your Own Digit`**  
   Full-screen `28×28` (`6×6` px cells) interactive mouse canvas via DOS `INT 33h`:
   - Soft `3×3` anti-aliased brush (`LMB` draw with stroke segment interpolation, `RMB` erase) and subtle `20×20` centering guide corners.
   - Bounding-box crop, aspect-preserving `20×20` scaling, and centering (`CenterRawImage`) prior to `[P] PREDICT` or `[V] LAYERS`.
   - Direct transition to the 3-stage layer visualizer (`[V]`) and back to the canvas, or clean text-mode exit (`[ESC]`).

---

## Repository Structure

```text
.
├── MAIN.ASM            # .MODEL SMALL entry point and module includes
├── DATA.INC            # Constants, weight/activation buffers, VGA palette, UI strings
├── MODEL.INC           # MODEL.BIN validation and direct weight streaming
├── LOADER.INC          # MNIST IDX3/IDX1 parser and 28x28 8-bit BMP decoder
├── POOL.INC            # 2x2 average pooling and 4-bit quantization
├── DENSE.INC           # Signed INT8 Hidden (197->100+ReLU) and Output (101->10) layers
├── PREDICT.INC         # Signed 32-bit argmax across digits 0..9
├── FORWARD.INC         # End-to-end ForwardPass orchestrator
├── TEST.INC            # 200-sample balanced MNIST evaluator
├── DISPLAY.INC         # DOS console output and 10x10 confusion matrix formatting
├── VGA.INC             # Mode 13h framebuffer, rectangle/grid primitives, predict view
├── VIZ.INC             # 3-stage interactive neural network layer visualizer
├── DRAW.INC            # INT 33h mouse canvas and 20x20 bounding-box auto-centering
├── MENU.INC            # DOS console menu and keyboard input handling
├── EXPORT.ASM          # Standalone 8086 utility to export sample BMPs from TSTIMG.IDX
├── MODEL.BIN           # 20,718-byte quantized INT8 weights and headers
├── DATASET/
│   ├── TSTIMG.IDX      # MNIST test images (10,000 x 28x28 grayscale)
│   └── TSTLBL.IDX      # MNIST test labels (10,000 labels)
├── IMAGES/             # 20 sample 28x28 grayscale BMPs (ZERO1-5, ONE1-5, DIGIT0-9)
├── BUILD.SH            # Flattens MAIN.ASM + .INC modules into standalone RUN.ASM
├── BUILD.BAT           # Direct DOS build script (TASM MAIN.ASM + TLINK)
├── PLAY.SH             # Launches RUN.EXE inside DOSBox
├── RUN.ASM             # Pre-flattened standalone assembly source
├── RUN.EXE             # Pre-built MS-DOS executable
├── dosasm.jsonc        # VS Code MASM/TASM runner settings
└── .vscode/
    └── settings.json   # Emulator setting for DOSBox
```

---

## Build & Run

### Quick Run (DOSBox)
Requires `dosbox` on Linux/macOS/Windows:
```bash
./PLAY.SH
```
*(In Option `[3]` or `[4]`, try `IMAGES\ZERO1.BMP`, `IMAGES\DIGIT2.BMP`, `IMAGES\DIGIT7.BMP`, or `IMAGES\DIGIT9.BMP`.)*

### Rebuild from Source
1. Regenerate the flattened single-file assembly source `RUN.ASM` (on Linux/macOS):
   ```bash
   ./BUILD.SH
   ```
2. Inside DOSBox (with the repository mounted as `D:` and Borland `TASM` / `TLINK` on `PATH`):
   ```bat
   TASM /zi /m2 RUN.ASM
   TLINK RUN.OBJ
   RUN.EXE
   ```
   Alternatively, run `BUILD.BAT` inside DOSBox to assemble `MAIN.ASM` directly (`MAIN.EXE`).
3. *(Optional)* To regenerate the `20` sample BMP images in `IMAGES\` from `DATASET\TSTIMG.IDX`:
   ```bat
   TASM EXPORT.ASM
   TLINK EXPORT.OBJ
   EXPORT.EXE
   ```
