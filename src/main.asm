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
    include "settings.asm"
    include "physics_config.asm"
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
    ; 0. Azzera tutta la memoria variabili in RAM ($C000..$C000+RAM_VARS_SIZE-1)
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

    ; --- Risorse Statiche (61 Stanze, Sprite, Font) ---
    include "resources.asm"

; --- Riempimento Cartuccia ROM a 32 KB ($4000..$BFFF) ---
    ds   $C000 - $

; --- Allocazione Variabili in RAM ($C000+) ---
    include "vars.asm"
