; TP2c_timer2_interruption
; LED_MATRIX (CMD_MATRIX) : RB5, sortie vers J4
; Tcy (durée d'un cycle) : 1 / 16 MHz = 62,5 ns
; 10 µs en cycles : 10 µs / 62,5 ns = 160 cycles
; 160 < 256 donc prédiviseur 1:1 et postdiviseur 1:1
; Choix : T2PR = 160 - 1 = 159 -> 160 ticks x 62,5 ns = 10 µs exactement
; Signal : RB5 inversée toutes les 10 µs -> carré de période 20 µs = 50 kHz
; Interruption Timer2 en haute priorité, inversion de RB5 dans High_ISR
; Observation à 10 µs (T2PR = 159) : il n'y a pas d'imprécision, tout est clair
; Observation à 2 µs (T2PR = 31) : il n'y a pas d'imprécision et de double traits, tout est clair

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog timer

PSECT   code, abs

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
    call  init_led
    call  init_t2
    call  init_int
    goto  loop

; Routine d'initialisation de la broche LED_MATRIX
init_led:
    banksel ANSELB
    bcf   ANSELB, 5            ; RB5 numérique
    banksel TRISB
    bcf   TRISB, 5             ; RB5 en sortie (LED_MATRIX)
    banksel LATB
    bcf   LATB, 5              ; RB5 à 0 au départ
    return

; Routine d'initialisation du Timer2
init_t2:
    banksel T2CLKCON
    movlw 0x01
    movwf T2CLKCON             ; source Fosc/4 = 16 MHz
    banksel T2PR
    movlw 31
    movwf T2PR                 ; 160 ticks x 62,5 ns = 10 µs
    banksel T2CON
    movlw 0x80
    movwf T2CON                ; Timer2 ON, prédiviseur 1:1, postdiviseur 1:1
    return

; Routine d'initialisation des interruptions
init_int:
    banksel PIR4
    bcf   PIR4, 1              ; flag TMR2IF à 0 au départ
    banksel IPR4
    bsf   IPR4, 1              ; TMR2IP = 1 : interruption Timer2 en haute priorité
    banksel PIE4
    bsf   PIE4, 1              ; TMR2IE = 1 : interruption Timer2 autorisée
    banksel INTCON
    bsf   INTCON, 5            ; IPEN = 1 : niveaux de priorité activés
    bsf   INTCON, 7            ; GIEH = 1 : interruptions haute priorité autorisées
    return

; Boucle infinie
loop:
    goto  loop

; Routines d'interruption
High_ISR:
    banksel PIR4
    bcf   PIR4, 1              ; flag remis à 0, sinon l'interruption se redéclenche
    banksel LATB
    btg   LATB, 5              ; inverse RB5 (LED_MATRIX)
    retfie f                   ; retour rapide : restaure WREG, STATUS et BSR

Low_ISR:
    retfie

end