*&---------------------------------------------------------------------*
*& Report ZCC_DOWNLOAD_SE78_GRAPHIC
*&---------------------------------------------------------------------*
*& Κατεβάζει μια εικόνα του SE78 (Graphics -> BMAP) σε αρχείο .bmp
*& στον υπολογιστή του χρήστη.
*& Όλα τα λεκτικά της οθόνης είναι μέσα στον κώδικα (INITIALIZATION),
*& δεν χρησιμοποιούνται text elements.
*&---------------------------------------------------------------------*
REPORT zcc_download_se78_graphic.

*----------------------------------------------------------------------*
* Οθόνη επιλογών
*----------------------------------------------------------------------*
* Μπλοκ 1: Όνομα εικόνας
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE gv_t_b1.
SELECTION-SCREEN BEGIN OF LINE.
SELECTION-SCREEN COMMENT 1(30) gv_t_nam FOR FIELD p_name.
PARAMETERS p_name TYPE stxbitmaps-tdname OBLIGATORY VISIBLE LENGTH 40.
SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK b1.

* Μπλοκ 2: Τύπος εικόνας (έγχρωμη / ασπρόμαυρη)
SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE gv_t_b2.
SELECTION-SCREEN BEGIN OF LINE.
PARAMETERS p_col RADIOBUTTON GROUP g1 DEFAULT 'X'.
SELECTION-SCREEN COMMENT 4(30) gv_t_col FOR FIELD p_col.
SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN BEGIN OF LINE.
PARAMETERS p_mon RADIOBUTTON GROUP g1.
SELECTION-SCREEN COMMENT 4(30) gv_t_mon FOR FIELD p_mon.
SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK b2.

* Μπλοκ 3: Αρχείο προορισμού
SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE gv_t_b3.
SELECTION-SCREEN BEGIN OF LINE.
SELECTION-SCREEN COMMENT 1(30) gv_t_fil FOR FIELD p_file.
PARAMETERS p_file TYPE rlgrap-filename OBLIGATORY LOWER CASE
                  VISIBLE LENGTH 45.
SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK b3.

*----------------------------------------------------------------------*
* Λεκτικά οθόνης
*----------------------------------------------------------------------*
INITIALIZATION.
  gv_t_b1  = 'Εικόνα SE78'.
  gv_t_b2  = 'Τύπος εικόνας'.
  gv_t_b3  = 'Αποθήκευση'.
  gv_t_nam = 'Όνομα εικόνας'.
  gv_t_col = 'Έγχρωμη (BCOL)'.
  gv_t_mon = 'Ασπρόμαυρη (BMON)'.
  gv_t_fil = 'Αρχείο (.bmp)'.

*----------------------------------------------------------------------*
* F4 για επιλογή αρχείου
*----------------------------------------------------------------------*
AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_file.
  DATA: lv_f4_name TYPE string,
        lv_f4_path TYPE string,
        lv_f4_full TYPE string.

  cl_gui_frontend_services=>file_save_dialog(
    EXPORTING
      window_title      = 'Αποθήκευση εικόνας'
      default_extension = 'bmp'
      file_filter       = 'Bitmap (*.bmp)|*.bmp'
    CHANGING
      filename          = lv_f4_name
      path              = lv_f4_path
      fullpath          = lv_f4_full
    EXCEPTIONS
      OTHERS            = 1 ).
  IF sy-subrc = 0 AND lv_f4_full IS NOT INITIAL.
    p_file = lv_f4_full.
  ENDIF.

*----------------------------------------------------------------------*
* Έλεγχος ότι η εικόνα υπάρχει με τον τύπο που επιλέχθηκε
*----------------------------------------------------------------------*
AT SELECTION-SCREEN.
  DATA: lv_chk_btype TYPE stxbitmaps-tdbtype,
        lv_chk_other TYPE stxbitmaps-tdbtype,
        lv_chk_name  TYPE stxbitmaps-tdname,
        lv_chk_msg   TYPE string.

* Τρέχει μόνο όταν ο χρήστης πατάει Εκτέλεση (F8)
  CHECK sy-ucomm = 'ONLI'.

  IF p_col = 'X'.
    lv_chk_btype = 'BCOL'.
    lv_chk_other = 'BMON'.
  ELSE.
    lv_chk_btype = 'BMON'.
    lv_chk_other = 'BCOL'.
  ENDIF.

  SELECT SINGLE tdname
    FROM stxbitmaps
    INTO lv_chk_name
    WHERE tdobject = 'GRAPHICS'
      AND tdname   = p_name
      AND tdid     = 'BMAP'
      AND tdbtype  = lv_chk_btype.

  IF sy-subrc <> 0.
*   Μήπως υπάρχει με τον άλλο τύπο;
    SELECT SINGLE tdname
      FROM stxbitmaps
      INTO lv_chk_name
      WHERE tdobject = 'GRAPHICS'
        AND tdname   = p_name
        AND tdid     = 'BMAP'
        AND tdbtype  = lv_chk_other.

    IF sy-subrc = 0.
      IF lv_chk_other = 'BCOL'.
        lv_chk_msg = 'Η εικόνα υπάρχει μόνο ως έγχρωμη. Επίλεξε "Έγχρωμη".'.
      ELSE.
        lv_chk_msg = 'Η εικόνα υπάρχει μόνο ως ασπρόμαυρη. Επίλεξε "Ασπρόμαυρη".'.
      ENDIF.
    ELSE.
      CONCATENATE 'Η εικόνα' p_name 'δεν υπάρχει στο SE78.'
        INTO lv_chk_msg SEPARATED BY space.
    ENDIF.

    MESSAGE lv_chk_msg TYPE 'E'.
  ENDIF.

*----------------------------------------------------------------------*
* Κύρια επεξεργασία
*----------------------------------------------------------------------*
START-OF-SELECTION.
  DATA: lt_content   TYPE sbdst_content,                " εικόνα όπως είναι στο BDS
        lt_bmp       TYPE STANDARD TABLE OF w3mime,     " εικόνα σε BMP (γραμμές τύπου X)
        lv_btype     TYPE stxbitmaps-tdbtype,
        lv_bytecount TYPE i,
        lv_bmp_size  TYPE i,
        lv_filename  TYPE string,
        lv_msg       TYPE string.

* Τύπος εικόνας από το radio button
  IF p_col = 'X'.
    lv_btype = 'BCOL'.
  ELSE.
    lv_btype = 'BMON'.
  ENDIF.

* 1. Διάβασμα της εικόνας από το BDS
  CALL FUNCTION 'SAPSCRIPT_GET_GRAPHIC_BDS'
    EXPORTING
      i_object       = 'GRAPHICS'
      i_name         = p_name
      i_id           = 'BMAP'
      i_btype        = lv_btype
    IMPORTING
      e_bytecount    = lv_bytecount
    TABLES
      content        = lt_content
    EXCEPTIONS
      not_found      = 1
      bds_get_failed = 2
      bds_no_content = 3
      OTHERS         = 4.
  IF sy-subrc <> 0.
    MESSAGE 'Δεν ήταν δυνατή η ανάγνωση της εικόνας από το SE78.'
      TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

* 2. Μετατροπή σε BMP
  CALL FUNCTION 'SAPSCRIPT_CONVERT_BITMAP'
    EXPORTING
      old_format               = 'BDS'
      new_format               = 'BMP'
      bitmap_file_bytecount_in = lv_bytecount
    IMPORTING
      bitmap_file_bytecount    = lv_bmp_size
    TABLES
      bds_bitmap_file          = lt_content
      bitmap_file              = lt_bmp
    EXCEPTIONS
      OTHERS                   = 1.
  IF sy-subrc <> 0.
    MESSAGE 'Αποτυχία μετατροπής της εικόνας σε BMP.'
      TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

* 3. Αποθήκευση στον υπολογιστή
  lv_filename = p_file.

  CALL FUNCTION 'GUI_DOWNLOAD'
    EXPORTING
      bin_filesize = lv_bmp_size
      filename     = lv_filename
      filetype     = 'BIN'
    TABLES
      data_tab     = lt_bmp
    EXCEPTIONS
      OTHERS       = 1.
  IF sy-subrc <> 0.
    MESSAGE 'Αποτυχία αποθήκευσης του αρχείου. Έλεγξε τη διαδρομή.'
      TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

  CONCATENATE 'Η εικόνα αποθηκεύτηκε στο' lv_filename
    INTO lv_msg SEPARATED BY space.
  MESSAGE lv_msg TYPE 'S'.
