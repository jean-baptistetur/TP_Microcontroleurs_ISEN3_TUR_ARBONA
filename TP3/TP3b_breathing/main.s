; TP3b_breathing
; LD0 : RC0, actif a 1
; PWM3 sur RC0 via PPS
; Timer2 : MFINTOSC 31,25 kHz (32 us), prescaler 1:1, T2PR = 249
; periode PWM = 8 ms (125 Hz), interruption Timer2 toutes les 8 ms
; PWM3DCH varie de 0 a 250 par pas de 2 (125 pas = 1 s), puis redescend (1 s)
; cycle complet de respiration = 2 s
; Observation oscillo : signal 0/5 V de periode fixe 8 ms (125 Hz) dont la largeur de l'etat haut varie de 0 a 8 ms en 1 s puis redescend en 1 s (cycle de 2 s).
; Observation luminosite : La LED diminue d'intensité jusqu'à s'éteindre, repasse à 100 %, puis redescend à 0 %.

PROCESSOR 18F25K40
#include <xc.inc>

sens equ 0x00                ; variable (Access Bank) : 0 = monte, 1 = descend

; Configuration ================================================================
config FEXTOSC = OFF
config RSTOSC = HFINTOSC_64MHZ
config WDTE = OFF

PSECT   code, abs

org     0x000
goto init

org     0x008
goto High_ISR

org     0x018
goto Low_ISR

org 0x100

; Initialisation
init:
    bcf TRISC, 0             ; RC0 en sortie (LD0)
    banksel ANSELC
    bcf ANSELC, 0            ; RC0 en numerique
    banksel RC0PPS
    movlw 0x07
    movwf RC0PPS             ; RC0 pilote par PWM3
    banksel T2CLKCON
    movlw 0x05
    movwf T2CLKCON           ; horloge Timer2 = MFINTOSC 31,25 kHz
    banksel T2PR
    movlw 249
    movwf T2PR               ; periode 8 ms
    banksel PWM3DCH
    movlw 0
    movwf PWM3DCH            ; on demarre LED eteinte
    clrf PWM3DCL
    banksel PWM3CON
    movlw 0x80
    movwf PWM3CON            ; PWM3 active
    clrf sens                ; on commence par monter
    banksel PIR4
    bcf PIR4, 1              ; efface TMR2IF
    banksel PIE4
    bsf PIE4, 1              ; active l'interruption Timer2 (TMR2IE)
    bsf INTCON, 6            ; PEIE = 1 : interruptions haute priorité autorisées
    bsf INTCON, 7            ; GIE = 1 : interruptions basse priorité autorisées
    banksel T2CON
    movlw 0x80
    movwf T2CON              ; Timer2 ON, prescaler 1:1
    goto loop

loop:
    goto loop                ; boucle infinie vide

; Routines d'interruption ======================================================
High_ISR:
    banksel PIR4
    bcf PIR4, 1           ; efface TMR2IF
    banksel PWM3DCH

    btfsc sens, 0         ; sens = 0 ? on monte, sinon on descend
    goto descend

monte:
    movlw 2
    addwf PWM3DCH	  ; DCH = DCH + 2
    movf PWM3DCH, w       ; W = DCH
    xorlw 250             ; compare W a 250 (resultat = 0 si egaux)
    bnz Low_ISR           ; si DCH != 250, on a fini
    bsf sens, 0           ; DCH = 250 : au prochain coup on descend
    goto Low_ISR

descend:
    movlw 2
    subwf PWM3DCH         ; DCH = DCH - 2
    movf PWM3DCH, w       ; W = DCH (met aussi le drapeau Z a jour)
    bnz Low_ISR           ; si DCH != 0, on a fini
    bcf sens, 0           ; DCH = 0 : au prochain coup on remonte

Low_ISR:
    retfie

end