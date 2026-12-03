; TP1b_ram
; LEDs LD0-7 : RC0-RC7 (PORTC)

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog timer

PSECT   code, abs

compteur_L   EQU  0x20
compteur_H   EQU  0x21
compteur_HH  EQU  0x22          ; Pour mieux comprendre le fonctionnement du programme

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
    banksel ANSELC             ; Mode analogique/numérique
    clrf   ANSELC              ; RC0-7 numériques
    clrf   TRISC               ; RC0-7 en sorties (LD0-7)
    clrf   compteur_L          ; octet faible à 0
    clrf   compteur_H          ; octet fort à 0
    clrf   compteur_HH
    goto   loop

; Boucle infinie
loop:
    incf   compteur_L, f       ; octet faible +1, résultat dans compteur_L
    btfsc  STATUS, 2           ; bit 2 = Z, 1 si compteur_L vient de passer 255 à 0
    incf   compteur_H, f       ; si Z = 1 : octet fort +1
    btfsc  STATUS, 0
    incf   compteur_HH, f      ; 
    movf   compteur_HH, w      ; Met l'octet de poids fort dans le registre WREG
    movwf  LATC                ; WREG vers LATC : octet fort affiché sur LD0-7
    goto   loop                

; Routines d'interruption
High_ISR:
    retfie

Low_ISR:
    retfie

end