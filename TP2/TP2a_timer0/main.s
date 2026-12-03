; TP2a_timer0
; LDM1 : RB4 (LED_M), allumée à 1
; Tcy (durée d'un cycle) : 1 / 16 MHz = 62,5 ns ==> inverse de Fcy
; 0,5 s en cycles : 0,5 s / 62,5 ns = 8 000 000 cycles
; prescaler >= 8 000 000 / 256 (nombre de valeurs max) = 31 250
; prescaler = 32768
; période = 32768 x 62,5 x 10^-9 = 2.048
; nombre de période = 0.5 / 2.048 = 244
; 244 x 2.048 = 0.4997s pas trop d'erreur
; Choix : prédiviseur 1:32768 -> période 2,048 ms ; TMR0H = 243 -> 244 périodes = 0,4997 s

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
    banksel ANSELB
    bcf   ANSELB, 4            ; RB4 numérique
    banksel TRISB
    bcf   TRISB, 4             ; RB4 en sortie (LDM1)
    banksel LATB
    bcf   LATB, 4              ; LDM1 éteinte au départ
    banksel T0CON1
    movlw 0x4F
    movwf T0CON1               ; source Fosc/4 (16 MHz), prédiviseur 1:32768, période 2,048 ms
    banksel TMR0H
    movlw 243
    movwf TMR0H                ; périodes 244 périodes = 0,4997 s
    banksel T0CON0
    movlw 0x80
    movwf T0CON0               ; Timer0 ON, mode 8 bits, met le postcaler à 1
    goto  loop

; Boucle infinie
loop:
    banksel PIR0
    btfss PIR0, 5              ; bit 5 = TMR0IF, 1 si le Timer0 a expiré
    goto  loop
    bcf   PIR0, 5              ; flag remis à 0
    banksel LATB               ; selectionne le registre
    btg   LATB, 4              ; inverse LDM1 (bit toggle f)
    goto  loop

; Routines d'interruption
High_ISR:
    retfie

Low_ISR:
    retfie

end