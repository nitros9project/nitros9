********************************************************************
* Build - Simple text file creation utility
*
* Edt/Rev  YYYY/MM/DD  Modified by
* Comment
* ------------------------------------------------------------------
*   6      ????/??/??
* From Tandy OS-9 Level Two VR 02.00.01.

;;; build
;;;
;;; Syntax: build <filename>
;;; Function: Builds a text file by copying input from the standard input
;;; device (the keyboard) into the file specified by filename.
;;; Parameters:
;;;      filename    The name of the file you're creating.
;;;
;;; Notes:
;;;
;;; build creates the file, then displays a question mark (?) and waits for you
;;; to type a line. When you type a line and press [ENTER], build writes the
;;; line to the disk. When you finish entering the lines for the new file,
;;; press [ENTER] without any preceding text to close the file and terminate
;;; the operation.
;;; The following example demonstrates how to build a text file named newfile:
;;;
;;;      build newfile [ENTER]
;;;      ? THE POWERS OF THE OS-9 [ENTER]
;;;      ? OPERATING SYSTEM ARE TRULY [ENTER]
;;;      ? FANTASTIC. [ENTER]
;;;      ? [ENTER]
;;;
;;; To view the newly created file, type:
;;;
;;;      list newfile [ENTER]
;;;
;;; The screen displays:
;;;
;;;      THE POWERS OF THE OS-9
;;;      OPERATING SYSTEM ARE TRULY
;;;      FANTASTIC.
;;;
;;; Examples:
;;;
;;; To create a new file called small_file and put into it whatever you type at
;;; the keyboard, type:
;;;
;;;      build small_file [ENTER]
;;;
;;; To direct whatever you type to the printer, type:
;;;
;;;      build /p [ENTER]
;;;
;;; You can use build to transfer, or redirect, data from one file to another.
;;; Instead of the keyboard, this example uses a file named mytext file for the
;;; input device. The output device is Terminal 1.
;;;
;;;      build <mytext /t1 [ENTER]

                    nam       Build
                    ttl       Simple text file creation utility

* Disassembled 98/09/10 23:19:12 by Disasm v1.6 (C) 1988 by RML

                    ifp1
                    use       defsfile        ; the system definitions
                    endc

tylg                set       Prgrm+Objct
atrv                set       ReEnt+rev
rev                 set       $00
edition             set       6

                    mod       eom,name,tylg,atrv,start,size ; module header

fpath               rmb       1               ; the path to the new file
linebuff            rmb       128             ; the line that was typed
stack               rmb       450             ; room for the stack
size                equ       .               ; the size of the data area

name                fcs       /Build/         ; module name
                    fcb       edition         ; edition number

* edition 5 for Level One also gave others read permission:
*                    ldd       #(WRITE.*256)+PREAD.+UPDAT.
start               ldd       #(WRITE.*256)+UPDAT. ; open it to write with read and write permission for the owner
                    os9       I$Create        ; create the file
                    bcs       Exit            ; exit if that failed
                    sta       <fpath          ; save the path
InpLoop             lda       #1              ; standard output
                    leax      <Prompt,pcr     ; point at the prompt
                    ldy       #PromptL        ; all of it
                    os9       I$WritLn        ; print it
                    clra                      ; standard input
                    leax      linebuff,u      ; point at the line buffer
                    ldy       #stack-linebuff ; as many characters as it holds
                    os9       I$ReadLn        ; read a line
                    bcs       Close           ; finish at the end of the input or after any other error
                    cmpy      #$0001          ; is there only a carriage return
                    beq       Close           ; finish if so
                    lda       <fpath          ; get the path to the file
                    os9       I$WritLn        ; write the line
                    bcc       InpLoop         ; go back for the next one if that worked
                    bra       Exit            ; exit with the error

Close               lda       <fpath          ; get the path to the file
                    os9       I$Close         ; close it
                    bcs       Exit            ; exit if that failed
                    clrb                      ; no error
Exit                os9       F$Exit          ; exit with the status in B

Prompt              fcc       "? "            ; ask for a line
PromptL             equ       *-Prompt        ; the length of the prompt

                    emod                      ; module CRC
eom                 equ       *               ; the end of the module
                    end                       ; end of the source
