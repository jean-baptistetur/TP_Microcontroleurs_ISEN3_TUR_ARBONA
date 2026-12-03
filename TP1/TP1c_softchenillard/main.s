; Projet : TP1c_softchenillard

PROCESSOR 18F25K40
#include <xc.inc>

; Configuration
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog timer

PSECT   code, abs

compteur	EQU  0x20           ; position de la LED, 0 à 7
tempo_L		EQU  0x21           ; octet faible du compteur de pas
tempo_H		EQU  0x22           ; octet fort du compteur de pas
sens		EQU  0x23           ; sens mémorisé
indice_led      EQU  0x24           ; indice_led des LEDs
reste		EQU  0x25           ; nombre de décalages restants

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
    banksel ANSELC             ; banque 15 : ANSELC (F21h) hors banque d'accès
    clrf   ANSELC              ; ANSELC = 0x00 : RC0-7 numériques
    clrf   TRISC               ; TRISC = 0x00 : RC0-7 en sorties (LD0-7)
    banksel ANSELA             ; banque 15 : ANSELA (F11h) hors banque d'accès
    clrf   ANSELA              ; ANSELA = 0x00 : RA0-7 numériques (dont B0 et B1)
    setf   TRISA               ; TRISA = 0xFF : RA0-7 en entrées (dont B0 et B1)
    clrf   compteur            ; départ sur LD0
    clrf   tempo_L
    clrf   tempo_H
    clrf   sens                ; chenillard à l'arrêt
    goto   loop

B0:
    incf   compteur, f         ; LED suivante
    return

B1:
    decf   compteur, f         ; LED précédente
    return

check_if_out_of_range:
    movlw  7
    andwf  compteur, f         ; 8 devient 0, 255 devient 7
    return

affiche:
    movlw  1
    movwf  indice_led               ; départ : LD0 seule
    movf   compteur, w
    movwf  reste               ; nombre de décalages = position
decale:
    movf   reste, f            ; Z = 1 si reste = 0
    btfsc  STATUS, 2
    goto   allumer
    rlncf  indice_led, f            ; LED décalée d'un cran à gauche (Rotate left No carry on File)
    decf   reste, f
    goto   decale
allumer:
    movf   indice_led, w
    movwf  LATC                ; indice_led affiché sur LD0-7
    return

; Boucle infinie
loop:
    btfsc  PORTA, 7            ; B0 appuyé (0) : saute le goto
    goto   test_B1
    movlw  1
    movwf  sens                ; sens = montée
test_B1:
    btfsc  PORTA, 6            ; B1 appuyé (0) : saute le goto
    goto   temps
    movlw  2
    movwf  sens                ; sens = descente
temps:
    incf   tempo_L, f          ; octet faible +1
    bnz loop                   ; branch if not zero
    incf   tempo_H, f          ; octet fort +1
    bnz loop		       ; branch if not zero
    btfsc  sens, 0             ; sens = montée ?
    call   B0
    btfsc  sens, 1             ; sens = descente ?
    call   B1
    call   check_if_out_of_range
    call   affiche
    goto   loop

; Routines d'interruption
High_ISR:
    retfie

Low_ISR:
    retfie

end