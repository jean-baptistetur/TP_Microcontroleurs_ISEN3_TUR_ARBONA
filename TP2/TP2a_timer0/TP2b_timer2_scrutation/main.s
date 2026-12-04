; TP2b_timer2_scrutation
; LED_MATRIX (CMD_MATRIX) : RB5, sortie vers J4
; Tcy (durée d'un cycle) : 1 / 16 MHz = 62,5 ns
; Base de temps réduite pour durcir la précision : 2 µs
; 2 µs en cycles : 2 µs / 62,5 ns = 32 cycles
; 32 < 256 donc prédiviseur 1:1 et postdiviseur 1:1
; Choix : T2PR = 32 - 1 = 31 -> 32 ticks x 62,5 ns = 2 µs exactement
; Signal : RB5 inversée toutes les 2 µs -> carré de période 4 µs = 250 kHz
; Observation à 10 µs (T2PR = 159) ==> les imprécisions sont à peine visibles
; Observation à 2 µs (T2PR = 31) ==> les traits verticaux sont distincs et doublés soulignant l'imprécision
; Observation d'un retard de 280 ns à 2µs, ce qui est conséquent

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
    movwf T2PR                 ; 32 ticks x 62,5 ns = 2 µs
    banksel T2CON
    movlw 0x80
    movwf T2CON                ; Timer2 ON, prédiviseur 1:1, postdiviseur 1:1
    return

; Boucle infinie
loop:
    banksel PIR4
    btfss PIR4, 1              ; bit 1 = TMR2IF, 1 si le Timer2 a expiré
    goto  loop
    bcf   PIR4, 1              ; flag remis à 0
    banksel LATB
    btg   LATB, 5              ; inverse RB5 (LED_MATRIX)
    goto  loop

; Routines d'interruption
High_ISR:
    retfie

Low_ISR:
    retfie

end