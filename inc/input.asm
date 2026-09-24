;===========================================================================
; input.asm - MSX Keyboard & Joystick Input Driver for Jet Set Willy
; Supports:
; - MSX Arrow keys + Space
; - ZX Spectrum keys (O = Left, P = Right, Space/Z = Jump)
; - MSX Joystick Port 1 & Port 2 (Left, Right, Trigger A = Jump)
; - Debug keys: Q (Next Room), A (Prev Room)
;===========================================================================

;---------------------------------------------------------------------------
; Input_CheckCtrl
; Legge tastiera e joystick MSX e popola il registro D con i controlli
; Output:
;   D = bitmask:
;       bit 0 -> Sinistra
;       bit 1 -> Destra
;       bit 2 -> Salto
;---------------------------------------------------------------------------
Input_CheckCtrl:
    xor  a
    ld   (current_input_dir), a

    IF ENABLE_ROOM_SKIP_KEYS != 0
    ; --- Controllo Tasto Q (Stanza Successiva) ---
    ; Row 4, Bit 6 = Q
    ld   a, 4
    call SNSMAT
    bit  6, a
    jr   nz, .q_not_pressed

    ; Q è premuto
    ld   a, (q_prev)
    or   a
    jr   nz, .q_handled
    ld   a, 1
    ld   (q_prev), a
    pop  hl                    ; Rimuove indirizzo di ritorno di Input_CheckCtrl
    jp   PerformRoomChangeNext ; Salta al cambio stanza avanti
.q_not_pressed:
    xor  a
    ld   (q_prev), a
.q_handled:

    ; --- Controllo Tasto A (Stanza Precedente) ---
    ; Row 2, Bit 6 = A
    ld   a, 2
    call SNSMAT
    bit  6, a
    jr   nz, .a_not_pressed

    ; A è premuto
    ld   a, (a_prev)
    or   a
    jr   nz, .a_handled
    ld   a, 1
    ld   (a_prev), a
    pop  hl
    jp   PerformRoomChangePrev ; Salta al cambio stanza indietro
.a_not_pressed:
    xor  a
    ld   (a_prev), a
.a_handled:
    ENDIF

    ; --- Lettura Movimento (Sinistra / Destra / Salto) ---
    ld   d, 0                  ; Azzera maschera output D

    ; 1. Legge Row 8 (Frecce e Spazio):
    ; Bit 0 = Space, Bit 4 = Left, Bit 7 = Right
    ld   a, 8
    call SNSMAT
    ld   b, a                  ; B = Row 8

    ; 2. Legge Row 4 (Tasti Spectrum: O = Left, P = Right):
    ; Bit 4 = O, Bit 5 = P
    ld   a, 4
    call SNSMAT
    ld   c, a                  ; C = Row 4

    ; Controllo Sinistra: Arrow Left (Row 8, Bit 4 = 0) oppure Tasto O (Row 4, Bit 4 = 0)
    bit  4, b
    jr   z, .left_active
    bit  4, c
    jr   nz, .check_right
.left_active:
    set  0, d                  ; Sinistra attivo

.check_right:
    ; Controllo Destra: Arrow Right (Row 8, Bit 7 = 0) oppure Tasto P (Row 4, Bit 5 = 0)
    bit  7, b
    jr   z, .right_active
    bit  5, c
    jr   nz, .check_jump
.right_active:
    set  1, d                  ; Destra attivo

.check_jump:
    ; Controllo Salto: Space (Row 8, Bit 0 = 0)
    bit  0, b
    jr   z, .jump_active

    ; Controllo Salto: Tasto Z (Row 5, Bit 7 = 0)
    ld   a, 5
    call SNSMAT
    bit  7, a
    jr   z, .jump_active
    jr   .check_joystick

.jump_active:
    set  2, d                  ; Salto attivo

.check_joystick:
    ; 3. Controlla Joystick Port 1
    push de
    ld   a, 1
    call GTSTCK                ; A = direzione joystick 1 (1=N, 3=E, 5=S, 7=W)
    ld   c, a
    pop  de

    ld   a, c
    cp   7                     ; Ovest (Sinistra)
    jr   z, .joy_left
    cp   8                     ; Nord-Ovest
    jr   z, .joy_left
    cp   6                     ; Sud-Ovest
    jr   z, .joy_left
    jr   .check_joy_right
.joy_left:
    set  0, d

.check_joy_right:
    cp   3                     ; Est (Destra)
    jr   z, .joy_right
    cp   2                     ; Nord-Est
    jr   z, .joy_right
    cp   4                     ; Sud-Est
    jr   z, .joy_right
    jr   .check_joy_trigger
.joy_right:
    set  1, d

.check_joy_trigger:
    push de
    ld   a, 1
    call GTTRIG                ; Trigger A Joystick 1 (Fire)
    pop  de
    or   a
    jr   nz, .joy_trigger_active
    jr   .process_direction

.joy_trigger_active:
    set  2, d                  ; Salto attivo da joystick

.process_direction:
    ; Aggiorna direction (1 = Sinistra, 2 = Destra)
    bit  0, d
    jr   z, .not_left
    ld   a, 1
    ld   (direction), a
    ld   (current_input_dir), a
    ld   hl, flags
    set  0, (hl)               ; Movimento rilevato
    jr   .check_jump_edge

.not_left:
    bit  1, d
    jr   z, .not_right
    ld   a, 2
    ld   (direction), a
    ld   (current_input_dir), a
    ld   hl, flags
    set  0, (hl)               ; Movimento rilevato
    jr   .check_jump_edge

.not_right:
    ld   hl, flags
    res  0, (hl)               ; Nessun movimento orizzontale

.check_jump_edge:
    ; Rilevamento fronte di salita (edge detection) per il salto
    bit  2, d
    jr   z, .jump_released

    ld   a, (jump_prev)
    or   a
    jr   nz, .jump_hold
    ld   a, 1
    ld   (jump_pressed), a     ; Salto appena premuto
    ld   (jump_prev), a
    ret

.jump_hold:
    xor  a
    ld   (jump_pressed), a
    ret

.jump_released:
    xor  a
    ld   (jump_pressed), a
    ld   (jump_prev), a
    ret

    IF ENABLE_ROOM_SKIP_KEYS != 0
;---------------------------------------------------------------------------
; PerformRoomChangeNext / PerformRoomChangePrev
; Scorre ciclicamente alla stanza successiva (Q) o precedente (A)
;---------------------------------------------------------------------------
PerformRoomChangeNext:
    ld   a, (current_room)
    inc  a
    cp   TOTAL_ROOMS
    jr   c, PerformRoomChangeApply
    xor  a
    jr   PerformRoomChangeApply

PerformRoomChangePrev:
    ld   a, (current_room)
    sub  1
    jr   nc, PerformRoomChangeApply
    ld   a, TOTAL_ROOMS - 1

PerformRoomChangeApply:
    ld   (current_room), a
    ld   e, a
    ld   d, 0
    ld   hl, RoomsListTable
    add  hl, de
    add  hl, de
    ld   e, (hl)
    inc  hl
    ld   d, (hl)
    ld   (room_ptr), de

    ; Reset variabili di transizione e fisica
    xor  a
    ld   (transition_active), a
    ld   (velocity_y), a
    ld   (jump_pressed), a
    ld   (jump_frame), a
    ld   (coyote_timer), a
    ld   (jump_dir), a
    ld   (ramp_entry_guard), a
    ld   a, 1
    ld   (on_ground), a
    ld   a, RESPAWN_SAFETY_TIME
    ld   (willy_safety_timer), a

    jp   LoadRoomAndRestart
    ENDIF

