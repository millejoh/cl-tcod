;;;; -*- Mode: lisp; coding: utf-8-unix -*- ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;80

(in-package :cl-user)

;;;; The documentation for this package is generated using the CLOD library.
;;;;
;;;; The following command is used: (tcod and clod systems must be
;;;; loaded into the running lisp image first)
;;;;

#+nil
(clod:document-package :tcod "tcod.org"
                       :title "CL-TCOD"
                       :internal-symbols? nil
                       :brief-methods t
                       :author "Paul Sexton"
                       :email "eeeickythump@gmail.com")


;;;
;;; Windows users: change the string "libtcod-mingw.dll" to reflect the name
;;; of your libtcod library (DLL file).
;;;
;;; Colours are passed to C as integers. There is also a system mapping
;;; - make a colour from R, G, B values using COMPOSE-COLOUR.
;;; - break down a colour into R, G and B values using DECOMPOSE-COLOUR.
;;; - to start the colour system call START-COLOURS.
;;; - to make a new colour and associate it with a name, use MAKE-COLOUR.

(declaim (optimize (speed 0) (safety 2) (debug 3)))

#+sbcl (declaim (sb-ext:muffle-conditions sb-ext:compiler-note))


(in-package :tcod)

(eval-when (:compile-toplevel :load-toplevel :execute)
 (pushnew :tcod *features*))

;;; Comment this out if you want cl-tcod to be 'fast' rather than 'safe and
;;; maximally debuggable'
(eval-when (:compile-toplevel :load-toplevel :execute)
 (pushnew :tcod-debug *features*))


#+tcod-debug (declaim (optimize (speed 0) (safety 3) (debug 3)))
#-tcod-debug (declaim (optimize (speed 3) (safety 1) (debug 0)))


;;; CFFI 0.10.0 started using Babel to "encode" strings. This breaks extended
;;; ASCII characters when the default encoding scheme of :UTF-8 is used, ie C
;;; will receive different characters from those which are sent to it by the
;;; Lisp program. To actually pass the literal string to C, we need to change
;;; the encoding scheme to ISO-8859-1.
;;;

(setf cffi:*default-foreign-encoding* :iso-8859-1)

;;; If debug mode is on, force compiler to explicitly enforce type declarations
;;; for function arguments, raising an error when a type mismatch occurs.
(eval-when (:compile-toplevel :load-toplevel :execute)
  (setf defstar:*check-argument-types-explicitly?*
        #+tcod-debug t
        #-tcod-debug nil))


;;;; <<Libraries>> ============================================================


#+darwin
(dolist (path '(#p"/opt/local/lib/" #p"/usr/local/lib/"))
  (pushnew path cffi:*foreign-library-directories*))

#+windows
(dolist (path '(#p"/Users/millejoh/Library/libtcod-1.2.4/" #p"/Users/millejoh/Library/"))
  (pushnew path cffi:*foreign-library-directories*))

;;; We need direct access to SDL because libtcod 1.5.1rc1 does not report
;;; mouse buttons correctly (or at least, reading them via CFFI gives
;;; strange, random results.)

#+tcod-legacy
(progn
  (define-foreign-library libsdl2
    (:darwin "libSDL2.dylib")
    (:unix "libSDL2.so")
    (:windows "SDL2.dll")
    (t (:default "libsdl2")))

  (defvar *libsdl2-loaded* nil)

  (eval-when (:load-toplevel :execute)
    (unless *libsdl2-loaded*
      (use-foreign-library libsdl2)
      (setf *libsdl2-loaded* t))))

#+tcod2
(progn
  (define-foreign-library utf8proc
    (:windows "utf8proc.dll"))

  (define-foreign-library sdl3
    (:windows "SDL3.dll"))

  (define-foreign-library zlib1
    (:windows "zlib1.dll"))

  (eval-when (:load-toplevel :execute)
    (unless *libtcod-loaded*
      (use-foreign-library sdl3)
      (use-foreign-library zlib1)
      (use-foreign-library utf8proc)
      (use-foreign-library libtcod)
      (setf *libtcod-loaded* t))))

#+tcod-legacy
(define-foreign-library libtcod
    (:darwin "libtcod.dylib")
  (:windows #-libtcod-debug "libtcod.dll"
            #+libtcod-debug "libtcod-debug.dll")
  (:unix #+libtcod-debug "libtcod-debug.so"
         #-libtcod-debug "libtcod.so")
  (t (:default "libtcod")))


(defvar *libtcod-loaded* nil
  "Global variable, set to non-nil once libtcod is loaded. This is to
avoid crashes which occur in some CL implementations when you load
an already-loaded foreign library.")

(defvar *root-console-initialised?* nil
  "Set to T once `console-init-root' has been called.")

#+tcod-legacy
(eval-when (:load-toplevel :execute)
  (unless *libtcod-loaded*
    (use-foreign-library libtcod)
    (setf *libtcod-loaded* t)))

;; Returns an 8-bit integer.
;; bit 1: lbutton
;; bit 2: mbutton
;; bit 3: rbutton
;; The arguments xptr and yptr can be null pointers.
(defcfun ("SDL_GetMouseState" sdl-get-mouse-state) :int
  (xptr :pointer) (yptr :pointer))


;;;; <<Macros>> ===============================================================


;;; The following are some wrapper macros to ease the creation
;;; of `type-safe' CFFI wrappers to C functions.


(defmacro define-c-enum (name &rest vals)
  "Defines both the CFFI =enum= type, and a lisp type of the same
name which is satisified by any of the values allowed by the enum type."
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (progn
       (defcenum ,name ,@vals)
       (deftype ,(if (listp name) (car name) name) ()
         '(member ,@(mapcar #'(lambda (val)
                                (if (listp val) (car val) val))
                            vals))))))


(defmacro define-c-bitfield (name &rest clauses)
  "Defines both the CFFI bitfield, and a lisp type of the same name, which
is satisfied by a list containing only bitfield keywords as members."
  (flet ((make-predicate (sym)
           (intern (concatenate 'string (string sym) "-PREDICATE"))))
    `(eval-when (:compile-toplevel :load-toplevel :execute)
       (progn
         (defbitfield ,name ,@clauses)
         (defun ,(make-predicate name) (ls)
           (and (listp ls)
                (null (set-difference
                       ls ',(mapcar #'car clauses)))))
         (deftype ,name ()
           '(satisfies ,(make-predicate name)))))))


(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun prepend-percent (sym)
    (intern (concatenate 'string "%%" (string sym)))))


(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun c-type->lisp-type (c-type)
    "Given a CFFI foreign type, return an equivalent lisp type."
    (case c-type
      (:boolean 'boolean)
      (:int 'int)
      (:unsigned-int 'uint)
      (:char 'signed-char)
      (:unsigned-char 'uchar)
      (:uint8 'uint8)
      (:uint32 'uint32)
      (:float 'single-float)
      (:double 'double-float)
      (:pointer (type-of (null-pointer)))
      (:string 'string)
      (:void t)
      (otherwise
       (if (simple-type? c-type)
           c-type
           (error "In C-TYPE->LISP-TYPE: unrecognised C type `~S'." c-type))))))


(defmacro define-c-function ((foreign-fn-name fn-name) return-type args
                             &body body)
  "Format is similar to =CFFI:DEFCFUN=, except that:
1. The function arguments are wrapped in a set of outer parentheses.
2. Everything after this `arguments' term is considered to be the body
   of the wrapper function. Within this body, the macro =(call-it)=
   will call the actual C function. If =call-it= is called with no arguments,
   it will pass all the arguments given to the wrapper function, to the
   C function. Otherwise it will pass whatever arguments it is given, to
   the C function (similar to =call-next-method=).
3. If there is nothing after the function arguments, then the wrapper function
   body will automatically consist of a single call to the underlying
   C function."
  (let ((args-no-rest (remove '&rest args)))
    `(progn
       (cond
         ((null (cffi:foreign-symbol-pointer ,foreign-fn-name))
          (warn "Foreign function not found: ~S" ,foreign-fn-name))
         (t
          (defcfun (,foreign-fn-name ,(prepend-percent fn-name)) ,return-type
            ,@args)
          (defun* (,fn-name -> ,(c-type->lisp-type return-type))
              ,(mapcar #'(lambda (clause)
                           `(,(first clause) ,(c-type->lisp-type (second clause))
                             ,@(cddr clause)))
                args-no-rest)
            ,@(if (stringp (car body)) (list (pop body)) nil)
            ,(if body
                 `(macrolet ((call-it (&rest callargs)
                               (cons ',(prepend-percent fn-name)
                                     (or callargs '(,@(mapcar #'car
                                                       args-no-rest))))))
                    ,@body)
                 `(,(prepend-percent fn-name) ,@(mapcar #'car
                                                        args-no-rest)))))))))



(defmacro define-c-type (name foreign-type)
  "Define both a CFFI foreign type, and a corresponding lisp type of the same
name."
  `(progn
     (defctype ,name ,foreign-type)
     (deftype ,name () ',(c-type->lisp-type foreign-type))))


(defmacro clamp (low hi expr)
  "Return the numeric value of EXPR, constrained to the range [LOW ... HI]."
  `(min ,hi (max ,low ,expr)))


;;;; <<Types>> ================================================================


(deftype uint32 () `(unsigned-byte 32))
(deftype uint24 () `(unsigned-byte 24))
(deftype uint16 () `(unsigned-byte 16))
(deftype uint8 () `(unsigned-byte 8))
(deftype uint () `(unsigned-byte ,(* 8 (foreign-type-size :int))))
(deftype int () `(signed-byte ,(* 8 (foreign-type-size :int))))
(deftype uchar () `(unsigned-byte ,(* 8 (foreign-type-size :unsigned-char))))
(deftype signed-char () `(signed-byte ,(* 8 (foreign-type-size :char))))

(deftype sint16 () `(signed-byte 16))

(deftype ucoord () `(integer 0 1000))


(define-c-type colournum :unsigned-int)

;; TCOD_Error
(define-c-enum tcod-error
  :tcod-e-ok
  :tcod-e-error
  :tcod-e-invalid-argument
  :tcod-e-out-of-memory
  :tcod-e-requires-attention
  :tcod-e-warn)

;; TCOD_color_t
;; This is seldom used -- colournums are used instead (see above).
(defcstruct colour-struct
  (r :uint8)
  (g :uint8)
  (b :uint8))


;; TCOD_renderer_t (enum)
(define-c-enum renderer
  :RENDERER-GLSL
  :RENDERER-OPENGL
  :RENDERER-SDL)


;; TCOD_keycode_t (enum)
(define-c-enum
    #-darwin keycode
    #+darwin (keycode :uint32)
  :NONE
  :ESCAPE
  :BACKSPACE
  :TAB
  :ENTER
  :SHIFT
  :CONTROL
  :ALT
  :PAUSE
  :CAPSLOCK
  :PAGEUP
  :PAGEDOWN
  :END
  :HOME
  :UP
  :LEFT
  :RIGHT
  :DOWN
  :PRINTSCREEN
  :INSERT
  :DELETE
  :LWIN
  :RWIN
  :APPS
  :key-0
  :key-1
  :key-2
  :key-3
  :key-4
  :key-5
  :key-6
  :key-7
  :key-8
  :key-9
  :KP0
  :KP1
  :KP2
  :KP3
  :KP4
  :KP5
  :KP6
  :KP7
  :KP8
  :KP9
  :KPADD
  :KPSUB
  :KPDIV
  :KPMUL
  :KPDEC
  :KPENTER
  :F1
  :F2
  :F3
  :F4
  :F5
  :F6
  :F7
  :F8
  :F9
  :F10
  :F11
  :F12
  :NUMLOCK
  :SCROLLLOCK
  :SPACE
  :CHAR
  :TEXT)


;;; TCOD_key_t
#-darwin
(defcstruct key-press
  (vk keycode)
  (c :char)
  (text :char :count 32)
  (flag-pressed :bool)
  (flag-lalt :bool)
  (flag-lctrl :bool)
  (flag-lmeta :bool)
  (flag-ralt :bool)
  (flag-rctrl :bool)
  (flag-rmeta :bool)
  (flag-shift :bool))

;;; Horrendous problems getting this to work on OSX. The `keycode' enum type
;;; must be a 4-byte int (forced in its definition above).
#+darwin
(defcstruct key-press
  (vk keycode)
  (c :uint8)
  (text :uint8 :count 32)
  (flag-pressed :uint8)
  (flag-lalt :uint8)
  (flag-lctrl :uint8)
  (flag-lmeta :uint8)
  (flag-ralt :uint8)
  (flag-rctrl :uint8)
  (flag-rmeta :uint8)
  (flag-shift :uint8))


(defstruct key
  "The structure used by CL-TCOD to represent key-press events. Corresponds
to the structure used by libtcod."
  (vk :none :type keyword)
  (c #\null :type character)
  (pressed nil :type boolean)
  (lalt nil :type boolean)
  (lctrl nil :type boolean)
  (lmeta nil :type boolean)
  (ralt nil :type boolean)
  (rctrl nil :type boolean)
  (rmeta nil :type boolean)
  (shift nil :type boolean))


(define-c-enum event
  (:EVENT-NONE 0)
  (:EVENT-KEY-PRESS 1)
  (:EVENT-KEY-RELEASE 2)
  (:EVENT-KEY 3)                        ; PRESS | RELEASE
  (:EVENT-MOUSE-MOVE 4)
  (:EVENT-MOUSE-PRESS 8)
  (:EVENT-MOUSE-RELEASE 16)
  (:EVENT-MOUSE 28)                     ; MOVE | PRESS | RELEASE
  (:EVENT-ANY 31))


(define-c-enum drawing-character
  (:CHAR-HLINE 196)
  (:CHAR-VLINE 179)
  (:CHAR-NE 191)
  (:CHAR-NW 218)
  (:CHAR-SE 217)
  (:CHAR-SW 192)
  (:CHAR-TEEW 180)
  (:CHAR-TEEE 195)
  (:CHAR-TEEN 193)
  (:CHAR-TEES 194)
  (:CHAR-CROSS 197)
  ;; Double walls
  (:CHAR-DHLINE 205)
  (:CHAR-DVLINE 186)
  (:CHAR-DNE 187)
  (:CHAR-DNW 201)
  (:CHAR-DSE 188)
  (:CHAR-DSW 200)
  (:CHAR-DTEEW 181)
  (:CHAR-DTEEE 198)
  (:CHAR-DTEEN 208)
  (:CHAR-DTEES 210)
  (:CHAR-DCROSS 206)
  ;; Blocks
  (:CHAR-BLOCK1 178)
  (:CHAR-BLOCK2 177)
  (:CHAR-BLOCK3 176)
  ;; Arrows
  (:CHAR-ARROW-N 24)
  (:CHAR-ARROW-S 25)
  (:CHAR-ARROW-E 26)
  (:CHAR-ARROW_W 27)
  ;; Arrows without tail
  (:CHAR-ARROW2-N 30)
  (:CHAR-ARROW2-S 31)
  (:CHAR-ARROW2-E 16)
  (:CHAR-ARROW2-W 17)
  ;; Double arrows
  (:CHAR-DARROW2-H 29)
  (:CHAR-DARROW2-V 18)
  ;; GUI stuff
  (:CHAR-CHECKBOX-UNSET 224)
  (:CHAR-CHECKBOX-SET 225)
  (:CHAR-RADIO-UNSET 9)
  (:CHAR-RADIO-SET 10)
  ;; Subpixel resolution kit
  (:CHAR-SUBP-NW 226)
  (:CHAR-SUBP-NE 227)
  (:CHAR-SUBP-N 228)
  (:CHAR-SUBP-SE 229)
  (:CHAR-SUBP-DIAG 230)
  (:CHAR-SUBP-E 231)
  (:CHAR-SUBP-SW 232)
  ;; Miscellaneous
  (:CHAR-SMILIE 1)
  (:CHAR-SMILIE-INV 2)
  (:CHAR-HEART 3)
  (:CHAR-DIAMOND 4)
  (:CHAR-CLUB 5)
  (:CHAR-SPADE 6)
  (:CHAR-BULLET 7)
  (:CHAR-BULLET-INV 8)
  (:CHAR-MALE 11)
  (:CHAR-FEMALE 12)
  (:CHAR-NOTE 13)
  (:CHAR-NOTE-DOUBLE 14)
  (:CHAR-LIGHT 15)
  (:CHAR-EXCLAM-DOUBLE 19)
  (:CHAR-PILCROW 20)
  (:CHAR-SECTION 21)
  (:CHAR-POUND 156)
  (:CHAR-MULTIPLICATION 158)
  (:CHAR-FUNCTION 159)
  (:CHAR-RESERVED 169)
  (:CHAR-HALF 171)
  (:CHAR-ONE-QUARTER 172)
  (:CHAR-COPYRIGHT 184)
  (:CHAR-CENT 189)
  (:CHAR-YEN 190)
  (:CHAR-CURRENCY 207)
  (:CHAR-THREE-QUARTERS 243)
  (:CHAR-DIVISION 246)
  (:CHAR-GRADE 248)
  (:CHAR-UMLAUT 249)
  (:CHAR-POW1 251)
  (:CHAR-POW3 252)
  (:CHAR-POW2 253)
  (:CHAR-BULLET-SQUARE 254))

;; TCOD_colctrl_t (enum)
(define-c-enum colctrl
  (:COLCTRL-1 1)
  :COLCTRL-2
  :COLCTRL-3
  :COLCTRL-4
  :COLCTRL-5
  (:COLCTRL-NUMBER 5)
  :COLCTRL-FORE-RGB
  :COLCTRL-BACK-RGB
  :COLCTRL-STOP )

;; TCOD_bkgnd_flag_t (enum)
(define-c-enum background-flag
  :NONE
  :SET
  :MULTIPLY
  :LIGHTEN
  :DARKEN
  :SCREEN
  :COLOR-DODGE
  :COLOR-BURN
  :ADD
  :ADDA
  :BURN
  :OVERLAY
  :ALPH)


(define-c-enum alignment
  :LEFT
  :CENTER
  :RIGHT)


(define-c-bitfield key-state
  (:KEY-PRESSED 1)
  (:KEY-RELEASED 2))


(define-c-bitfield custom-font-flags
  (:FONT-LAYOUT-ASCII-IN-COL 1)
  (:FONT-LAYOUT-ASCII-IN-ROW 2)
  (:FONT-TYPE-GREYSCALE 4)
  (:FONT-LAYOUT-TCOD 8))


(define-c-enum noise-type
  (:NOISE-DEFAULT 0)
  (:NOISE-PERLIN 1)
  (:NOISE-SIMPLEX 2)
  (:NOISE-WAVELET 4))


(define-c-enum rng-algorithm            ; TCOD_random_algo_t
  :RNG-MT
  :RNG-CMWC)

(define-c-enum rng-distribution         ; TCOD_distribution_t
  :DISTRIBUTION-LINEAR
  :DISTRIBUTION-GAUSSIAN
  :DISTRIBUTION-GAUSSIAN-RANGE
  :DISTRIBUTION-GAUSSIAN-INVERSE
  :DISTRIBUTION-GAUSSIAN-RANGE-INVERSE)


(define-c-enum fov-algorithm
    :FOV-BASIC
    :FOV-DIAMOND
    :FOV-SHADOW
    :FOV-PERMISSIVE-0
    :FOV-PERMISSIVE-1
    :FOV-PERMISSIVE-2
    :FOV-PERMISSIVE-3
    :FOV-PERMISSIVE-4
    :FOV-PERMISSIVE-5
    :FOV-PERMISSIVE-6
    :FOV-PERMISSIVE-7
    :FOV-PERMISSIVE-8
    :FOV-RESTRICTIVE)


;; TCOD_console_t
(define-c-type console :pointer)

;; TCOD_bsp_t = a struct
;; but all variables pass a pointer to this struct
(define-c-type bsp-ptr :pointer)


;; TCOD_random_t = pointer to void
(define-c-type randomptr :pointer)


;; TCOD_parser_t = pointer to void
(define-c-type parser :pointer)


;; TCOD_zip_t = pointer to void
(define-c-type zipptr :pointer)


;; TCOD_mouse_t
(defcstruct mouse-state
  (x :int)
  (y :int)
  (dx :int)
  (dy :int)
  (cx :int)
  (cy :int)
  (dcx :int)
  (dcy :int)
  (lbutton :boolean)
  (rbutton :boolean)
  (mbutton :boolean)
  (lbutton-pressed :boolean)
  (rbutton-pressed :boolean)
  (mbutton-pressed :boolean)
  (wheel-up :boolean)
  (wheel-down :boolean))

(defstruct mouse
  "Structure used by CL-TCOD to represent mouse status."
  (x 0 :type uint16) ;; absolute position
  (y 0 :type uint16)
  (dx 0 :type sint16) ;; movement since last update in pixels
  (dy 0 :type sint16)
  (cx 0 :type uint16) ;; cell coordinates in the root console
  (cy 0 :type uint16)
  (dcx 0 :type sint16)  ;; movement since last update in console cells
  (dcy 0 :type sint16)
  (lbutton nil :type boolean)                ;; left button status
  (rbutton nil :type boolean)                ;; right button status
  (mbutton nil :type boolean)                ;; middle button status
  (lbutton-pressed nil :type boolean)        ;; left button pressed event
  (rbutton-pressed nil :type boolean)        ;; right button pressed event
  (mbutton-pressed nil :type boolean)        ;; middle button pressed event
  (wheel-up nil :type boolean)
  (wheel-down nil :type boolean))

;; TCOD_image_t = pointer to void
(define-c-type image :pointer)

;; TCOD_noise_t = pointer to void
(define-c-type noise :pointer)

;; TCOD_heightmap_t = a struct
;; but all functions pass/take pointers to heightmaps
(define-c-type heightmap-ptr :pointer)

;; TCOD_map_t = pointer to void
(define-c-type mapptr :pointer)

;; TCOD_path_t = pointer to void
(define-c-type a*-path :pointer)

;; TCOD_dijkstra_t = pointer to void
(define-c-type dijkstra-path :pointer)


;;;; <<Utilities>> ============================================================


(defun* (get-bit -> boolean) ((n integer) (pos uint8))
  "Return the bit at position POS within the integer N (represented as
a bitfield). POS = 1 refers to the 1's (rightmost) bit."
  ;;(/= 0 (logand n (expt 2 (1- pos))))
  (logtest n (ash 1 (1- pos))))



(defvar *root* (null-pointer) "The root console.")
(defparameter +NULL+ (null-pointer) "The null pointer.")
(defconstant +NOISE-DEFAULT-HURST+ 0.5
  "Default Hurst exponent for noise functions.")
(defconstant +NOISE-DEFAULT-LACUNARITY+ 2.0
  "Default lacunarity for noise functions.")


(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun simple-type? (sym)
    "* Arguments
- SYM :: A symbol.
* Return Value
Boolean.
* Description
Returns =T= if =SYM= names a non-class type, such as can be
defined by [[deftype]]."
    (handler-case (typep t sym)
      (error () (return-from simple-type? nil)))
    t))



(defun* (make-simple-key -> key) ((ch character))
  (make-key :vk :char :c ch))


(defun* (same-keys? -> boolean) ((key1 key) (key2 key))
  (and (key-p key1) (key-p key2)
       (eql (key-vk key1) (key-vk key2))
       (eql (key-c key1) (key-c key2))
       (eql (key-shift key1) (key-shift key2))
       (eql (or (key-lalt key1) (key-ralt key1))
            (or (key-lalt key2) (key-ralt key2)))
       (eql (or (key-lctrl key1) (key-rctrl key1))
            (or (key-lctrl key2) (key-rctrl key2)))
       (eql (or (key-lmeta key1) (key-rmeta key1))
            (or (key-lmeta key2) (key-rmeta key2)))))

;;;; tcod.lisp ends here ======================================================
