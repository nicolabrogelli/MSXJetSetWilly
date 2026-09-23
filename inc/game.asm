;===========================================================================
; game.asm - Game Loop, Transitions, Life/Death, Screens & Victory for MSX1
;===========================================================================

title_str_1:        db "JET SET WILLY - MSX1"
title_str_2:        db "ORIGINALLY BY MATTHEW SMITH"
title_str_sep:      db "----------------------------"
title_str_goal:     db "COLLECT ALL ITEMS IN MANSION"
title_str_start:    db "  > > PRESS ENTER TO START < <  "
title_str_ctrl_hdr: db "CONTROLS:"
title_str_ctrl_1:   db "   O: LEFT       P: RIGHT       "
title_str_ctrl_2:   db "   Z: JUMP   ENTER: START      "

game_over_str:      db "GAME OVER"
play_again_str:     db "PLAY AGAIN? (Y/N)"

victory_str_1:      db "CONGRATULATIONS!"
victory_str_2:      db "WILLY HAS CLEANED THE MANSION!"
victory_str_3:      db "NOW HE CAN GO TO BED!"

;---------------------------------------------------------------------------
; VDP_ClearScreenBlack
; Pulisce completamente lo schermo SCREEN 2 a nero
;---------------------------------------------------------------------------
VDP_ClearScreenBlack:
    push af
    push bc
    push de
    push hl
    ; 1. Pulisci PGT (6144 byte da $0000)
    ld   hl, VRAM_PGT
    ld   bc, $1800
    xor  a
    call FILVRM

    ; 2. Pulisci PCT (6144 byte da $2000) con colore nero su nero ($11)
    ld   hl, VRAM_PCT
    ld   bc, $1800
    ld   a, $11
    call FILVRM

    pop  hl
    pop  de
    pop  bc
    pop  af
    ret

;---------------------------------------------------------------------------
; ShowTitleScreen
; Schermata iniziale: disegna titolo, comandi e attende SPACE o FIRE
;---------------------------------------------------------------------------
ShowTitleScreen:
    ; Imposta bordo a nero e pulisci schermo
    ld   a, MSX_BLACK
    call VDP_SetBorderColor
    call VDP_ClearScreenBlack

    ; Disegna banner e informazioni
    ld   hl, title_str_1
    ld   b, 1
    ld   c, 6
    ld   e, 20
    ld   d, $A1                ; Giallo su nero
    call VDP_PrintString

    ld   hl, title_str_2
    ld   b, 3
    ld   c, 2
    ld   e, 27
    ld   d, $71                ; Ciano su nero
    call VDP_PrintString

    ld   hl, title_str_sep
    ld   b, 4
    ld   c, 2
    ld   e, 28
    ld   d, $51                ; Blu chiaro su nero
    call VDP_PrintString

    ; Disegna Willy a X=104, Y=56
    ld   bc, $3868
    ld   ix, Willy + (0 * 8)
    call Gfx_DrawPixelSprite8x8
    ld   bc, $4068
    ld   ix, Willy + (1 * 8)
    call Gfx_DrawPixelSprite8x8
    ld   bc, $3868
    ld   a, WHITE | $40
    call Gfx_SetEnemyColorAttributes

    ; Disegna Maria / VecchiaSprite a X=136, Y=56
    ld   bc, $3888
    ld   ix, VecchiaSprite
    call Gfx_DrawPixelSprite16x16
    ld   bc, $3888
    ld   a, YELLOW | $40
    call Gfx_SetEnemyColorAttributes

    ld   hl, title_str_goal
    ld   b, 10
    ld   c, 2
    ld   e, 28
    ld   d, $31                ; Verde chiaro su nero
    call VDP_PrintString

    ld   hl, title_str_start
    ld   b, 12
    ld   c, 5
    ld   e, 22
    ld   d, $B1                ; Giallo brillante su nero
    call VDP_PrintString

    ld   hl, title_str_sep
    ld   b, 14
    ld   c, 2
    ld   e, 28
    ld   d, $51
    call VDP_PrintString

    ld   hl, title_str_ctrl_hdr
    ld   b, 15
    ld   c, 11
    ld   e, 9
    ld   d, $F1                ; Bianco su nero
    call VDP_PrintString

    ld   hl, title_str_ctrl_1
    ld   b, 16
    ld   c, 2
    ld   e, 28
    ld   d, $B1
    call VDP_PrintString

    ld   hl, title_str_ctrl_2
    ld   b, 17
    ld   c, 2
    ld   e, 28
    ld   d, $B1
    call VDP_PrintString

    ld   hl, title_str_sep
    ld   b, 19
    ld   c, 2
    ld   e, 28
    ld   d, $51
    call VDP_PrintString


    ; Ciclo attesa pressione tasto (Space, Return, Joystick Trigger)
.title_wait_loop:
    ei
    halt

    ; Lampeggia "PRESS SPACE / FIRE KEY"
    ld   a, (counter)
    and  16
    jr   z, .blink_on
    ld   hl, title_str_start
    ld   b, 12
    ld   c, 0
    ld   e, 32
    ld   d, $B1
    call VDP_PrintString
    jr   .check_start_key
.blink_on:
    ld   hl, title_str_start
    ld   b, 12
    ld   c, 0
    ld   e, 32
    ld   d, $71
    call VDP_PrintString

.check_start_key:
    ; Controlla Space (Row 8, Bit 0)
    ld   a, 8
    call SNSMAT
    bit  0, a
    jr   z, .start_pressed

    ; Controlla Return (Row 7, Bit 7)
    ld   a, 7
    call SNSMAT
    bit  7, a
    jr   z, .start_pressed

    ; Controlla Joystick 1 Trigger
    ld   a, 0
    call GTTRIG
    or   a
    jr   nz, .start_pressed

    ; Controlla Joystick 2 Trigger
    ld   a, 1
    call GTTRIG
    or   a
    jr   nz, .start_pressed

    jr   .title_wait_loop

.start_pressed:
    ; Pulisci schermo e avvia la partita
    call VDP_ClearScreenBlack
    call ResetFullGameState
    jp   LoadRoomAndRestart

;---------------------------------------------------------------------------
; ResetFullGameState
; Inizializza tutte le variabili di gioco per l'inizio di una partita
;---------------------------------------------------------------------------
ResetFullGameState:
    ld   a, INITIAL_LIVES
    ld   (willy_lives), a

    xor  a
    ld   (items_collected), a
    ld   (body_state), a
    ld   (direction), a
    ld   (velocity_y), a
    ld   (jump_pressed), a
    ld   (coyote_timer), a
    ld   (jump_frame), a
    ld   (jump_dir), a
    ld   (transition_active), a
    ld   (game_objective_completed), a
    ld   a, RESPAWN_SAFETY_TIME
    ld   (willy_safety_timer), a
    ld   a, 1
    ld   (on_ground), a
    ld   (enemy_update_rate), a
    ld   a, 3
    ld   (player_speed), a
    dec  a
    ld   (player_air_speed), a

    ; Reset item
    call ResetItemsTable

    ; Tabella ingressi stanze
    call InitRoomEntryPositions

    ; Inizializza HUD (orologio, vite, status line)
    call InitHUD

    ; Stanza iniziale di default: The Bathroom (oppure TheOffLicenceLayout se preferito)
    ld   hl, TheBathroomLayout
    ld   (room_ptr), hl

    ; Inizializza sincronizzazione frame counter
    ld   hl, (counter)
    ld   (last_frame_counter), hl
    ret

;---------------------------------------------------------------------------
; TriggerRoomChange
; Gestisce la transizione alla stanza adiacente
; Input: A = nuovo Room ID, C = Willy X, B = Willy Y
;---------------------------------------------------------------------------
TriggerRoomChange:
    cp   61
    ret  nc

    push bc
    ld   hl, RoomsListTable
    ld   c, a
    ld   b, 0
    add  hl, bc
    add  hl, bc
    ld   e, (hl)
    inc  hl
    ld   d, (hl)                   ; DE = puntatore layout nuova stanza
    pop  bc

    ld   a, d
    or   e
    ret  z                         ; Se NULL, ignora

    ld   (room_ptr), de

    ld   a, (on_ground)
    ld   (room_change_grounded), a

    ; Reset fisica
    xor  a
    ld   (velocity_y), a
    ld   (jump_start_y), a
    ld   (jump_pressed), a
    ld   (coyote_timer), a
    ld   (jump_frame), a
    ld   (jump_dir), a
    ld   (on_ground), a

    ; Rampa
    ld   a, c
    cp   PLAYER_MIN_X
    jr   z, .set_guard_left
    cp   PLAYER_MAX_X
    jr   z, .set_guard_right

    ; Transizione verticale
    xor  a
    ld   (ramp_entry_guard), a
    ld   a, b
    cp   48
    jr   c, .check_vert_ramp
    ld   a, (room_change_grounded)
    or   a
    jr   z, .ramp_done
.check_vert_ramp:
    call Phys_CheckRampOnRoomChange
    jr   .ramp_done

.set_guard_left:
    ld   a, 1
    ld   (ramp_entry_guard), a
    ld   (ramp_entry_guard_dir), a
    ld   a, PLAYER_MIN_X + 16
    ld   (ramp_entry_guard_x), a
    jr   .ramp_done

.set_guard_right:
    ld   a, 1
    ld   (ramp_entry_guard), a
    ld   a, 2
    ld   (ramp_entry_guard_dir), a
    ld   a, PLAYER_MAX_X - 16
    ld   (ramp_entry_guard_x), a

.ramp_done:
    ld   (PlayerPos), bc
    ld   (PlayerPosOld), bc

    ; Salva coordinate di ingresso
    push bc
    call DetermineCurrentRoomID
    ld   hl, room_entry_positions
    ld   e, a
    ld   d, 0
    add  hl, de
    add  hl, de
    pop  bc
    ld   a, c
    ld   (hl), a
    inc  hl
    ld   a, b
    ld   (hl), a

    ld   a, 1
    ld   (transition_active), a

    jp   LoadRoomAndRestart

;---------------------------------------------------------------------------
; LoadRoomAndRestart
; Carica, allestisce e visualizza la stanza corrente (room_ptr)
;---------------------------------------------------------------------------
LoadRoomAndRestart:
    call DetermineCurrentRoomID
    call Phys_LoadRoomSettings

    ; Disegna layout stanza, nastri, rampe, nome
    call VDP_DrawRoom
    call VDP_DrawConveyorsAndRamps
    call VDP_PrintRoomName

    ; Oggetti e nemici
    call Items_DrawRoom
    call Enemy_LoadRoom

    ; Coordinate Willy
    ld   a, (transition_active)
    or   a
    jr   nz, .skip_default_pos
    call LoadPositionPlayeinRoom
    jr   .after_pos
.skip_default_pos:
    xor  a
    ld   (transition_active), a
.after_pos:

    ; Colore bordo hardware
    ld   hl, (room_ptr)
    ld   de, OFFSET_BORDER_COLOR
    add  hl, de
    ld   a, (hl)
    and  7
    ld   (room_border_color), a
    call VDP_SetBorderColor

    ; Riga di stato HUD e icone vite
    call Gfx_DrawStatusLineFull
    call Gfx_PrintWillyLives

    ; Disegna Willy
    ld   a, $FF
    ld   (player_drawn_pos+1), a
    call Gfx_PrintPlayer

    ; Inizializza sincronizzazione frame counter per il loop
    ld   hl, (counter)
    ld   (last_frame_counter), hl

;---------------------------------------------------------------------------
; MainGameLoop
; Loop principale sincronizzato a 25 fps (ogni 2 tick del VBlank a 50Hz)
;---------------------------------------------------------------------------
MainGameLoop:
.sync_loop:
    ei
    halt
    ld   hl, (counter)
    ld   de, (last_frame_counter)
    or   a
    sbc  hl, de
    ld   a, l
    cp   2
    jr   c, .sync_loop

    ld   hl, (counter)
    ld   (last_frame_counter), hl

    ; Timer invulnerabilità post-morte
    ld   a, (willy_safety_timer)
    or   a
    jr   z, .no_safety_dec
    dec  a
    ld   (willy_safety_timer), a
.no_safety_dec:

    ; 1. Rendering nemici
    call Enemy_RenderRoom

    ; 2. Rendering giocatore
    call Gfx_UpdatePlayer

    ; 3. Aggiorna orologio
    call Time_UpdateClock

    ; 4. Audio
    IF ENABLE_EFFECTS != 0
    call Audio_UpdateJumpSound
    ENDIF
    IF ENABLE_MUSIC != 0
    call Audio_UpdateMusic
    ENDIF

    ; 5. Animazione vite
    IF ENABLE_ANIMATE_LIVES != 0
    call Gfx_PrintWillyLives
    ENDIF

    ; 6. Salva posizioni per il prossimo frame
    ld   bc, (PlayerPos)
    ld   (PlayerPosOld), bc

    ; 7. Input controlli
    call Input_CheckCtrl           ; Ritorna D: bit 0 = Sinistra, bit 1 = Destra
    call MovePlayer
    call Phys_ApplyGravity
    call Phys_ApplyConveyor
    call Enemy_Update
    call Items_CheckCollision

    ; 8. Condizione di vittoria
    IF ENABLE_VICTORY_SCREEN != 0
    call CheckVictoryCondition
    jp   c, TriggerVictory
    ENDIF

    ; 9. Morte per contatto Nasty
    IF ENABLE_NASTY_COLLISION_DEATH != 0
    call Phys_CheckNastyCollision
    jr   c, WillyDies
    ENDIF

    ; 10. Morte per collisione con Guardiano
    call CheckCollision
    jr   c, .guardian_collision

    jp   MainGameLoop

.guardian_collision:
    IF ENABLE_GUARDIAN_COLLISION_DEATH != 0
    jr   WillyDies
    ELSE
    jp   MainGameLoop
    ENDIF

;---------------------------------------------------------------------------
; WillyDies
; Gestione morte di Willy: decrementa vite, controlla game over e respawn
;---------------------------------------------------------------------------
WillyDies:
    ld   hl, willy_lives
    ld   a, (hl)
    or   a
    jr   z, .game_over
    dec  (hl)
    jr   z, .game_over
    jr   .normal_respawn

.game_over:
    IF ENABLE_GAME_OVER_RESTART != 0
    jp   TriggerGameOver
    ELSE
    ld   a, 1
    ld   (willy_lives), a
    jr   .normal_respawn
    ENDIF

.normal_respawn:
    ; Schermo e bordo a nero
    ld   a, MSX_BLACK
    call VDP_SetBorderColor
    call VDP_ClearScreenBlack

    ; Pausa respawn (~0.5s = 25 frame)
    ld   b, 25
.death_pause:
    ei
    halt
    djnz .death_pause

    ; Reset fisica
    xor  a
    ld   (velocity_y), a
    ld   (jump_pressed), a
    ld   (coyote_timer), a
    ld   (jump_frame), a
    ld   (jump_dir), a
    ld   a, 1
    ld   (on_ground), a
    ld   a, RESPAWN_SAFETY_TIME
    ld   (willy_safety_timer), a

    ; Riposiziona Willy al punto di ingresso della stanza
    call DetermineCurrentRoomID
    ld   hl, room_entry_positions
    ld   e, a
    ld   d, 0
    add  hl, de
    add  hl, de
    ld   c, (hl)
    inc  hl
    ld   b, (hl)
    ld   (PlayerPos), bc
    ld   (PlayerPosOld), bc

    ld   a, 1
    ld   (transition_active), a

    jp   LoadRoomAndRestart

;---------------------------------------------------------------------------
; TriggerGameOver
; Sequenza Monty Python: discesa del Piede gigante sulla Botte, GAME OVER e Play Again
;---------------------------------------------------------------------------
TriggerGameOver:
    ld   a, MSX_BLACK
    call VDP_SetBorderColor
    call VDP_ClearScreenBlack

    ; Disegna Willy immobile a X=124, Y=96
    ld   bc, $607C
    ld   ix, Willy + (0 * 8)
    call Gfx_DrawPixelSprite8x8
    ld   bc, $687C
    ld   ix, Willy + (1 * 8)
    call Gfx_DrawPixelSprite8x8
    ld   bc, $607C
    ld   a, WHITE | $40
    call Gfx_SetEnemyColorAttributes

    ; Disegna BotteSprite a X=120, Y=112
    ld   bc, $7078
    ld   ix, BotteSprite
    call Gfx_DrawPixelSprite16x16
    ld   bc, $7078
    ld   a, RED | $40
    call Gfx_SetEnemyColorAttributes

    ; Nome stanza corrente a riga 16
    call VDP_PrintRoomName

    ; Riga di stato a riga 18
    call Gfx_DrawStatusLineFull

    ; Discesa del Piede (da Y=0 a Y=96 con passo 2 pixel)
    ld   b, 0
.foot_loop:
    push bc

    ; Cancella posizione precedente
    ld   a, b
    or   a
    jr   z, .no_erase_prev
    sub  2
    ld   b, a
    ld   c, 120
    call Gfx_ClearPixelSprite8x8
    ld   c, 128
    call Gfx_ClearPixelSprite8x8
.no_erase_prev:
    pop  bc
    push bc

    ; A Y=96, cancella Willy prima che il piede atterri
    ld   a, b
    cp   96
    jr   nz, .draw_foot_sprite
    push bc
    ld   b, 96
    ld   c, 124
    call Gfx_ClearPixelSprite8x8
    ld   b, 104
    ld   c, 124
    call Gfx_ClearPixelSprite8x8
    pop  bc

.draw_foot_sprite:
    ld   c, 120
    ld   ix, PiedeSprite
    call Gfx_DrawPixelSprite16x16
    ld   c, 120
    ld   a, YELLOW | $40
    call Gfx_SetEnemyColorAttributes

    halt
    pop  bc
    ld   a, b
    add  a, 2
    ld   b, a
    cp   98
    jr   c, .foot_loop

    ; Pausa dopo lo schiacciamento
    ld   b, 35
.foot_pause:
    halt
    djnz .foot_pause

    ; Scritta GAME OVER a riga 5
    ld   hl, game_over_str
    ld   b, 5
    ld   c, 11
    ld   e, 9
    ld   d, $61                ; Rosso scuro su nero
    call VDP_PrintString

    ; Scritta PLAY AGAIN a riga 8
    ld   hl, play_again_str
    ld   b, 8
    ld   c, 7
    ld   e, 17
    ld   d, $B1                ; Giallo brillante su nero
    call VDP_PrintString


    ; Attesa scelta Y / N / Space / Return
.game_over_choice:
    halt

    ; Tasto 'Y' (Row 5, Bit 4)
    ld   a, 5
    call SNSMAT
    bit  4, a
    jr   z, .play_again_yes

    ; Tasto 'N' (Row 4, Bit 3)
    ld   a, 4
    call SNSMAT
    bit  3, a
    jr   z, .play_again_no

    ; Space / Return -> torna al titolo
    ld   a, 8
    call SNSMAT
    bit  0, a
    jr   z, .play_again_no
    ld   a, 7
    call SNSMAT
    bit  7, a
    jr   z, .play_again_no

    jr   .game_over_choice

.play_again_yes:
    call VDP_ClearScreenBlack
    call ResetFullGameState
    jp   LoadRoomAndRestart

.play_again_no:
    jp   ShowTitleScreen

;---------------------------------------------------------------------------
; CheckVictoryCondition
; Verifica se si verificano le 3 condizioni di vittoria:
; 1. Tutti gli oggetti raccolti
; 2. Stanza Master Bedroom
; 3. Willy tocca il letto/conveyor
;---------------------------------------------------------------------------
CheckVictoryCondition:
    push bc
    push de
    push hl

    ; 1. Tutti gli item raccolti?
    ld   a, (game_objective_completed)
    or   a
    jr   nz, .check_bedroom
    ld   a, (items_collected)
    cp   TOTAL_ITEMS
    jr   c, .no_victory

.check_bedroom:
    ; 2. Stanza Master Bedroom?
    ld   a, (current_room)
    cp   ROOM_MASTER_BEDROOM
    jr   z, .check_conveyor
    ld   hl, (room_ptr)
    ld   de, MastreBedRoomLayout
    or   a
    sbc  hl, de
    jr   nz, .no_victory

.check_conveyor:
    ; 3. Su conveyor?
    call CheckWillyOnConveyor
    jr   c, .victory_yes

    ; Check overlap bounding box con conveyor
    ld   a, (conveyor_len)
    or   a
    jr   z, .no_victory

    ld   bc, (PlayerPos)
    ld   a, (conveyor_row)
    add  a, a
    add  a, a
    add  a, a
    ld   e, a
    add  a, 7
    ld   d, a
    ld   a, b
    cp   d
    jr   nc, .no_victory
    add  a, 15
    cp   e
    jr   c, .no_victory

    ld   a, (conveyor_col)
    add  a, a
    add  a, a
    add  a, a
    ld   e, a
    ld   hl, conveyor_len
    ld   a, (conveyor_col)
    add  a, (hl)
    add  a, a
    add  a, a
    add  a, a
    dec  a
    ld   d, a
    ld   a, c
    cp   d
    jr   nc, .no_victory
    add  a, 15
    cp   e
    jr   c, .no_victory

.victory_yes:
    pop  hl
    pop  de
    pop  bc
    scf
    ret

.no_victory:
    pop  hl
    pop  de
    pop  bc
    or   a
    ret

;---------------------------------------------------------------------------
; TriggerVictory
; Schermata di vittoria
;---------------------------------------------------------------------------
TriggerVictory:
    ld   a, MSX_DARK_BLUE
    call VDP_SetBorderColor
    call VDP_ClearScreenBlack

    ld   hl, victory_str_1
    ld   b, 6
    ld   c, 8
    ld   e, 16
    ld   d, $B1
    call VDP_PrintString

    ld   hl, victory_str_2
    ld   b, 9
    ld   c, 1
    ld   e, 30
    ld   d, $F1
    call VDP_PrintString

    ld   hl, victory_str_3
    ld   b, 12
    ld   c, 5
    ld   e, 21
    ld   d, $71
    call VDP_PrintString


    ; Disegna Willy che dorme / immobile
    ld   bc, $807C
    ld   ix, Willy + (0 * 8)
    call Gfx_DrawPixelSprite8x8
    ld   bc, $887C
    ld   ix, Willy + (1 * 8)
    call Gfx_DrawPixelSprite8x8
    ld   bc, $807C
    ld   a, WHITE | $40
    call Gfx_SetEnemyColorAttributes

.victory_wait:
    halt
    ; Attende Space o Return
    ld   a, 8
    call SNSMAT
    bit  0, a
    jr   z, .victory_done
    ld   a, 7
    call SNSMAT
    bit  7, a
    jr   z, .victory_done
    jr   .victory_wait

.victory_done:
    jp   ShowTitleScreen
