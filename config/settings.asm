;===========================================================================
; settings.asm - Configuration flags for Jet Set Willy MSX1
;===========================================================================

    IFNDEF ENABLE_EFFECTS
ENABLE_EFFECTS EQU 1
    ENDIF

    IFNDEF ENABLE_MUSIC
ENABLE_MUSIC EQU 1
    ENDIF

    IFNDEF ENABLE_GUARDIAN_COLLISION_DEATH
ENABLE_GUARDIAN_COLLISION_DEATH EQU 1
    ENDIF

;    IFNDEF ENABLE_GUARDIAN_DEBUG_BARS
;ENABLE_GUARDIAN_DEBUG_BARS EQU 0
;    ENDIF

    IFNDEF ENABLE_NASTY_COLLISION_DEATH
ENABLE_NASTY_COLLISION_DEATH EQU 1
    ENDIF

    ; Morte di Willy a bordo dell'ascensore verticale quando, salendo, la testa
    ; urta il soffitto. 0 = sopravvive e l'ascensore lo porta attraverso il soffitto
    IFNDEF ENABLE_LIFT_RIDE_CRUSH_DEATH
ENABLE_LIFT_RIDE_CRUSH_DEATH EQU 0
    ENDIF

    IFNDEF ENABLE_ANIMATE_LIVES
ENABLE_ANIMATE_LIVES EQU 1
    ENDIF

    IFNDEF ENABLE_ROOM_SKIP_KEYS
ENABLE_ROOM_SKIP_KEYS EQU 0
    ENDIF

    IFNDEF ENABLE_RAMP_DEBUG_BARS
ENABLE_RAMP_DEBUG_BARS EQU 0
    ENDIF

;   IFNDEF ENABLE_ROOM_NUMBER
;ENABLE_ROOM_NUMBER EQU 0
;    ENDIF

    IFNDEF ENABLE_GAME_OVER_RESTART
ENABLE_GAME_OVER_RESTART EQU 1
    ENDIF

    IFNDEF ENABLE_FAST_CLOCK_TEST
ENABLE_FAST_CLOCK_TEST EQU 0
    ENDIF

    IF ENABLE_FAST_CLOCK_TEST != 0
CLOCK_TICKS_PER_MINUTE EQU 10    ; Test rapido: 1 secondo reale = 1 minuto di gioco
    ELSE
CLOCK_TICKS_PER_MINUTE EQU 2000  ; Normale: 40 secondi reali = 1 minuto di gioco (a 50Hz)
    ENDIF

    IFNDEF ENABLE_MASTER_BEDROOM_VECCHIA
ENABLE_MASTER_BEDROOM_VECCHIA EQU 1
    ENDIF

    IFNDEF ENABLE_VICTORY_SCREEN
ENABLE_VICTORY_SCREEN EQU 1
    ENDIF

    ; Sprite di Willy predefinito all'accensione (si cambia nella schermata iniziale):
    ; 0 = standard (cappello), 1 = pigiama con berretto da notte
    IFNDEF ENABLE_WILLY_PYJAMA_SPRITE
ENABLE_WILLY_PYJAMA_SPRITE EQU 1
    ENDIF

    ; Modalita' video predefinita all'accensione (si cambia nella schermata iniziale):
    ; 0 = a colori, 1 = bianco e nero (nero / grigio / bianco),
    ; 2 = arcade (stile cabinato anni '80: colori neon su fondo nero)
    IFNDEF DEFAULT_SCREEN_MODE
DEFAULT_SCREEN_MODE EQU 0
    ENDIF

    ; Modalita' arcade: effetto scanline CRT (le linee dispari di ogni
    ; cella usano una tonalita' piu' scura dello stesso colore)
    IFNDEF ENABLE_ARCADE_SCANLINES
ENABLE_ARCADE_SCANLINES EQU 1
    ENDIF

    ; Modalita' arcade: font in grassetto (tratti spessi 2 pixel, come i
    ; caratteri dei cabinati)
    IFNDEF ENABLE_ARCADE_BOLD_FONT
ENABLE_ARCADE_BOLD_FONT EQU 1
    ENDIF
