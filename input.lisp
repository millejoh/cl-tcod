;;;; -*- Mode: lisp; coding: utf-8-unix -*- ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;80

(in-package :tcod)

;;;; <<Keyboard input>> ========================================================

#-darwin
(defun key->keypress (keyptr)
  (with-foreign-slots ((vk c text flag-pressed flag-lalt flag-lctrl flag-lmeta flag-ralt
                           flag-rctrl flag-rmeta flag-shift)
                       keyptr (:struct key-press))
    (make-key :vk vk
              :c (code-char c)
              :pressed flag-pressed
              :lalt flag-lalt
              :ralt flag-ralt
              :lctrl flag-lctrl
              :rctrl flag-rctrl
              :lmeta flag-lmeta
              :rmeta flag-rmeta
              :shift flag-shift)))


#+darwin
(defun key->keypress (keyptr)
  (with-foreign-slots ((vk c text flag-pressed flag-lalt flag-lctrl flag-lmeta flag-ralt
                           flag-rctrl flag-rmeta flag-shift)
                       keyptr (:struct key-press))
    ;; (loop for i from 0 upto 45 do
    ;;   (format t "~D:~S " i (mem-ref keyptr :uint8 i)))
    ;; (terpri)
    (make-key :vk vk :c (code-char c)
              :pressed (not (zerop flag-pressed))
              :lalt (not (zerop flag-lalt))
              :ralt (not (zerop flag-ralt))
              :lctrl (not (zerop flag-lctrl))
              :rctrl (not (zerop flag-rctrl))
              :lmeta (not (zerop flag-lmeta))
              :rmeta (not (zerop flag-rmeta))
              :shift (not (zerop flag-shift)))))


  ;; (make-key
  ;;  :vk (foreign-slot-value keyptr '(:struct key-press) 'vk)
  ;;  :c (code-char (foreign-slot-value keyptr '(:struct key-press) 'c))
  ;;  :pressed (foreign-slot-value keyptr '(:struct key-press) 'flag-pressed)
  ;;  :lalt (foreign-slot-value keyptr '(:struct key-press) 'flag-lalt)
  ;;  :lctrl (foreign-slot-value keyptr '(:struct key-press) 'flag-lctrl)
  ;;  :ralt (foreign-slot-value keyptr '(:struct key-press) 'flag-ralt)
  ;;  :rctrl (foreign-slot-value keyptr '(:struct key-press) 'flag-rctrl)
  ;;  :shift (foreign-slot-value keyptr '(:struct key-press) 'flag-shift)))


(defun key-bitfield->vk (key-bf)
  (foreign-enum-keyword 'keycode
                        (logand (ash key-bf -16) #x00FF)))


(defcfun ("TCOD_console_check_for_keypress" console-check-for-keypress)
    (:struct key-press)
  (flags key-state))

;;; changed from :bool to :int even though it is a bool in TCOD definition
;;; CFFI bug, see https://bugs.launchpad.net/cffi/+bug/1517578
(defcfun ("TCOD_console_wait_for_keypress" %console-wait-for-keypress)
    (:struct key-press)
  (flush? :int))

(defun console-wait-for-keypress (flush?)
  (%console-wait-for-keypress (if flush? 1 0)))

;;TCODLIB_API void TCOD_console_set_keyboard_repeat(int initial_delay,
;; int interval);
(define-c-function ("TCOD_console_set_keyboard_repeat"
                    console-set-keyboard-repeat) :void
    ((initial-delay :int) (interval :int)))


;;TCODLIB_API void TCOD_console_disable_keyboard_repeat();
(define-c-function ("TCOD_console_disable_keyboard_repeat"
                    console-disable-keyboard-repeat) :void
    ())


;;TCODLIB_API bool TCOD_console_is_key_pressed(TCOD_keycode_t key);
(define-c-function ("TCOD_console_is_key_pressed" is-key-pressed?) :boolean
  ((code keycode)))


;;;; <<Name generation>> ======================================================


(define-c-function ("TCOD_namegen_parse" namegen-parse) :void
    ((filename :string) (rng randomptr)))

(define-c-function ("TCOD_namegen_generate" namegen-generate) :string
    ((name :string) (allocate? :boolean)))

(define-c-function ("TCOD_namegen_generate_custom" namegen-generate-custom)
    :string
    ((name :string) (rule :string) (allocate? :boolean)))

(define-c-function ("TCOD_namegen_destroy" namegen-destroy) :void
    ())


;;;; <<Mouse>> ================================================================


;; (defcfun ("TCOD_mouse_get_x" mouse-get-x) :int)
;; (defcfun ("TCOD_mouse_get_y" mouse-get-y) :int)
;; (defcfun ("TCOD_mouse_get_cx" mouse-get-cx) :int)
;; (defcfun ("TCOD_mouse_get_cy" mouse-get-cy) :int)
;; (defcfun ("TCOD_mouse_get_dx" mouse-get-dx) :int)
;; (defcfun ("TCOD_mouse_get_dy" mouse-get-dy) :int)
;; (defcfun ("TCOD_mouse_get_dcx" mouse-get-dcx) :int)
;; (defcfun ("TCOD_mouse_get_dcy" mouse-get-dcy) :int)
;; (defcfun ("TCOD_mouse_get_lbutton" mouse-get-lbutton) :unsigned-int)
;; (defcfun ("TCOD_mouse_get_mbutton" mouse-get-mbutton) :unsigned-int)
;; (defcfun ("TCOD_mouse_get_rbutton" mouse-get-rbutton) :unsigned-int)
;; (defcfun ("TCOD_mouse_get_lbutton_pressed" mouse-get-lbutton-pressed)
;;     :unsigned-int)
;; (defcfun ("TCOD_mouse_get_mbutton_pressed" mouse-get-mbutton-pressed)
;;     :unsigned-int)
;; (defcfun ("TCOD_mouse_get_rbutton_pressed" mouse-get-rbutton-pressed)
;;     :unsigned-int)



(defun* (mouse-get-status -> mouse) (&optional (update? nil))
  "Note that as of libtcod 1.5.1rc1, `mouse-get-status' returns
information about the status of the mouse as at the last time
`sys-check-for-event' was called. If you want the *current* status
of the mouse to be returned instead, UPDATE? should be non-nil."
  (with-foreign-object (msptr '(:struct mouse-state))
    (cond
      (update?
       ;; sys-check-for-event only checks and removes ONE event.
       (sys-check-for-event :event-any +null+ msptr))
      (t
       (%mouse-get-status msptr)))
    (parse-mouse-state msptr)))


;;(defctype mouse-state-pointer (:pointer (:struct mouse-state)))


(defun parse-mouse-state (mouseptr)
  (with-foreign-slots ((x y dx dy cx cy dcx dcy
                          lbutton rbutton mbutton
                          lbutton-pressed rbutton-pressed
                          mbutton-pressed wheel-up wheel-down)
                       mouseptr (:struct mouse-state))
    (make-mouse :x x :y y :dx dx :dy dy
                :cx cx :cy cy :dcx dcx :dcy dcy
                :lbutton lbutton :rbutton rbutton :mbutton mbutton
                :lbutton-pressed lbutton-pressed
                :rbutton-pressed rbutton-pressed
                :mbutton-pressed mbutton-pressed
                :wheel-up wheel-up :wheel-down wheel-down)))


;;TCODLIB_API TCOD_mouse_t TCOD_mouse_get_status();
(defcfun ("TCOD_mouse_get_status_wrapper" %mouse-get-status) :void
  (mouseptr :pointer))

;; Old version - creates a foreign struct.

;; (defun* (mouse-get-status -> mouse) ()
;;   (with-foreign-object (rodent 'mouse-state)
;;     (%mouse-get-status rodent)
;;     (mouse-state->mouse rodent)))


;; New version - gets all data from foreign functions.
;; (defun mouse-get-status ()
;;   (%mouse-get-status (null-pointer))
;;   (make-mouse :x (mouse-get-x)
;;               :y (mouse-get-y)
;;               :dx (mouse-get-dx)
;;               :dy (mouse-get-dy)
;;               :cx (mouse-get-cx)
;;               :cy (mouse-get-cy)
;;               :dcx (mouse-get-dcx)
;;               :dcy (mouse-get-dcy)
;;               :lbutton (plusp (mouse-get-lbutton))
;;               :rbutton (plusp (mouse-get-rbutton))
;;               :mbutton (plusp (mouse-get-mbutton))
;;               :lbutton-pressed (plusp (mouse-get-lbutton-pressed))
;;               :rbutton-pressed (plusp (mouse-get-rbutton-pressed))
;;               :mbutton-pressed (plusp (mouse-get-mbutton-pressed))))



(define-c-function ("TCOD_mouse_show_cursor" mouse-show-cursor) :void
  ((visible? :boolean)))

(define-c-function ("TCOD_mouse_is_cursor_visible"
                    mouse-is-cursor-visible?) :boolean
  ())

(define-c-function ("TCOD_mouse_move" mouse-move) :void
  ((pixel-x :int) (pixel-y :int)))
