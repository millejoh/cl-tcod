;;;; -*- Mode: lisp; coding: utf-8-unix -*- ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;80

(in-package :tcod)

;;;; <<Colours>> ==============================================================


(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun* (compose-colour -> uint32) ((r uint8) (g uint8) (b uint8))
    "Given three integer values R, G and B, representing the red, green and
blue components of a colour, return a 3 byte integer whose value is #xBBGGRR."
    (+ (ash b 16) (ash g 8) r))
  (defun compose-color (r g b) (compose-colour r g b)))


(defun* (colour-rgb -> uint32) ((r uint8) (g uint8) (b uint8))
  (compose-colour r g b))
(defun color-rgb (r g b) (colour-rgb r g b))


(defun* (colour-hsv -> uint32) ((hue single-float) (sat single-float)
                                (val single-float))
  "Return a new colour with the given HSV (hue, saturation and value)
components."
  (cond
   ((zerop sat)
    ;; Achromatic grey
    (compose-colour (truncate (+ 0.5 (* 255.0 val)))
                    (truncate (+ 0.5 (* 255.0 val)))
                    (truncate (+ 0.5 (* 255.0 val)))))
   (t
    (loop while (minusp hue) do (incf hue 360.0))
    (loop while (>= hue 360.0) do (decf hue 360.0))
    (setf hue (/ hue 60.0))
    (let* ((i (truncate hue))
           (f (- hue i))
           (p (* val (- 1 sat)))
           (q (* val (- 1 (* sat f))))
           (z (* val (- 1 (* sat (- 1 f)))))) ; variable t renamed to z
      (compose-colour
       (truncate
        (+ 0.5 (* 255.0 (case i
                          (1 q)
                          ((2 3) p)
                          (4 z)
                          (t val)))))
       (truncate
        (+ 0.5 (* 255.0 (case i
                          ((1 2) val)
                          (3 q)
                          (t p)))))
       (truncate
        (+ 0.5 (* 255.0 (case i
                          ((0 1) p) (2 z) ((3 4) val) (t q))))))))))
(defun color-hsv (hue sat val) (colour-hsv hue sat val))


(defun* (decompose-colour -> (values uint8 uint8 uint8)) ((num colournum))
  "Given a colournum #xBBGGRR, return R, G and B integer values as 3 separate
return values."
  (values
   (logand num #x0000ff)
   (ash (logand num #x00ff00) -8)
   (ash (logand num #xff0000) -16)
   ))
(defun decompose-color (num) (decompose-colour num))


(defun* (invert-colour -> colournum) ((num colournum))
  (multiple-value-bind (r g b) (decompose-colour num)
    (compose-colour (- 255 r) (- 255 g) (- 255 b))))
(defun invert-color (num) (invert-colour num))


(defvar *colour-table* nil)
(defvar *initial-colours*
  `((:true-black        #x00 #x00 #x00)
    (:true-pink                 #xFF #x00 #xFF)
    (:true-white        #xFF #xFF #xFF)
    (:true-red          #xFF #x00 #x00)
    (:true-green        #x00 #xFF #x00)
    (:true-blue                 #x00 #x00 #xFF)
    (:black             #x00 #x00 #x00)
    (:dark-grey         96 96 96)
    (:grey              196 196 196)
    (:white             255 255 255)
    (:blue              13 103 196)
    (:dark-blue         40 40 128)
    (:light-blue        120 120 255)
    (:dark-red                  128 0 0)
    (:light-red         255 100 50)
    (:dark-brown        32 16 0)
    (:light-yellow      255 255 150)
    (:yellow            255 255 0)
    (:dark-yellow       164 164 0)
    (:green             0 220 0)
    (:cyan              86 163 205)
    (:orange            255 150 0)
    (:red               255 0 0)
    (:silver            203 203 203)
    (:gold              255 255 102)
    (:purple            204 51 153)
    (:dark-purple       51 0 51)
    ;; Some colours not defined in TCOD.
    (:slate-grey        #x80 #x80 #x80)
    (:umber             #x80 #x40 0)
    (:pink              #xFF #x00 #xFF)
    (:chocolate         210 105 30)))


;;#define TCOD_BKGND_ALPHA(alpha)
;;    ((TCOD_bkgnd_flag_t)(TCOD_BKGND_ALPH|(((uint8)(alpha*255))<<8)))
(defun background-alpha (alpha)
  (foreign-enum-keyword 'background-flag
                        (logior (foreign-enum-value 'background-flag :alph)
                                (ash (mod (* alpha 255) 256) 8))))

;;
;;#define TCOD_BKGND_ADDALPHA(alpha)
;;    ((TCOD_bkgnd_flag_t)(TCOD_BKGND_ADDA|(((uint8)(alpha*255))<<8)))
(defun background-add-alpha (alpha)
  (foreign-enum-keyword 'background-flag
                        (logior (foreign-enum-value 'background-flag :adda)
                                (ash (mod (* alpha 255) 256) 8))))


(defun start-colours ()
  (setf *colour-table* (make-hash-table :test #'eql))
  (dolist (term *initial-colours*)
    (destructuring-bind (name r g b) term
      (make-colour name r g b)))
  (make-rgb.txt-colours))
(defun start-colors () (start-colours))


(defun make-colour (kwd r g b)
  (unless (hash-table-p *colour-table*)
    (start-colours))
  (setf (gethash kwd *colour-table*)
        (compose-colour r g b)))
(defun make-color (kwd r g b) (make-colour kwd r g b))


(defun colour->grayscale (col)
  (multiple-value-bind (r g b) (decompose-colour col)
    (let ((brightness (round (+ r g b) 3)))
      (compose-colour brightness brightness brightness))))
(defun color->grayscale (col) (colour->grayscale col))


(defun* (colour -> colournum) ((keywd (or colournum symbol))
                               &optional (error? nil))
  "Given a colour keyword such as :GREY, return its corresponding RGB
value (#xRRGGBB). If the keyword is unrecognised, then either return
a light grey colour, or raise an error (if `error?' is non-nil)."
  (cond
    ((integerp keywd)
     keywd)
    (t
     (unless *colour-table*
       (start-colours))
     (or (gethash keywd *colour-table*)
         (if error? (error "Unrecognised colour name `~S'" keywd))
         #xD3D3D3))))

(defun color (keywd) (colour keywd))


(defun* (colour->keyword -> (or keyword null)) ((colournum colournum))
  (maphash
   (lambda (k v)
     (if (= v colournum)
         (return-from colour->keyword k)))
   *colour-table*))


(defun* (color->keyword -> (or keyword null)) ((colournum colournum))
  (colour->keyword colournum))


(defun colctrl->char (ctrl)
  (code-char (foreign-enum-value 'colctrl ctrl)))



;; TCODLIB_API bool TCOD_color_equals (TCOD_color_t c1, TCOD_color_t c2);
(define-c-function ("TCOD_color_equals_wrapper" colour-equals?) :boolean
  ((c1 colournum) (c2 colournum)))
(defun color-equals? (c1 c2)
  (colour-equals? c1 c2))


;;TCODLIB_API TCOD_color_t TCOD_color_add (TCOD_color_t c1, TCOD_color_t c2);
(define-c-function ("TCOD_color_add_wrapper" colour-add) colournum
  ((c1 colournum) (c2 colournum)))
(defun color-add (c1 c2)
  (colour-add c1 c2))


(define-c-function ("TCOD_color_subtract_wrapper" colour-subtract) colournum
  ((c1 colournum) (c2 colournum)))
(defun color-subtract (c1 c2)
  (colour-subtract c1 c2))


;;TCODLIB_API TCOD_color_t TCOD_color_multiply (TCOD_color_t c1,
;; TCOD_color_t c2);
(define-c-function ("TCOD_color_multiply_wrapper" colour-multiply) colournum
  ((c1 colournum) (c2 colournum)))
(defun color-multiply (c1 c2)
  (colour-multiply c1 c2))


;;TCODLIB_API TCOD_color_t TCOD_color_multiply_scalar (TCOD_color_t c1,
;; float value);
(define-c-function ("TCOD_color_multiply_scalar_wrapper" colour-multiply-scalar)
  colournum
  ((c1 colournum) (value :float)))
(defun color-multiply-scalar (c1 value)
  (colour-multiply-scalar c1 value))


;; TCODLIB_API TCOD_color_t TCOD_color_lerp(TCOD_color_t c1, TCOD_color_t c2,
;; float coef);
(define-c-function ("TCOD_color_lerp_wrapper" colour-lerp) colournum
  ((c1 colournum) (c2 colournum) (coef :float)))
(defun color-lerp (c1 c2 coef)
  (colour-lerp c1 c2 coef))


;; TCODLIB_API void TCOD_color_set_HSV(TCOD_color_t *c,float h, float s,
;; float v);
(define-c-function ("TCOD_color_set_HSV" colour-set-hsv) :void
  ((con :pointer) (hue :float) (sat :float) (v :float)))
(defun color-set-hsv (con hue sat v)
  (colour-set-hsv con hue sat v))


(define-c-function ("TCOD_color_get_hue_wrapper" colour-get-hue) :float
    ((c colournum)))

(define-c-function ("TCOD_color_get_saturation_wrapper" colour-get-saturation) :float
    ((c colournum)))

(define-c-function ("TCOD_color_get_value_wrapper" colour-get-value) :float
    ((c colournum)))


(defun* (colour-get-hsv -> list) ((c colournum))
  (list (colour-get-hue c)
        (colour-get-saturation c)
        (colour-get-value c)))


(defun* (colour-set-hue -> colournum) ((colour colournum) (hue single-float))
  "Return COLOUR with its hue modified to HUE."
  (let ((sat (colour-get-saturation colour))
        (val (colour-get-value colour)))
    (colour-hsv hue sat val)))


(defun* (colour-set-saturation -> colournum) ((colour colournum)
                                              (sat single-float))
  "Return COLOUR with its saturation modified to SAT."
  (let ((hue (colour-get-hue colour))
        (val (colour-get-value colour)))
    (colour-hsv hue sat val)))


(defun* (colour-set-value -> colournum) ((colour colournum) (val single-float))
  "Return COLOUR with its HSV value modified to VAL."
  (let ((sat (colour-get-saturation colour))
        (hue (colour-get-hue colour)))
    (colour-hsv hue sat val)))


(defun* (colour-shift-hue -> colournum) ((colour colournum)
                                         (hshift single-float))
  (if (zerop hshift)
      colour
      (destructuring-bind (h s v) (colour-get-hsv colour)
        (colour-hsv (+ h hshift) s v))))


(defun* (colour-scale-hsv -> colournum) ((colour colournum) (scoef single-float)
                                         (vcoef single-float))
  (destructuring-bind (h s v) (colour-get-hsv colour)
    (colour-hsv h (clamp 0.0 1.0 (* s scoef)) (clamp 0.0 1.0 (* v vcoef)))))


(defun color-get-hsv (colour)
  (colour-get-hsv colour))

(defun color-get-hue (colour)
  (colour-get-hue colour))

(defun color-get-saturation (colour)
  (colour-get-saturation colour))

(defun color-get-value (colour)
  (colour-get-value colour))

(defun color-set-hue (colour hue)
  (colour-set-hue colour hue))

(defun color-set-saturation (colour sat)
  (colour-set-saturation colour sat))

(defun color-set-value (colour val)
  (colour-set-value colour val))

(defun color-shift-hue (colour hshift)
  (colour-shift-hue colour hshift))
