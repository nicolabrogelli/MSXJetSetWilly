;===========================================================================
; main.asm - Jet Set Willy for MSX1
; Entry Point and Cartridge Header (Standard 32KB Plain ROM Cartridge)
; Target: Z80 @ 3.58MHz, TMS9918A VDP SCREEN 2, AY-3-8910 PSG
;===========================================================================

    OUTPUT "out/jsw_msx.rom"

    ORG $4000

    ; --- MSX Cartridge Header (16 bytes) ---
    db "AB"                     ; Cartridge ROM ID ("AB" = auto-start cartridge)
    dw Begin                    ; Execution entry point
    db 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0   ; Reserved

    ; --- System & Architecture Modules ---
    include "../config/settings.asm"
    include "../config/physics_config.asm"
    include "constants.asm"
    include "macro.asm"
    include "bios.asm"
    include "hooks.asm"
    include "input.asm"
    include "audio.asm"
    include "vdp.asm"

    ; --- Gameplay, Physics, Player, Enemy, HUD & Items Modules ---
    include "items.asm"
    include "hud.asm"
    include "physics.asm"
    include "player.asm"
    include "enemy.asm"
    include "game.asm"

Begin:
    ; 0. Abilita la seconda meta' della ROM a 32KB in Page 2 ($8000..$BFFF)
    ;    Il BIOS MSX all'avvio mappa automaticamente solo Page 1 ($4000..$7FFF).
    call RSLREG                ; A = registro slot primari (porta $A8)
    rrca
    rrca
    and  3                     ; A = slot primario di Page 1 (0..3)
    ld   c, a
    ld   b, 0
    ld   hl, EXPTBL
    add  hl, bc
    ld   a, (hl)               ; Bit 7 = 1 se lo slot primario e' espanso
    and  $80
    jr   z, .slot_not_exp
    ld   hl, SLTTBL
    add  hl, bc
    ld   a, (hl)               ; Registro mirror dei secondari
    rrca
    rrca
    and  3                     ; Subslot di Page 1 (0..3)
    rlca
    rlca                       ; Sposta nei bit 2-3
    or   $80                   ; Imposta flag slot espanso (bit 7)
.slot_not_exp:
    or   c                     ; Combina slot primario (bit 0-1) -> A = Slot ID
    ld   h, $80                ; HL = $8000 (Page 2)
    call ENASLT                ; Mappa la cartuccia anche in Page 2

    ; 1. Azzera tutta la memoria variabili in RAM ($C000..$C000+RAM_VARS_SIZE-1)
    ld   hl, $C000
    ld   de, $C001
    ld   bc, RAM_VARS_SIZE - 1
    xor  a
    ld   (hl), a
    ldir

    ; 1. Disabilita il suono del click tastiera
    ld   (CLIKSW), a

    ; 2. Inizializza l'audio PSG (AY-3-8910)
    call Audio_Init

    ; 3. Inizializza il VDP in SCREEN 2 con Name Table lineare 1:1
    call VDP_SetScreen2

    ; 4. Installa l'hook VBlank su H.TIMI ($FD9F) per il timing a 50Hz
    call InstallVBlankHook

    ; 5. Mostra la schermata iniziale (Title Screen)
    jp   ShowTitleScreen

    ; --- Risorse Statiche (59 Stanze, Sprite, Font) ---
    include "resources.asm"

; --- Riempimento Cartuccia ROM a 32 KB ($4000..$BFFF) ---
    ds   $C000 - $

; --- Allocazione Variabili in RAM ($C000+) ---
    include "vars.asm"
