;===========================================================================
; vdp.asm - TMS9918A VDP Driver for Jet Set Willy MSX1
; SCREEN 2 (Graphics Mode 2) Bitmapped Rendering & Dirty Rect Blitter
;===========================================================================

;---------------------------------------------------------------------------
; VDP_SetScreen2
; Inizializza il VDP in SCREEN 2 (256x192)
; Configura la Name Table per un mapping bitmapped lineare 1:1
;---------------------------------------------------------------------------
VDP_SetScreen2:
    di
    ld   a, 2
    call CHGMOD                ; Imposta SCREEN 2 tramite BIOS

    ; Assicura che R#4 (PGT) e R#3 (PCT) abilitino tutti e 3 i banchi (Graphics 2)
    ld   b, $03
    ld   c, 4
    call WRTVDP                ; R#4 = $03 (3 banchi da 256 char per PGT)

    ld   b, $FF
    ld   c, 3
    call WRTVDP                ; R#3 = $FF (3 banchi da 256 char per PCT)

    ; Nascondi gli sprite hardware (disabilita scanner impostando Y=208 al primo sprite)
    ld   hl, VRAM_SAT
    ld   a, 208
    call WRTVRM

    ; Configura la Name Table ($1800-$1AFF, 768 byte) in modo lineare:
    ; Banco 0 (Righe 0..7):   caratteri 0..255
    ; Banco 1 (Righe 8..15):  caratteri 0..255
    ; Banco 2 (Righe 16..23): caratteri 0..255
    ld   hl, VRAM_PNT
    call VDP_SetWriteAddress
    ld   c, VDP_DATA
    ld   d, 3                  ; 3 banchi verticali
.bank_loop:
    xor  a                     ; Primo carattere = 0
.char_loop:
    out  (c), a
    inc  a
    jr   nz, .char_loop
    dec  d
    jr   nz, .bank_loop

    ; Pulisci schermo a nero
    call VDP_ClearScreenBlack

    ei
    ret

;---------------------------------------------------------------------------
; VDP_SetWriteAddress
; Imposta l'indirizzo di scrittura VRAM nel VDP in modo atomico
; Input: HL = indirizzo VRAM (0x0000..0x3FFF)
; Distrugge: A
;---------------------------------------------------------------------------
VDP_SetWriteAddress:
    ld   a, l
    di
    out  (VDP_CMD), a
    ld   a, h
    or   $40                   ; Bit 6 = 1 per operazione di scrittura
    out  (VDP_CMD), a
    ei
    ret


;---------------------------------------------------------------------------
; VDP_SetBorderColor
; Imposta il colore del bordo hardware (VDP Registro 7)
; Input: A = colore Spectrum (0..7)
;---------------------------------------------------------------------------
VDP_SetBorderColor:
    and  7
    ld   e, a
    ld   d, 0
    ld   hl, SpectrumToMSXColorTable + 8 ; Usa colori bright per vividezza
    add  hl, de
    ld   a, (hl)               ; A = colore MSX (0..15)
    ld   (room_border_color), a
    ld   (BDRCLR), a
    ld   b, a
    ld   c, 7
    call WRTVDP
    ret

;---------------------------------------------------------------------------
; VDP_SpectrumAttrToMSXColor
; Converte un attributo colore ZX Spectrum (1 byte: Flash, Bright, Paper, Ink)
; in un byte colore SCREEN 2 MSX (Nibble alto = Ink MSX, Nibble basso = Paper MSX)
; Input: A = attributo Spectrum
; Output: A = colore SCREEN 2 MSX
;---------------------------------------------------------------------------
VDP_SpectrumAttrToMSXColor:
    push bc
    push de
    push hl
    
    ld   c, a                  ; C = attributo Spectrum originale
    
    ; Determina offset Bright (0 se bit 6 è 0, 8 se bit 6 è 1)
    bit  6, c
    ld   b, 0
    jr   z, .no_bright
    ld   b, 8
.no_bright:

.calc_ink:
    ; 1. Calcola colore Ink: C & 7
    ld   a, c
    and  7
    add  a, b
    ld   e, a
    ld   d, 0
    ld   hl, SpectrumToMSXColorTable
    add  hl, de
    ld   a, (hl)               ; A = Ink MSX (0..15)
    rlca
    rlca
    rlca
    rlca
    push af                    ; Salva Ink MSX (bit 7..4) sullo stack

    ; 2. Calcola colore Paper: (C >> 3) & 7
    ld   a, c
    rrca
    rrca
    rrca
    and  7
    add  a, b
    ld   e, a
    ; D è ancora 0!
    ld   hl, SpectrumToMSXColorTable
    add  hl, de
    ld   a, (hl)               ; A = Paper MSX (0..15)
    and  $0F
    pop  de                    ; D = Ink MSX (bit 7..4)
    or   d                     ; Combina Ink e Paper
    
    pop  hl
    pop  de
    pop  bc
    ret

; Tabella di conversione colori Spectrum (0..7) -> Palette fissa TMS9918A MSX (0..15)
; Primi 8 byte: Bright = 0
; Secondi 8 byte: Bright = 1
SpectrumToMSXColorTable:
    ; Normal (Bright 0)
    db MSX_BLACK          ; 0: Black
    db MSX_DARK_BLUE      ; 1: Blue
    db MSX_DARK_RED       ; 2: Red
    db MSX_MAGENTA        ; 3: Magenta
    db MSX_DARK_GREEN     ; 4: Green
    db MSX_CYAN           ; 5: Cyan
    db MSX_DARK_YELLOW    ; 6: Yellow
    db MSX_GRAY           ; 7: White (grigio standard)

    ; Bright (Bright 1)
    db MSX_BLACK          ; 0: Black
    db MSX_LIGHT_BLUE     ; 1: Blue
    db MSX_MEDIUM_RED     ; 2: Red
    db MSX_MAGENTA        ; 3: Magenta
    db MSX_MEDIUM_GREEN   ; 4: Green
    db MSX_CYAN           ; 5: Cyan
    db MSX_LIGHT_YELLOW   ; 6: Yellow
    db MSX_WHITE          ; 7: White (bianco brillante)

;---------------------------------------------------------------------------
; VDP_DrawTile
; Disegna un tile 8x8 in una specifica cella della griglia di gioco
; Input:
;   B = Row (0..23)
;   C = Col (0..31)
;   IX = Puntatore dati Tile (9 byte: 1 byte attributo + 8 byte bitmap)
;---------------------------------------------------------------------------
VDP_DrawTile:
    push bc
    push de
    push hl
    push ix

    ; 1. Calcola indirizzo VRAM PGT: H = B, L = C * 8
    ld   a, c
    rlca
    rlca
    rlca
    and  $F8
    ld   l, a
    ld   h, b                  ; HL = Indirizzo PGT ($0000..$17FF)

    ; 2. Imposta indirizzo di scrittura PGT
    call VDP_SetWriteAddress

    ; 3. Converti l'attributo Spectrum in colore MSX SCREEN 2
    ld   a, (ix+0)
    call VDP_SpectrumAttrToMSXColor
    ld   d, a                  ; D = byte colore MSX (Ink/Paper)

    ; 4. Invia gli 8 byte di bitmap a VRAM (porta $98)
    push hl                    ; Salva indirizzo PGT
    inc  ix                    ; Salta l'attributo, vai al primo byte bitmap
    ld   c, VDP_DATA
    ld   b, 8
.pat_loop:
    ld   a, (ix+0)
    out  (c), a
    inc  ix
    djnz .pat_loop
    pop  hl                    ; Ripristina indirizzo PGT in HL

    ; 5. Calcola indirizzo VRAM PCT: HL = PGT_Addr + $2000
    set  5, h                  ; Bit 13 = 1 -> aggiunge $2000

    ; 6. Imposta indirizzo di scrittura PCT
    call VDP_SetWriteAddress

    ; 7. Invia gli 8 byte di colore a VRAM (porta $98)
    ld   c, VDP_DATA
    ld   b, 8
.col_loop:
    out  (c), d
    djnz .col_loop

    pop  ix
    pop  hl
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; UnpackRoomLayout
; Decomprime i 128 byte di celle a 2 bit della stanza corrente in unpacked_layout (512 byte)
;---------------------------------------------------------------------------
UnpackRoomLayout:
    push hl
    push de
    push bc
    
    ld   hl, (room_ptr)        ; HL = inizio layout stanza (128 byte)
    ld   de, unpacked_layout   ; DE = buffer RAM
    ld   b, 128                ; 128 byte
.unpack_byte_loop:
    ld   a, (hl)               ; Leggi byte compresso
    inc  hl
    ld   c, a                  ; C = salvataggio byte
    
    ; Cella 0: bit 7-6
    rlca
    rlca
    and  3
    ld   (de), a
    inc  de
    
    ; Cella 1: bit 5-4
    ld   a, c
    rlca
    rlca
    rlca
    rlca
    and  3
    ld   (de), a
    inc  de
    
    ; Cella 2: bit 3-2
    ld   a, c
    rrca
    rrca
    and  3
    ld   (de), a
    inc  de
    
    ; Cella 3: bit 1-0
    ld   a, c
    and  3
    ld   (de), a
    inc  de
    
    djnz .unpack_byte_loop
    
    pop  bc
    pop  de
    pop  hl
    ret

;---------------------------------------------------------------------------
; GetCellFromUnpacked
; Legge il tipo di cella dal buffer decompresso in RAM
; Input: A = Row (0..15), C = Col (0..31)
; Output: A = tipo di cella (0..3: 0=BG, 1=Floor, 2=Wall, 3=Nasty)
; Preserva tutti gli altri registri
;---------------------------------------------------------------------------
GetCellFromUnpacked:
    push hl
    push de
    
    ld   l, a
    ld   h, 0
    add  hl, hl
    add  hl, hl
    add  hl, hl
    add  hl, hl
    add  hl, hl                ; HL = Row * 32
    ld   e, c
    ld   d, 0
    add  hl, de                ; HL = Row * 32 + Col
    ld   de, unpacked_layout
    add  hl, de
    ld   a, (hl)               ; A = cell type
    
    pop  de
    pop  hl
    ret

;---------------------------------------------------------------------------
;---------------------------------------------------------------------------
; GetRoomTilePtr
; Calcola il puntatore al tile (9 byte) nella stanza corrente
; Input: A = tipo cella (0=BG, 1=Floor, 2=Wall, 3=Nasty, 4=Ramp, 5=Conveyor)
;        DE = (room_ptr)
; Output: HL = puntatore al tile nella stanza
; Preserva: DE, BC
;---------------------------------------------------------------------------
GetRoomTilePtr:
    push de
    ld   l, a
    add  a, a                  ; *2
    add  a, a                  ; *4
    add  a, a                  ; *8
    add  a, l                  ; *9
    add  a, OFFSET_BG
    ld   l, a
    ld   h, 0
    add  hl, de
    pop  de
    ret

;---------------------------------------------------------------------------
; GetCellTileType
; Restituisce il tipo di tile per una cella della stanza corrente
; Controlla Conveyor (5), Rampa (4) e griglia base (0..3 da unpacked_layout)
; Input: E = Row (0..15), C = Col (0..31)
; Output: A = tipo di cella (0=BG, 1=Floor, 2=Wall, 3=Nasty, 4=Ramp, 5=Conveyor)
; Preserva: BC, DE
;---------------------------------------------------------------------------
GetCellTileType:
    push bc
    push de

    ; 1. Controlla Conveyor
    ld   a, (conveyor_len)
    or   a
    jr   z, .cell_check_ramp

    ld   a, (conveyor_row)
    cp   e
    jr   nz, .cell_check_ramp

    ld   a, (conveyor_col)
    cp   c
    jr   z, .cell_is_conveyor
    jr   nc, .cell_check_ramp      ; Se conveyor_col > C, non e' conveyor

    ld   hl, conveyor_len
    add  a, (hl)                   ; A = conveyor_col + conveyor_len
    cp   c
    jr   z, .cell_check_ramp       ; C == conveyor_col + len (fuori)
    jr   c, .cell_check_ramp       ; C > conveyor_col + len (fuori)

.cell_is_conveyor:
    pop  de
    pop  bc
    ld   a, 5                      ; 5 = Conveyor
    ret

.cell_check_ramp:
    ld   a, (ramp_len)
    or   a
    jr   z, .cell_normal_grid

    ld   a, (ramp_row)             ; A = ramp_row
    cp   e
    jr   c, .cell_normal_grid      ; Se ramp_row < Row, fuori

    sub  e                         ; A = ramp_row - Row
    ld   b, a                      ; B = distanza da ramp_row (0..ramp_len-1)
    ld   a, (ramp_len)
    cp   b
    jr   z, .cell_normal_grid
    jr   c, .cell_normal_grid

    ld   a, (ramp_dir)
    or   a
    jr   z, .cell_ramp_left
    ; Rampa a destra: expected_col = ramp_col + B
    ld   a, (ramp_col)
    add  a, b
    jr   .cell_ramp_cmp
.cell_ramp_left:
    ; Rampa a sinistra: expected_col = ramp_col - B
    ld   a, (ramp_col)
    sub  b
.cell_ramp_cmp:
    cp   c
    jr   nz, .cell_normal_grid

    pop  de
    pop  bc
    ld   a, 4                      ; 4 = Ramp
    ret

.cell_normal_grid:
    ld   a, e                      ; A = Row
    ; C = Col
    call GetCellFromUnpacked       ; A = tipo di cella (0..3)
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; VDP_DrawRoom
; Disegna l'intera stanza (16 righe x 32 colonne) nel VDP
;---------------------------------------------------------------------------
VDP_DrawRoom:
    push bc
    push de
    push hl
    push ix

    call UnpackRoomLayout

    ld   b, 0                  ; B = Row (0..15)
.room_row_loop:
    ld   c, 0                  ; C = Col (0..31)
.room_col_loop:
    ld   a, b
    call GetCellFromUnpacked   ; A = cell type (0..3)

    ld   de, (room_ptr)
    call GetRoomTilePtr
    push hl
    pop  ix                    ; IX = tile pointer
    call VDP_DrawTile

    inc  c

    ld   a, c
    cp   32
    jr   nz, .room_col_loop

    inc  b
    ld   a, b
    cp   16
    jr   nz, .room_row_loop

    pop  ix
    pop  hl
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; VDP_DrawConveyorsAndRamps
; Disegna nastri trasportatori e rampe della stanza corrente
;---------------------------------------------------------------------------
VDP_DrawConveyorsAndRamps:
    push bc
    push de
    push hl
    push ix

    ; --- 1. Conveyor ---
    ld   hl, (room_ptr)
    ld   de, OFFSET_CONVEYOR_DATA
    add  hl, de                ; HL = ConveyorData pointer
    
    ld   a, (hl)               ; A = Direction
    ld   (conveyor_dir), a
    inc  hl
    ld   e, (hl)
    inc  hl
    ld   d, (hl)               ; DE = Location
    inc  hl
    ld   a, (hl)               ; A = Length
    ld   (conveyor_len), a
    
    ld   a, d
    or   e
    jr   z, .draw_ramp         ; Se DE == 0, salta conveyor
    
    ; Calcola Row e Col: Offset = DE - 24064
    push hl
    ld   hl, -24064
    add  hl, de                ; HL = Offset
    
    ld   a, l
    and  31
    ld   c, a                  ; C = Col Start
    
    ld   b, 5
.conv_shift_loop:
    srl  h
    rr   l
    djnz .conv_shift_loop
    ld   a, l
    ld   b, a                  ; B = Row Start
    pop  hl
    
    ld   a, b
    ld   (conveyor_row), a
    ld   a, c
    ld   (conveyor_col), a
    
    ld   a, (conveyor_len)
    or   a
    jr   z, .draw_ramp

    ld   hl, (room_ptr)
    ld   de, OFFSET_CONVEYOR
    add  hl, de
    push hl
    pop  ix                    ; IX = conveyor tile pointer
    
    ld   a, (conveyor_len)
    ld   d, a
    ld   a, (conveyor_row)
    ld   b, a
    ld   a, (conveyor_col)
    ld   c, a
.conveyor_loop:
    call VDP_DrawTile
    inc  c
    dec  d
    jr   nz, .conveyor_loop

.draw_ramp:
    ; --- 2. Ramp ---
    ld   hl, (room_ptr)
    ld   de, OFFSET_RAMP_DATA
    add  hl, de                ; HL = RampData pointer
    
    ld   a, (hl)               ; A = Direction (0 = Sinistra, 1 = Destra)
    ld   (ramp_dir), a
    inc  hl
    ld   e, (hl)
    inc  hl
    ld   d, (hl)               ; DE = Location
    inc  hl
    ld   a, (hl)               ; A = Length
    ld   (ramp_len), a
    
    ld   a, d
    or   e
    jr   z, .draw_done         ; Se DE == 0, salta rampa
    
    ; Calcola Row e Col: Offset = DE - 24064
    push hl
    ld   hl, -24064
    add  hl, de
    
    ld   a, l
    and  31
    ld   c, a                  ; C = Col Start
    
    ld   b, 5
.ramp_shift_loop:
    srl  h
    rr   l
    djnz .ramp_shift_loop
    ld   a, l
    ld   b, a                  ; B = Row Start
    pop  hl
    
    ld   a, b
    ld   (ramp_row), a
    ld   a, c
    ld   (ramp_col), a
    
    ld   a, (ramp_len)
    or   a
    jr   z, .draw_done

    ld   hl, (room_ptr)
    ld   de, OFFSET_RAMP
    add  hl, de
    push hl
    pop  ix                    ; IX = ramp tile pointer

    ld   a, (ramp_len)
    ld   d, a                  ; D = contatore lunghezza (impostato DOPO aver usato DE!)
    ld   a, (ramp_row)
    ld   b, a
    ld   a, (ramp_col)
    ld   c, a
.ramp_loop:
    call VDP_DrawTile
    dec  b                     ; Rampa sale verso l'alto
    ld   a, (ramp_dir)
    or   a
    jr   z, .ramp_left
    inc  c                     ; Dir = 1 (Destra): avanza a destra
    jr   .next_ramp_step
.ramp_left:
    dec  c                     ; Dir = 0 (Sinistra): avanza a sinistra
.next_ramp_step:
    dec  d
    jr   nz, .ramp_loop

.draw_done:
    pop  ix
    pop  hl
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; VDP_PrintChar
; Stampa un carattere ASCII a schermo usando il font incorporato
; Input:
;   A = Codice ASCII (32..127)
;   B = Row (0..23)
;   C = Col (0..31)
;   D = Colore MSX (Nibble alto Ink, Nibble basso Paper)
;---------------------------------------------------------------------------
VDP_PrintChar:
    push bc
    push de
    push hl

    push de                    ; Salva colore D sullo stack
    push bc                    ; Salva coordinate B, C sullo stack

    ; Recupera il pattern del carattere dal CGROM del BIOS MSX (puntatore a $0004)
    ld   l, a
    ld   h, 0
    add  hl, hl
    add  hl, hl
    add  hl, hl                ; HL = A * 8
    ld   de, ($0004)
    add  hl, de                ; HL = puntatore pattern a 8 byte nel BIOS
    push hl

    ; Calcola indirizzo VRAM PGT: H = B, L = C * 8
    ld   a, c
    rlca
    rlca
    rlca
    and  $F8
    ld   l, a
    ld   h, b
    call VDP_SetWriteAddress   ; Imposta indirizzo scrittura PGT

    pop  hl                    ; HL = puntatore pattern font
    ld   c, VDP_DATA
    ld   b, 8
.char_pat_loop:
    ld   a, (hl)
    out  (c), a
    inc  hl
    djnz .char_pat_loop

    pop  bc                    ; Ripristina coordinate B, C
    pop  de                    ; Ripristina colore D

    ; Calcola indirizzo VRAM PCT: H = B + $20 (set 5, h), L = C * 8
    ld   a, c
    rlca
    rlca
    rlca
    and  $F8
    ld   l, a
    ld   h, b
    set  5, h                  ; Setta bit 5 -> indirizzo in PCT ($2000..$37FF)
    call VDP_SetWriteAddress   ; Imposta indirizzo scrittura PCT

    ld   c, VDP_DATA
    ld   b, 8
.char_col_loop:
    out  (c), d
    djnz .char_col_loop

    pop  hl
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; VDP_PrintString
; Stampa una stringa ASCII di lunghezza prefissata
; Input:
;   HL = puntatore alla stringa
;   B  = Row (0..23)
;   C  = Col (0..31)
;   E  = Lunghezza
;   D  = Colore MSX
;---------------------------------------------------------------------------
VDP_PrintString:
    push bc
    push de
    push hl
.print_str_loop:
    ld   a, (hl)
    call VDP_PrintChar
    inc  hl
    inc  c
    dec  e
    jr   nz, .print_str_loop
    pop  hl
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; VDP_PrintRoomName
; Stampa il nome della stanza corrente alla riga 16
;---------------------------------------------------------------------------
VDP_PrintRoomName:
    push hl
    push de
    push bc
    ld   hl, (room_ptr)
    ld   de, 128               ; Offset nome stanza nella struttura (32 byte)
    add  hl, de
    ld   b, 16                 ; Riga 16
    ld   c, 0                  ; Colonna 0
    ld   e, 32                 ; 32 caratteri
    ld   d, $A1                ; Giallo brillante su sfondo nero ($A1)
    call VDP_PrintString
    pop  bc
    pop  de
    pop  hl
    ret

;---------------------------------------------------------------------------
; VDP_WritePixelByte
; Scrive un byte nella Pattern Generator Table per il pixel (X in E, Y in D)
; Input: E = X (0..255), D = Y (0..127), A = valore
;---------------------------------------------------------------------------
VDP_WritePixelByte:
    push af
    push hl
    ; Calcola H = D / 8 (riga di celle 0..15)
    ld   a, d
    rrca
    rrca
    rrca
    and  $1F
    ld   h, a

    ; Calcola L = (E & $F8) | (D & 7)
    ld   a, e
    and  $F8
    ld   l, a
    ld   a, d
    and  7
    or   l
    ld   l, a

    ; Imposta indirizzo VRAM per scrittura in modo atomico
    ld   a, l
    di
    out  (VDP_CMD), a
    ld   a, h
    or   $40
    out  (VDP_CMD), a
    ei

    ; Scrivi byte in VRAM
    pop  hl
    pop  af
    out  (VDP_DATA), a
    ret

;---------------------------------------------------------------------------
; Gfx_GetBackgroundByte
; Restituisce il byte del pattern di sfondo pulito alle coordinate pixel
; Input: A = X pixel (0, 8, 16...), D = Y pixel (0..127)
; Output: A = byte di sfondo
;---------------------------------------------------------------------------
Gfx_GetBackgroundByte:
    push bc
    push de
    push hl

    ; 1. Se Y >= 128 (fuori area di gioco), ritorna 0
    ld   b, a                  ; B = X (pixel)
    ld   a, d
    cp   128
    jr   nc, .quick_zero

    ; 2. Se room_ptr è nullo (es. Title Screen o boot), sfondo pulito a nero (0)
    ld   a, (room_ptr + 1)
    or   a
    jr   nz, .has_room

.quick_zero:
    pop  hl
    pop  de
    pop  bc
    xor  a
    ret

.has_room:
    ; Converti Y (in D) a Row: r = Y / 8
    ld   a, d
    srl  a
    srl  a
    srl  a
    ld   e, a                  ; E = Row (0..15)

    ; Converti X (in B) a Col: c = X / 8
    ld   a, b
    srl  a
    srl  a
    srl  a
    ld   c, a                  ; C = Col (0..31)

    ; --- Controlla se c'è un Item Attivo in questa cella ---
    push de
    push bc
    ld   b, c                  ; B = Col
    ld   c, e                  ; C = Row
    call CheckActiveItemAtCell
    jr   nc, .bg_no_item

    pop  bc
    pop  de
    ld   a, d
    and  7                     ; Scanline (0..7)
    ld   e, a
    ld   d, 0
    ld   hl, (room_ptr)
    push bc
    ld   bc, OFFSET_ITEM_GRAPHIC
    add  hl, bc
    pop  bc
    add  hl, de                ; HL = byte dello sprite dell'item
    ld   a, (hl)
    pop  hl
    pop  de
    pop  bc
    ret

.bg_no_item:
    pop  bc
    pop  de

    ; Determina tipo tile (E = Row, C = Col)
    call GetCellTileType       ; A = tipo di cella (0..5: 0=BG, 1=Floor, 2=Wall, 3=Nasty, 4=Ramp, 5=Conveyor)

.bg_load_tile:
    push de
    ld   de, (room_ptr)
    call GetRoomTilePtr        ; HL = puntatore al tile
    pop  de


    ; Calcola offset scanline: 1 + (Y & 7)
    ld   a, d
    and  7
    inc  a
    add  a, l
    ld   l, a
    jr   nc, .bg_no_carry
    inc  h
.bg_no_carry:
    ld   a, (hl)               ; A = byte bitmap sfondo
    pop  hl
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; Gfx_DrawPixelSprite8x8
; Disegna uno sprite software 8x8 in OR trasparente sullo sfondo
; Input: C = X pixel, B = Y pixel, IX = puntatore bitmap (8 byte)
;---------------------------------------------------------------------------
Gfx_DrawPixelSprite8x8:
    push bc
    push de
    push hl
    push ix

    ld   a, c
    and  7
    ld   (sprite_shift), a     ; Shift orizzontale 0..7

    ld   d, b                  ; D = Y pixel corrente
    ld   a, c
    and  $F8
    ld   e, a                  ; E = X pixel primo blocco

    ld   b, 8                  ; 8 linee
.draw8_line_loop:
    ld   a, (ix+0)             ; Byte dello sprite
    ld   h, a
    ld   l, 0

    ld   a, (sprite_shift)
    or   a
    jr   z, .draw8_no_shift

    ; Shift a destra di H, L
.draw8_shift_loop:
    srl  h
    rr   l
    dec  a
    jr   nz, .draw8_shift_loop

.draw8_no_shift:
    push de                    ; Salva E = X pixel primo blocco, D = Y

    ; Colonna 0 (X = E):
    ld   a, e
    call Gfx_GetBackgroundByte
    or   h                     ; OR trasparente
    call VDP_WritePixelByte

    ; Colonna 1 (X = E + 8), solo se c'è shift:
    ld   a, (sprite_shift)
    or   a
    jr   z, .draw8_line_done

    ld   a, e
    add  a, 8
    ld   e, a
    call Gfx_GetBackgroundByte
    or   l                     ; OR trasparente
    call VDP_WritePixelByte

.draw8_line_done:
    pop  de                    ; Ripristina E e D
    inc  d                     ; Prossima scanline Y
    inc  ix                    ; Prossimo byte dello sprite
    djnz .draw8_line_loop

    pop  ix
    pop  hl
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; Gfx_ErasePixelSprite8x8
; Cancella uno sprite 8x8 ripristinando il background originale
; Input: C = X pixel, B = Y pixel
;---------------------------------------------------------------------------
Gfx_ErasePixelSprite8x8:
    push bc
    push de
    push hl

    ld   d, b                  ; D = Y pixel corrente
    ld   a, c
    and  $F8
    ld   e, a                  ; E = X del primo byte

    ld   a, c
    and  7
    ld   (sprite_shift), a

    ld   b, 8                  ; 8 linee
.erase8_loop:
    push bc
    push de

    ; Colonna 0 (X = E):
    ld   a, e
    call Gfx_GetBackgroundByte
    call VDP_WritePixelByte

    ; Colonna 1 (X = E + 8):
    ld   a, (sprite_shift)
    or   a
    jr   z, .erase8_next_line

    ld   a, e
    add  a, 8
    ld   e, a
    call Gfx_GetBackgroundByte
    call VDP_WritePixelByte

.erase8_next_line:
    pop  de
    pop  bc
    inc  d
    djnz .erase8_loop

    pop  hl
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; Gfx_DrawPixelSprite16x16
; Disegna uno sprite software 16x16 in OR trasparente sullo sfondo
; Input: C = X pixel, B = Y pixel, IX = puntatore bitmap (32 byte)
;---------------------------------------------------------------------------
Gfx_DrawPixelSprite16x16:
    push bc
    push de
    push hl
    push ix

    ld   a, c
    and  7
    ld   (sprite_shift), a

    ld   d, b                  ; D = Y pixel corrente
    ld   a, c
    and  $F8
    ld   e, a                  ; E = X pixel primo blocco

    ld   b, 16                 ; 16 linee
.draw16_line_loop:
    ld   h, (ix+0)             ; H = primo byte
    ld   l, (ix+1)             ; L = secondo byte
    ld   c, 0                  ; C = terzo byte (estensione shift)

    ld   a, (sprite_shift)
    or   a
    jr   z, .draw16_no_shift

.draw16_shift_loop:
    srl  h
    rr   l
    rr   c
    dec  a
    jr   nz, .draw16_shift_loop

.draw16_no_shift:
    push de                    ; Salva E (X primo blocco) e D (Y)

    ; Colonna 0 (X = E):
    ld   a, e
    call Gfx_GetBackgroundByte
    or   h
    call VDP_WritePixelByte

    ; Colonna 1 (X = E + 8):
    ld   a, e
    add  a, 8
    ld   e, a
    call Gfx_GetBackgroundByte
    or   l
    call VDP_WritePixelByte

    ; Colonna 2 (X = E + 16), solo se shift > 0:
    ld   a, (sprite_shift)
    or   a
    jr   z, .draw16_line_done

    ld   a, e
    add  a, 8
    ld   e, a
    call Gfx_GetBackgroundByte
    or   c                     ; Terzo byte dello sprite
    call VDP_WritePixelByte

.draw16_line_done:
    pop  de                    ; Ripristina E (X primo blocco) e D (Y)
    inc  d                     ; Prossima riga Y
    inc  ix
    inc  ix                    ; Avanza di 2 byte nello sprite
    djnz .draw16_line_loop

    pop  ix
    pop  hl
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; Gfx_ErasePixelSprite16x16
; Cancella uno sprite 16x16 ripristinando il background originale
; Input: C = X pixel, B = Y pixel
;---------------------------------------------------------------------------
Gfx_ErasePixelSprite16x16:
    push bc
    push de
    push hl

    ld   d, b                  ; D = Y pixel corrente
    ld   a, c
    and  $F8
    ld   e, a                  ; E = X del primo byte

    ld   a, c
    and  7
    ld   (sprite_shift), a

    ld   b, 16                 ; 16 linee
.erase16_loop:
    push bc
    push de

    ; Colonna 0 (X = E):
    ld   a, e
    call Gfx_GetBackgroundByte
    call VDP_WritePixelByte

    ; Colonna 1 (X = E + 8):
    ld   a, e
    add  a, 8
    ld   e, a
    call Gfx_GetBackgroundByte
    call VDP_WritePixelByte

    ; Colonna 2 (X = E + 16):
    ld   a, (sprite_shift)
    or   a
    jr   z, .erase16_next_line

    ld   a, e
    add  a, 8
    ld   e, a
    call Gfx_GetBackgroundByte
    call VDP_WritePixelByte

.erase16_next_line:
    pop  de
    pop  bc
    inc  d
    djnz .erase16_loop

    pop  hl
    pop  de
    pop  bc
    ret

;---------------------------------------------------------------------------
; Calc16x16CellBounds
; Calcola l'intervallo di celle 8x8 (righe e colonne) coperte da un'area 16x16
; Input: C = X pixel, B = Y pixel
; Output: E = ColStart, C = ColEnd, H = RowStart, L = RowEnd
; Preserva: B, D
;---------------------------------------------------------------------------
Calc16x16CellBounds:
    ld   a, c
    rrca
    rrca
    rrca
    and  31
    ld   e, a                  ; E = ColStart

    ld   a, c
    add  a, 15
    rrca
    rrca
    rrca
    and  31
    ld   c, a                  ; C = ColEnd

    ld   a, b
    rrca
    rrca
    rrca
    and  31
    ld   h, a                  ; H = RowStart

    ld   a, b
    add  a, 15
    rrca
    rrca
    rrca
    and  31
    ld   l, a                  ; L = RowEnd
    ret

;---------------------------------------------------------------------------
; Gfx_SetEnemyColorAttributes
; Imposta il colore di un nemico nella Pattern Color Table di SCREEN 2
; Input: C = X pixel, B = Y pixel, A = Colore Spectrum Ink (0..7)
;---------------------------------------------------------------------------
Gfx_SetEnemyColorAttributes:
    push hl
    push de
    push bc

    ld   e, a                  ; E = attributo Spectrum (Paper/Ink)

    ld   a, b
    cp   128
    jr   nc, .set_col_done

    ; Converti colore Ink e Paper in colore MSX SCREEN 2 prima di calcolare i bounds,
    ; per non sovrascrivere il registro E (ColStart) restituito da Calc16x16CellBounds
    ld   a, e
    and  7
    add  a, 8                  ; Colore bright per l'ink del nemico
    ld   l, a
    ld   h, 0                  ; HL = Ink offset (8..15)
    ld   a, e                  ; A = attributo Spectrum originale
    rrca
    rrca
    rrca
    and  7                     ; A = Paper Spectrum (0..7)
    ld   e, a
    ld   d, h                  ; DE = Paper offset (D = 0)
    push de                    ; Salva Paper offset
    ld   de, SpectrumToMSXColorTable
    add  hl, de                ; HL = &SpectrumToMSXColorTable[Ink]
    ld   a, (hl)               ; A = Ink MSX (0..15)
    rlca
    rlca
    rlca
    rlca                       ; Ink nei bit 7..4
    pop  hl                    ; HL = Paper offset
    add  hl, de                ; HL = &SpectrumToMSXColorTable[Paper]
    or   (hl)                  ; Combina con Paper MSX (bit 3..0)
    ld   d, a                  ; D = byte colore MSX completo (preservato da Calc16x16CellBounds)

    call Calc16x16CellBounds   ; E = ColStart, C = ColEnd, H = RowStart, L = RowEnd

.set_col_row_loop:
    ld   a, h
    cp   l
    jr   z, .set_col_row_ok
    jr   nc, .set_col_done
.set_col_row_ok:
    push bc
    push de

    ld   b, e                  ; B = Col corrente
.set_col_col_loop:
    ld   a, b
    cp   c
    jr   z, .set_col_cell_ok
    jr   nc, .set_col_row_done
.set_col_cell_ok:
    ; Scrivi 8 byte di colore D nella cella (H = Row, B = Col)
    push bc
    push hl
    ; Calcola indirizzo PCT: H = Row + $20, L = Col * 8
    ld   a, b
    rlca
    rlca
    rlca
    and  $F8
    ld   l, a
    set  5, h
    call VDP_SetWriteAddress
    ld   c, VDP_DATA
    ld   b, 8
.set_col_write_loop:
    out  (c), d
    djnz .set_col_write_loop
    pop  hl
    pop  bc

    inc  b
    jr   .set_col_col_loop

.set_col_row_done:
    pop  de
    pop  bc
    inc  h
    jr   .set_col_row_loop

.set_col_done:
    pop  bc
    pop  de
    pop  hl
    ret

;---------------------------------------------------------------------------
; Gfx_RestoreEnemyColorAttributes
; Ripristina i colori originali delle celle dopo la cancellazione del nemico
; Input: C = X pixel, B = Y pixel
;---------------------------------------------------------------------------
Gfx_RestoreEnemyColorAttributes:
    push hl
    push de
    push bc

    ld   a, b
    cp   128
    jr   nc, .rst_col_done

    ld   a, (room_ptr + 1)
    or   a
    jr   z, .rst_col_done

    call Calc16x16CellBounds

.rst_col_row_loop:
    ld   a, h
    cp   l
    jr   z, .rst_col_row_ok
    jr   nc, .rst_col_done
.rst_col_row_ok:
    push bc
    push de

    ld   b, e                  ; B = Col corrente
.rst_col_col_loop:
    ld   a, b
    cp   c
    jr   z, .rst_col_cell_ok
    jr   nc, .rst_col_row_done
.rst_col_cell_ok:
    ; Ottieni il colore originale del tile per la cella (Row in H, Col in B)
    push bc
    push hl

    ; Controlla se c'e' un item attivo in questa cella
    push bc
    ld   c, h                  ; C = Row (B e' gia' Col)
    call CheckActiveItemAtCell
    pop  bc
    jr   nc, .rst_no_item

    ; Item attivo: leggi il colore Spectrum salvato in items_grid
    ld   a, h                  ; A = Row
    push hl
    ld   l, a
    ld   h, 0
    add  hl, hl
    add  hl, hl
    add  hl, hl
    add  hl, hl
    add  hl, hl                ; Row * 32
    ld   e, b
    ld   d, 0
    add  hl, de                ; Row * 32 + Col
    ld   de, items_grid
    add  hl, de
    ld   a, (hl)               ; A = colore Spectrum dell'item
    pop  hl
    jr   .rst_got_attr

.rst_no_item:
    ld   e, h                  ; E = Row
    ld   c, b                  ; C = Col
    call GetCellTileType       ; A = tipo di cella (0..5: 0=BG, 1=Floor, 2=Wall, 3=Nasty, 4=Ramp, 5=Conveyor)
    ld   de, (room_ptr)
    call GetRoomTilePtr        ; HL = puntatore al tile
    ld   a, (hl)               ; A = attributo colore Spectrum del tile

.rst_got_attr:
    call VDP_SpectrumAttrToMSXColor
    ld   d, a                  ; D = colore MSX originale del tile


    pop  hl                    ; Ripristina H = Row
    pop  bc                    ; Ripristina B = Col
    push bc
    push hl

    ; Scrivi 8 byte di colore originale nella cella
    ld   a, b
    rlca
    rlca
    rlca
    and  $F8
    ld   l, a
    set  5, h
    call VDP_SetWriteAddress
    ld   c, VDP_DATA
    ld   b, 8
.rst_col_write_loop:
    out  (c), d
    djnz .rst_col_write_loop

    pop  hl
    pop  bc

    inc  b
    jr   .rst_col_col_loop

.rst_col_row_done:
    pop  de
    pop  bc
    inc  h
    jr   .rst_col_row_loop

.rst_col_done:
    pop  bc
    pop  de
    pop  hl
    ret
