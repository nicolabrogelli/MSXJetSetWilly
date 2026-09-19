;===========================================================================
; player.asm - Willy player logic, movement, animation and rendering for MSX1
;===========================================================================

; -------------------------------------------------------------------
; MovePlayer
; Gestisce il movimento orizzontale del player (Willy)
; Input: D = stato dei controlli (bit 0 = sinistra, bit 1 = destra)
; -------------------------------------------------------------------
MovePlayer:
    ; Se in aria, usa la direzione bloccata al momento del salto (jump_dir)
    ld   a, (on_ground)
    or   a
    jr   nz, .on_ground_check

    ld   a, (jump_dir)
    or   a
    ret  z                  ; Salto verticale -> nessun movimento orizzontale

    ; Resetta il flag di aggiornamento movimento
    ld   ix, flags
    res  0, (ix)

    ld   bc, (PlayerPos)
    cp   1
    jr   z, movePlayer_left
    cp   2
    jr   z, movePlayer_right
    ret

.on_ground_check:
    ; Se a terra, muoviti solo se c'è input (bit 0 di flags)
    ld   ix, flags
    bit  0, (ix)
    ret  z

    res  0, (ix)
    ld   bc, (PlayerPos)

.ground_input:
    bit  1, d
    jr   nz, movePlayer_right
    bit  0, d
    ret  z

; ===============================================================
; MOVIMENTO A SINISTRA
; ===============================================================
movePlayer_left:
    ; Impedisci lo spostamento a sinistra se Willy è sul conveyor e il conveyor va a destra
    call CheckWillyOnConveyor
    jr   nc, .continue_left
    ld   a, (conveyor_dir)
    or   a
    ret  nz

.continue_left:
    ld   a, (on_ground)
    or   a
    jr   z, .air_left
    ld   a, (player_speed)
    jr   .speed_left_ok
.air_left:
    ld   a, 2
    ld   hl, jump_frame
    bit  0, (hl)
    jr   z, .speed_left_ok
    inc  a                  ; Alterna 2 e 3 px per frame (media 2.5 px/frame)
.speed_left_ok:
    ld   e, a

    ld   a, c
    sub  e

    ; Limite sinistro
    cp   PLAYER_MIN_X
    jr   c, .clamp_left

    push bc
    ld   c, a
    call CheckWillyWallCollision
    pop  bc
    jr   c, save_x

    ld   a, c
    sub  e
    ld   c, a
    jr   save_x

.clamp_left:
    ; Controlla se c'è una stanza a sinistra
    ld   hl, (room_ptr)
    ld   de, 235           ; Offset per stanza a sinistra
    add  hl, de
    ld   a, (hl)
    cp   $FF
    jr   z, .no_left_transition

    ld   c, PLAYER_MAX_X
    jp   TriggerRoomChange

.no_left_transition:
    push bc
    ld   c, PLAYER_MIN_X
    call CheckWillyWallCollision
    pop  bc
    jr   c, save_x
    ld   c, PLAYER_MIN_X
    jr   save_x

; ===============================================================
; MOVIMENTO A DESTRA
; ===============================================================
movePlayer_right:
    ; Impedisci spostamento a destra se il conveyor va a sinistra
    call CheckWillyOnConveyor
    jr   nc, .continue_right
    ld   a, (conveyor_dir)
    or   a
    ret  z

.continue_right:
    ld   a, (on_ground)
    or   a
    jr   z, .air_right
    ld   a, (player_speed)
    jr   .speed_right_ok
.air_right:
    ld   a, 2
    ld   hl, jump_frame
    bit  0, (hl)
    jr   z, .speed_right_ok
    inc  a
.speed_right_ok:
    ld   e, a

    ld   a, c
    add  a, e

    ; Limite destro
    cp   PLAYER_MAX_X
    jr   z, .ok_right
    jr   nc, .clamp_right

.ok_right:
    push bc
    add  a, 7
    ld   c, a
    call CheckWillyWallCollision
    pop  bc
    jr   c, save_x

    ld   a, c
    add  a, e
    ld   c, a
    jr   save_x

.clamp_right:
    ld   hl, (room_ptr)
    ld   de, 236           ; Offset per stanza a destra
    add  hl, de
    ld   a, (hl)
    cp   $FF
    jr   z, .no_right_transition

    ld   c, PLAYER_MIN_X
    jp   TriggerRoomChange

.no_right_transition:
    push bc
    ld   a, PLAYER_MAX_X
    add  a, 7
    ld   c, a
    call CheckWillyWallCollision
    pop  bc
    jr   c, save_x
    ld   c, PLAYER_MAX_X

; ===============================================================
; Salvataggio coordinate e aggiornamento animazione
; ===============================================================
save_x:
    ld   (PlayerPos), bc

movePlayer_print:
    ld   a, (body_state)
    inc  a
    cp   3
    jr   nz, .save_state
    ld   a, 0
.save_state:
    ld   (body_state), a
    ret

; -------------------------------------------------------------------
; LoadPositionPlayeinRoom
; Inizializza la posizione di Willy dalle coordinate di default della stanza (OFFSET_POS_WILLY)
; -------------------------------------------------------------------
LoadPositionPlayeinRoom:
    ld   hl, (room_ptr)
    ld   de, OFFSET_POS_WILLY
    add  hl, de
    ld   c, (hl)           ; C = X iniziale
    inc  hl
    ld   b, (hl)           ; B = Y iniziale
    ld   (PlayerPos), bc
    ld   (PlayerPosOld), bc
    ret

; -------------------------------------------------------------------
; InitRoomEntryPositions
; Popola la tabella room_entry_positions (61 stanze) con le coordinate
; di default di ciascuna stanza all'avvio del gioco.
; -------------------------------------------------------------------
InitRoomEntryPositions:
    ld   hl, RoomsListTable
    ld   de, room_entry_positions
    ld   b, 61
.loop:
    push bc
    push de
    ld   e, (hl)
    inc  hl
    ld   d, (hl)
    inc  hl
    push hl

    ld   hl, OFFSET_POS_WILLY
    add  hl, de
    ld   c, (hl)           ; X
    inc  hl
    ld   b, (hl)           ; Y

    pop  hl
    pop  de
    ld   a, c
    ld   (de), a
    inc  de
    ld   a, b
    ld   (de), a
    inc  de

    pop  bc
    djnz .loop
    ret

; -------------------------------------------------------------------
; Gfx_PrintPlayer
; Disegna lo sprite di Willy a video (in software su SCREEN 2)
; -------------------------------------------------------------------
Gfx_PrintPlayer:
    push ix
    push de
    push hl
    push bc

    ; Controlla se la stanza è The Nightmare Room
    ld   hl, (room_ptr)
    ld   de, TheNightmareRoomLayout
    or   a
    sbc  hl, de
    jr   nz, .draw_normal_willy

    ; --- THE NIGHTMARE ROOM: Sprite Maiale (16x16) ---
    ld   a, (direction)
    cp   1
    jr   nz, .maiale_right

    ld   hl, MaialeSpriteLeft
    jr   .calc_maiale_frame

.maiale_right:
    ld   hl, MaialeSpriteRight

.calc_maiale_frame:
    ld   a, (body_state)
    and  3
    add  a, a              ; *2
    add  a, a              ; *4
    add  a, a              ; *8
    add  a, a              ; *16
    add  a, a              ; *32
    ld   e, a
    ld   d, 0
    add  hl, de
    push hl
    pop  ix

    ld   bc, (PlayerPos)
    call Gfx_DrawPixelSprite16x16
    jr   .done_print

.draw_normal_willy:
    ; --- STANDARD WILLY (8x16 = testa 8x8 + corpo 8x8) ---
    ; 1. Testa
    ld   a, (direction)
    cp   1
    jr   nz, .right_head

    ld   ix, Willy + (4 * 8)   ; HEAD_GRAPH_LEFT
    jr   .draw_head

.right_head:
    ld   ix, Willy + (0 * 8)   ; HEAD_GRAPH_RIGHT

.draw_head:
    ld   bc, (PlayerPos)
    call Gfx_DrawPixelSprite8x8

    ; 2. Corpo
    ld   a, (direction)
    cp   1
    jr   nz, .right_body

    ; Corpo a sinistra (tile 5, 6, 7)
    ld   a, (body_state)
    add  a, 5
    add  a, a              ; *2
    add  a, a              ; *4
    add  a, a              ; *8
    ld   e, a
    ld   d, 0
    ld   ix, Willy
    add  ix, de
    jr   .draw_body

.right_body:
    ; Corpo a destra (tile 1, 2, 3)
    ld   a, (body_state)
    add  a, 1
    add  a, a              ; *2
    add  a, a              ; *4
    add  a, a              ; *8
    ld   e, a
    ld   d, 0
    ld   ix, Willy
    add  ix, de

.draw_body:
    ld   bc, (PlayerPos)
    ld   a, b
    add  a, 8
    ld   b, a              ; PlayerY + 8
    call Gfx_DrawPixelSprite8x8

.done_print:
    pop  bc
    pop  hl
    pop  de
    pop  ix
    ret

; -------------------------------------------------------------------
; Gfx_UpdatePlayer
; Cancella e ridisegna Willy solo se mosso, animato, o sovrascritto
; -------------------------------------------------------------------
Gfx_UpdatePlayer:
    push bc
    push de
    push hl

    ; Durante il timer di sicurezza, forza il ridisegno per lampeggiare
    ld   a, (willy_safety_timer)
    or   a
    jr   nz, .player_moved

    ; Controlla se la posizione o animazione sono cambiate
    ld   bc, (PlayerPos)
    ld   de, (player_drawn_pos)
    ld   a, b
    cp   d
    jr   nz, .player_moved
    ld   a, c
    cp   e
    jr   nz, .player_moved

    ld   a, (direction)
    ld   hl, player_old_dir
    cp   (hl)
    jr   nz, .player_moved

    ld   a, (body_state)
    ld   hl, player_old_body
    cp   (hl)
    jr   nz, .player_moved

    ; Willy non si è mosso. Se coperto da un nemico, ridisegnalo
    ld   a, (willy_needs_redraw)
    or   a
    jr   nz, .redraw_overlay_only
    jr   .player_no_change

.player_moved:
    ; Cancella lo sprite dalla vecchia posizione
    ld   a, (player_drawn_pos+1)
    cp   $FF
    jr   z, .redraw_overlay_only

    ld   hl, (room_ptr)
    ld   de, TheNightmareRoomLayout
    or   a
    sbc  hl, de
    jr   nz, .erase_normal_willy

    ; In The Nightmare Room cancella Maiale (16x16)
    ld   bc, (player_drawn_pos)
    call Gfx_ErasePixelSprite16x16
    jr   .redraw_overlay_only

.erase_normal_willy:
    ld   bc, (player_drawn_pos)
    call Gfx_ErasePixelSprite8x8    ; Testa
    ld   bc, (player_drawn_pos)
    ld   a, b
    add  a, 8
    ld   b, a
    call Gfx_ErasePixelSprite8x8    ; Corpo

.redraw_overlay_only:
    ; Lampeggio durante il timer di sicurezza al respawn
    ld   a, (willy_safety_timer)
    or   a
    jr   z, .do_print

    ld   a, (counter)
    and  4
    jr   z, .skip_print_blink

.do_print:
    call Gfx_PrintPlayer

.skip_print_blink:
    ld   bc, (PlayerPos)
    ld   (player_drawn_pos), bc
    ld   a, (direction)
    ld   (player_old_dir), a
    ld   a, (body_state)
    ld   (player_old_body), a

    xor  a
    ld   (willy_needs_redraw), a

.player_no_change:
    pop  hl
    pop  de
    pop  bc
    ret
