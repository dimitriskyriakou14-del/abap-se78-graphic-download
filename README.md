# abap-se78-graphic-download

> Πρόγραμμα ABAP που κατεβάζει μια εικόνα του SE78 (Graphics → BMAP) σε αρχείο `.bmp` στον υπολογιστή του χρήστη. Στην οθόνη επιλογών δίνεις το όνομα της εικόνας, επιλέγεις αν είναι έγχρωμη ή ασπρόμαυρη και ορίζεις το αρχείο προορισμού.

## Overview

`ZCC_DOWNLOAD_SE78_GRAPHIC` exports a graphic stored in SE78 (Business Document Service, object `GRAPHICS`, ID `BMAP`) to a local `.bmp` file. Use it to recover the original image behind a logo or picture used in a Smart Form or SAPscript form, e.g. to edit it and upload it again.

All screen texts (block titles, field labels, messages) are hardcoded in the source, so the program has **no text elements** and needs nothing extra after the code is pasted in.

## Contents

| Object | Type | Description |
|---|---|---|
| `ZCC_DOWNLOAD_SE78_GRAPHIC` | Program (`PROG`) | Downloads an SE78 graphic as a BMP file |

## Selection screen

| Field | Description |
|---|---|
| `P_NAME` | Graphic name as in SE78 (e.g. `ZCCVMS_CAR_DEFINITION_BW_1`) |
| `P_COL` / `P_MON` | Radio buttons: colour (`BCOL`) or black & white (`BMON`) |
| `P_FILE` | Target file on the PC (F4 opens the Windows save dialog) |

## Flow

1. **INITIALIZATION** – sets all selection screen texts from the code.
2. **AT SELECTION-SCREEN ON VALUE-REQUEST** – F4 on `P_FILE` calls `CL_GUI_FRONTEND_SERVICES=>FILE_SAVE_DIALOG`.
3. **AT SELECTION-SCREEN** (on F8 only) – checks `STXBITMAPS` that the graphic exists with the selected type. If it exists only with the other type, it tells the user which radio button to pick.
4. **START-OF-SELECTION**
   1. `SAPSCRIPT_GET_GRAPHIC_BDS` – reads the graphic from BDS (`SBDST_CONTENT`).
   2. `SAPSCRIPT_CONVERT_BITMAP` – converts BDS → BMP. The output table must have type X lines, so `W3MIME` is used (otherwise exception `BITMAP_FILE_NOT_TYPE_X`).
   3. `GUI_DOWNLOAD` – saves the file in binary mode.

## Usage

1. Run `ZCC_DOWNLOAD_SE78_GRAPHIC` (SE38 or a Z transaction).
2. Enter the graphic name, choose colour or black & white, pick a file with F4.
3. Press F8. A success message shows the saved path.

## Text symbols

None. All texts are in the source code.

## Dependencies

All standard SAP objects:

- Table `STXBITMAPS`
- Function modules `SAPSCRIPT_GET_GRAPHIC_BDS`, `SAPSCRIPT_CONVERT_BITMAP` (function group `STXBITMAPS`), `GUI_DOWNLOAD`
- Class `CL_GUI_FRONTEND_SERVICES`
- Types `SBDST_CONTENT`, `W3MIME`, `RLGRAP-FILENAME`

## Setup

None. Create the program in SE38, paste the source and activate.

## Notes / limitations

- Only graphics with ID `BMAP` (bitmaps) are supported; the output format is always BMP.
- Needs SAP GUI: it cannot run in background (`GUI_DOWNLOAD`).

## Known issues / To improve

- [ ] An existing file at the target path is overwritten without asking.
- [ ] The extension of `P_FILE` is not checked; a path without `.bmp` saves a BMP file under that name.
- [ ] The selection screen title comes from the program attributes; it could also be set in code (`sy-title` in `AT SELECTION-SCREEN OUTPUT`), like the other texts.
- [ ] No F4 help on `P_NAME`; a value list from `STXBITMAPS` (`TDOBJECT = 'GRAPHICS'`, `TDID = 'BMAP'`) would help.
- [ ] In the system the program is currently in package `$TMP`; move it to a transportable package if it is needed in other systems.

## Compatibility

SAP ECC 6.0 EHP7, SAP_BASIS 7.40 (classic ABAP syntax, no 7.40-only constructs).

## Author

Dimitris Kyriakou – SAP ABAP Developer
