; TP3a_pwm
; LD0 : RC0, actif a 1
; PWM3 sur RC0 via PPS (Peripheral Pin Select) ==> permet de connecter une entrée/sortie de périphérique à une GPIO
; Timer2 : horloge MFINTOSC 31,25 kHz (32 us), prescaler 1:1, T2PR = 249
; periode = 250 x 32 us = 8 ms, frequence 125 Hz
; rapport cyclique : 20 %
; Observation oscillo : le rapport cyclique affiche 20% de 5V et 80 % de 0 V (masse)
; Observation luminosite : plus le rapport cyclique est faible, moins la LED brille

PROCESSOR 18F25K40
#include <xc.inc>

   
; Configuration ================================================================
config FEXTOSC = OFF           ; Pas de source d'horloge externe
config RSTOSC = HFINTOSC_64MHZ ; Horloge interne de 64 MHz
config WDTE = OFF              ; Desactiver le watchdog	timer
	
PSECT   code, abs
   
; Vecteur de reset =============================================================
org     0x000
goto init 
   
; Vecteur d'interruption haute priorite ========================================
org     0x008
goto High_ISR 

; Vecteur d'interruption basse priorite ========================================
org     0x018
goto Low_ISR 

; Programme principal ==========================================================
org 0x100   

; Initialisation 
init:
    bcf TRISC, 0             ; RC0 en sortie (LD0)
    banksel ANSELC
    bsf ANSELC, 0            ; RC0 en analogique
    banksel RC0PPS
    movlw 0x07
    movwf RC0PPS          ; RC0 pilote par PWM3 (code 0x07)
    banksel T2CLKCON
    movlw 0x05
    movwf T2CLKCON        ; horloge Timer2 = MFINTOSC 31,25 kHz
    banksel T2PR
    movlw 249
    movwf T2PR            ; periode 250 x 32 us = 8 ms
    banksel PWM3DCH
    movlw 50
    movwf PWM3DCH         ; 200/1000 = 20 %
    clrf PWM3DCL
    banksel PWM3CON
    movlw 0x80
    movwf PWM3CON         ; PWM3 active
    banksel T2CON
    movlw 0x80
    movwf T2CON           ; Timer2 ON, prescaler 1:1
    goto loop

loop:
    ; Boucle infinie
    goto loop

; Routines d'interruption ======================================================    
High_ISR:
    retfie
    
Low_ISR:  
    retfie
     
end