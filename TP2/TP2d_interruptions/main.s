; TP2d_interruptions
; LDM1 : RB4 (LED_M), allumée à 1
; LD0-LD7 : RC0-RC7 (PORTC), allumées à 1
; Tcy (durée d'un cycle) : 1 / 16 MHz = 62,5 ns
;
; LDM1 : période 1,28 s -> inversée toutes les 0,64 s (Timer0, basse priorité)
; 0,64 s en cycles : 0,64 s / 62,5 ns = 10 240 000 cycles = 2^14 x 5^4
; Timer0 8 bits : cycles = (TMR0H + 1) x prescaler x postscaler
; 5^4 = 125 x 5 : TMR0H + 1 = 125 (TMR0H = 124) et postscaler 1:5
; il reste 2^14 : prescaler 1:16384
; Vérification : 125 x 16384 x 5 = 10 240 000 cycles = 0,64 s exactement
;
; Chenillard : 125 ms par LED (Timer2, haute priorité)
; 125 ms en cycles : 2 000 000 = 2^7 x 5^6, pas réalisable directement
; (période max 256, postscaler max 16 : on n'atteint que 5^4)
; Solution : base de temps de 1 ms, chenillmard avancé 1 fois sur 125
; 1 ms en cycles : 16 000 = 125 x 128
; Timer2 : T2PR = 124 (125 ticks), prescaler 1:128, postscaler 1:1
; Vérification : 125 x 128 = 16 000 cycles = 1 ms exactement
; 125 interruptions x 1 ms = 125 ms exactement, 8 LEDs = 1 s

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog timer

PSECT   code, abs

compteur   EQU  0x20           ; compteur de millisecondes du chenillard

; Vecteur de reset
org     0x000
goto init

; Vecteur d'interruption haute priorite
org     0x008
goto High_ISR

; Vecteur d'interruption basse priorite
org     0x018
goto Low_ISR

; Programme principal
org 0x100

; Initialisation
init:
    movlw 125
    movwf compteur             ; 125 interruptions de 1 ms = 125 ms
    call  init_led
    call  init_t0
    call  init_t2
    call  init_int
    goto  loop

; Routine d'initialisation des LEDs
init_led:
    banksel ANSELB
    bcf   ANSELB, 4            ; RB4 numérique
    banksel TRISB
    bcf   TRISB, 4             ; RB4 en sortie (LDM1)
    banksel LATB
    bcf   LATB, 4              ; LDM1 éteinte au départ
    banksel ANSELC
    clrf  ANSELC               ; RC0-7 numériques
    banksel TRISC
    clrf  TRISC                ; RC0-7 en sorties (LD0-7)
    banksel LATC
    movlw 0x01
    movwf LATC                 ; chenillard : LD0 seule allumée au départ
    return

; Routine d'initialisation du Timer0 (LDM1)
init_t0:
    banksel T0CON1
    movlw 0x4E
    movwf T0CON1               ; source Fosc/4 = 16 MHz, prescaler 1:16384
    banksel TMR0H
    movlw 124
    movwf TMR0H                ; 125 ticks de 1,024 ms = 128 ms
    banksel T0CON0
    movlw 0x84
    movwf T0CON0               ; Timer0 ON, 8 bits, postscaler 1:5 -> 640 ms
    return

; Routine d'initialisation du Timer2 (chenillard)
init_t2:
    banksel T2CLKCON
    movlw 0x01
    movwf T2CLKCON             ; source Fosc/4 = 16 MHz
    banksel T2PR
    movlw 124
    movwf T2PR                 ; 125 ticks
    banksel T2CON
    movlw 0xF0
    movwf T2CON                ; Timer2 ON, prescaler 1:128, postscaler 1:1 -> 1 ms
    return

; Routine d'initialisation des interruptions
init_int:
    banksel PIR0
    bcf   PIR0, 5              ; flag TMR0IF à 0 au départ
    banksel PIR4
    bcf   PIR4, 1              ; flag TMR2IF à 0 au départ
    banksel IPR0
    bcf   IPR0, 5              ; TMR0IP = 0 : interruption Timer0 en basse priorité
    banksel IPR4
    bsf   IPR4, 1              ; TMR2IP = 1 : interruption Timer2 en haute priorité
    banksel PIE0
    bsf   PIE0, 5              ; TMR0IE = 1 : interruption Timer0 autorisée
    banksel PIE4
    bsf   PIE4, 1              ; TMR2IE = 1 : interruption Timer2 autorisée
    banksel INTCON
    bsf   INTCON, 5            ; IPEN = 1 : niveaux de priorité activés
    bsf   INTCON, 7            ; GIEH = 1 : interruptions haute priorité autorisées
    bsf   INTCON, 6            ; GIEL = 1 : interruptions basse priorité autorisées
    return

; Boucle infinie
loop:
    goto  loop

; Routines d'interruption
High_ISR:
    banksel PIR4
    bcf   PIR4, 1              ; flag TMR2IF remis à 0
    decfsz compteur, f         ; compteur - 1, saute la ligne suivante si 0
    retfie f                   ; pas encore 125 ms : retour rapide
    movlw 125
    movwf compteur             ; 125 ms écoulées : compteur rechargé
    banksel LATC
    rlncf LATC, f              ; LED décalée d'un cran (LD7 revient sur LD0)
    retfie f                   ; retour rapide : restaure WREG, STATUS et BSR

Low_ISR:
    banksel PIR0
    bcf   PIR0, 5              ; flag TMR0IF remis à 0
    banksel LATB
    btg   LATB, 4              ; inverse LDM1
    retfie

end