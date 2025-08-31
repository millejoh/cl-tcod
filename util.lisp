
(in-package :tcod)

;;;; <<Compression toolkit>> ==================================================


(define-c-function ("TCOD_zip_new" zip-new) zipptr
    ())

(define-c-function ("TCOD_zip_delete" zip-delete) :void
    ((zip zipptr)))

(define-c-function ("TCOD_zip_put_char" zip-put-char) :void
    ((zip zipptr) (ch :char)))

(define-c-function ("TCOD_zip_put_int" zip-put-int) :void
    ((zip zipptr) (val :int)))

(define-c-function ("TCOD_zip_put_float" zip-put-float) :void
    ((zip zipptr) (val :float)))

(define-c-function ("TCOD_zip_put_string" zip-put-string) :void
    ((zip zipptr) (val :string)))

(define-c-function ("TCOD_zip_put_data" zip-put-data) :void
    ((zip zipptr) (nbytes :int) (data :pointer)))

(define-c-function ("TCOD_zip_put_image" zip-put-image) :void
    ((zip zipptr) (image image)))

(define-c-function ("TCOD_zip_put_console" zip-put-console) :void
    ((zip zipptr) (con console)))

(defun zip-put (zip val)
  (typecase val
    (string (zip-put-string zip val))
    (character (zip-put-char zip (char-code val)))
    (integer (zip-put-int zip val))
    (float (zip-put-float zip val))
    (otherwise (error "ZIP-PUT: don't know how to translate value ~S" val))))

(defun* zip-put-colour (zip (colour colournum))
  (multiple-value-bind (r g b) (decompose-colour colour)
    (zip-put-char zip r)
    (zip-put-char zip g)
    (zip-put-char zip b)))

(defun zip-put-color (zip color)
  (zip-put-colour zip color))

(define-c-function ("TCOD_zip_save_to_file" zip-save-to-file) :int
    ((zip zipptr) (filename :string)))

(define-c-function ("TCOD_zip_load_from_file" zip-load-from-file) :int
    ((zip zipptr) (filename :string)))

(define-c-function ("TCOD_zip_get_char" zip-get-char) :char
    ((zip zipptr)))

(define-c-function ("TCOD_zip_get_int" zip-get-int) :int
    ((zip zipptr)))

(define-c-function ("TCOD_zip_get_float" zip-get-float) :float
    ((zip zipptr)))

(define-c-function ("TCOD_zip_get_string" zip-get-string) :string
    ((zip zipptr)))

(define-c-function ("TCOD_zip_get_data" zip-get-data) :int
    ((zip zipptr) (nbytes :int) (data :pointer)))

(define-c-function ("TCOD_zip_get_image" zip-get-image) image
    ((zip zipptr)))

(define-c-function ("TCOD_zip_get_console" zip-get-console) console
    ((zip zipptr)))

(define-c-function ("TCOD_zip_get_current_bytes" zip-get-current-bytes) :uint32
    ((zip zipptr)))

(define-c-function ("TCOD_zip_get_remaining_bytes"
                    zip-get-remaining-bytes) :uint32
    ((zip zipptr)))

(define-c-function ("TCOD_zip_skip_bytes" zip-skip-bytes) :void
    ((zip zipptr) (nbytes :uint32)))


(defun* zip-get-colour ((zip zipptr))
  (let ((r (zip-get-char zip))
        (g (zip-get-char zip))
        (b (zip-get-char zip)))
    (compose-colour r g b)))

(defun zip-get-color (zip)
  (zip-get-colour zip))


;;;; <<System>> ===============================================================

;;TCODLIB_API TCOD_event_t TCOD_sys_wait_for_event(int eventMask,
;;  TCOD_key_t *key, TCOD_mouse_t *mouse, bool flush);
(define-c-function ("TCOD_sys_wait_for_event" sys-wait-for-event) event
  ((eventmask event) (key :pointer) (mouseptr :pointer) (flush? :boolean)))

;;TCODLIB_API TCOD_event_t TCOD_sys_check_for_event(int eventMask,
;;  TCOD_key_t *key, TCOD_mouse_t *mouse);
(define-c-function ("TCOD_sys_check_for_event" sys-check-for-event) event
  ((eventmask event) (key :pointer) (mouseptr :pointer)))


(defun sys-get-events ()
  "User-friendly wrapper for the new input event model in libtcod 1.5.1rc1.
When called, returns a list of all queued events (calling the function
also EMPTIES the queue). Each element in the list is a cons cell of the
form (EVENT-TYPE . DATA) where EVENT-TYPE is a member of the `event' enum,
and DATA is either a key struct or a mouse-state struct."
  (cffi:with-foreign-objects ((keyptr '(:struct key-press))
                              (mouseptr '(:struct mouse-state)))
    (loop
      for event = (sys-check-for-event :event-any keyptr mouseptr)
      when (member event '(:event-key-release :event-key-press :event-key))
        collect (cons event (key->keypress keyptr))
      when (member event '(:event-mouse-release :event-mouse-press
                           :event-mouse-move))
        collect (let ((mouse (parse-mouse-state mouseptr))
                      (bits (sdl-get-mouse-state +null+ +null+)))
                  (setf (mouse-lbutton mouse) (plusp (boole boole-and bits 1)))
                  (setf (mouse-mbutton mouse) (plusp (boole boole-and bits 2)))
                  (setf (mouse-rbutton mouse) (plusp (boole boole-and bits 4)))
                  (setf (mouse-lbutton-pressed mouse) nil
                        (mouse-mbutton-pressed mouse) nil
                        (mouse-rbutton-pressed mouse) nil)
                  (cons event mouse))
      until (eql event :event-none))))

(defun sys-wait-events (filter flush)
  "Like the wrapper sys-get-events, but using TCOD_sys_wait_for_event. Takes a filter
   for what event (`event' enum) to wait for as well as whether or not to flush
   the event buffer of all pending events."
  (cffi:with-foreign-objects ((keyptr '(:struct key-press))
                              (mouseptr '(:struct mouse-state)))
    (let ((event (sys-wait-for-event filter keyptr mouseptr flush)))
      (if (member event '(:event-key-release :event-key-press :event-key))
          (cons event (key->keypress keyptr))
          (if (member event '(:event-mouse-release :event-mouse-press
                              :event-mouse-move))
              (let ((mouse (parse-mouse-state mouseptr))
                    (bits (sdl-get-mouse-state +null+ +null+)))
                (setf (mouse-lbutton mouse) (plusp (boole boole-and bits 1)))
                (setf (mouse-mbutton mouse) (plusp (boole boole-and bits 2)))
                (setf (mouse-rbutton mouse) (plusp (boole boole-and bits 4)))
                (setf (mouse-lbutton-pressed mouse) nil
                      (mouse-mbutton-pressed mouse) nil
                      (mouse-rbutton-pressed mouse) nil)
                (cons event mouse)))))))

(define-c-function ("TCOD_sys_create_directory" sys-create-directory) :boolean
    ((path :string)))

(define-c-function ("TCOD_sys_delete_directory" sys-delete-directory) :boolean
    ((path :string)))

(define-c-function ("TCOD_sys_elapsed_milli" sys-elapsed-milli) :uint32
    ())

(define-c-function ("TCOD_sys_elapsed_seconds" sys-elapsed-seconds) :float
    ())

(define-c-function ("TCOD_sys_get_last_frame_length"
                    sys-get-last-frame-length) :float
    ())

(define-c-function ("TCOD_sys_sleep_milli" sys-sleep-milli) :void
    ((val :unsigned-int)))

(defcfun ("TCOD_sys_save_screenshot" %sys-save-screenshot) :void
  (filename :string))

(defun sys-save-screenshot (&optional (filename (null-pointer)))
  (%sys-save-screenshot filename))

(define-c-function ("TCOD_sys_set_fps" sys-set-fps) :void
    ((val :int)))

(define-c-function ("TCOD_sys_get_fps" sys-get-fps) :int
    ())

(define-c-function ("TCOD_sys_register_SDL_renderer"
                    sys-register-SDL-renderer) :void
    ((callback :pointer)))

;; Lisp wrapper needed because actual function returns nothing, whereas we
;; want to return resolution.
(defcfun ("TCOD_sys_get_current_resolution_x" sys-get-current-resolution-x)
    :int)
(defcfun ("TCOD_sys_get_current_resolution_y" sys-get-current-resolution-y)
    :int)

(defun sys-get-current-resolution ()
  (values (sys-get-current-resolution-x)
          (sys-get-current-resolution-y)))

(define-c-function ("TCOD_sys_force_fullscreen_resolution"
                    sys-force-fullscreen-resolution) :void
    ((width :int) (height :int)))

(define-c-function ("TCOD_sys_get_renderer" sys-get-renderer) renderer
    ()
  "Return the currently active renderer.")


(define-c-function ("TCOD_sys_set_renderer" sys-set-renderer) :void
    ((renderer renderer))
  "Change the currently active renderer.")


(defcfun ("TCOD_sys_get_char_size" %sys-get-char-size) :void
  (widthptr :pointer) (heightptr :pointer))

(defun* (sys-get-char-size -> (values fixnum fixnum)) ()
  "Return the dimensions of each character in the current font bitmap."
  (with-foreign-object (width :int)
    (with-foreign-object (height :int)
      (%sys-get-char-size width height)
      (values (mem-aref width :int) (mem-aref height :int)))))

(defcfun ("TCOD_sys_get_fullscreen_offsets"
          %sys-get-fullscreen-offsets) :void
  (offx-ptr :pointer) (offy-ptr :pointer))

(defun* (sys-get-fullscreen-offsets -> (values fixnum fixnum)) ()
  (with-foreign-object (offx :int)
    (with-foreign-object (offy :int)
      (%sys-get-fullscreen-offsets offx offy)
      (values (mem-aref offx :int) (mem-aref offy :int)))))

(define-c-function ("TCOD_sys_clipboard_set" sys-clipboard-set) :void
    ((text :string)))

(define-c-function ("TCOD_sys_clipboard_get" sys-clipboard-get) :string
    ())

(define-c-function ("TCOD_sys_update_char" sys-update-char) :void
    ((ascii :int) (fontx :int) (fonty :int) (image image) (x :int) (y :int)))


;;;; <<Random>> ===============================================================


;;; mersenne.h

(define-c-function ("TCOD_random_new" random-new) randomptr
  ((algorithm rng-algorithm)))

(define-c-function ("TCOD_random_new_from_seed" random-new-from-seed) randomptr
  ((algorithm rng-algorithm) (seed :uint32)))

(define-c-function ("TCOD_random_get_instance" random-get-instance) randomptr
    ())

(define-c-function ("TCOD_random_delete" random-delete) :void
  ((rng randomptr)))

(define-c-function ("TCOD_random_save" random-save) randomptr
  ((rng randomptr)))

(define-c-function ("TCOD_random_restore" random-restore) :void
  ((rng randomptr) (backup randomptr)))

(define-c-function ("TCOD_random_set_distribution" random-set-distribution)
    :void
  ((rng randomptr) (dist rng-distribution)))

(define-c-function ("TCOD_random_get_int" random-get-int) :int
  ((rng randomptr) (min :int) (max :int)))

(define-c-function ("TCOD_random_get_float" random-get-float) :float
  ((rng randomptr) (min :float) (max :float)))

(define-c-function ("TCOD_random_get_double" random-get-double) :double
  ((rng randomptr) (min :double) (max :double)))

(define-c-function ("TCOD_random_get_int_mean" random-get-int-mean) :int
  ((rng randomptr) (min :int) (max :int) (mean :int)))

(define-c-function ("TCOD_random_get_float_mean" random-get-float-mean) :float
  ((rng randomptr) (min :float) (max :float) (mean :float)))

(define-c-function ("TCOD_random_get_double_mean" random-get-double-mean)
    :double
  ((rng randomptr) (min :double) (max :double) (mean :double)))

;;;; <<Noise>> ================================================================


;; TCODLIB_API TCOD_noise_t TCOD_noise_new(int dimensions, float hurst,
;; float lacunarity, TCOD_random_t random);
;; For randomptr, use +NULL+ to use the default RNG
(defcfun ("TCOD_noise_new" %noise-new) noise
  (dimensions :int) (hurst :float) (lacunarity :float) (randomptr :pointer))

(defun* (noise-new -> noise) ((dimensions (integer 1 4))
                              &key ((hurst float) +NOISE-DEFAULT-HURST+)
                              ((lacunarity float) +NOISE-DEFAULT-LACUNARITY+)
                              ((rng randomptr) +NULL+))
  "Return a new noise object with the given characteristics."
  (%noise-new dimensions hurst lacunarity rng))


;; TCODLIB_API void TCOD_noise_delete(TCOD_noise_t noise);
(define-c-function ("TCOD_noise_delete" noise-delete) :void
  ((noise noise))
  "Destroy a noise object.")


(define-c-function ("TCOD_noise_set_type" noise-set-type) :void
  ((noise noise) (noise-type noise-type))
  "Set the type of noise produced by a noise object.")

;;; noise-get =================================================================

(defcfun ("TCOD_noise_get" %noise-get) :float
  (noise noise) (f :pointer))

(defun* (noise-get -> float) ((noise noise) &rest nums)
  "Returns the flat noise function at the given coordinates."
  (with-foreign-object (f :float (length nums))
    (dotimes (i (length nums))
      (setf (mem-aref f :float i) (coerce (coerce (nth i nums) 'real)
                                          'single-float)))
    (%noise-get noise f)))

(defcfun ("TCOD_noise_get_ex" %noise-get-ex) :float
  (noise noise) (f :pointer) (noise-type noise-type))

(defun* (noise-get-ex -> float) ((noise noise) (noise-type noise-type)
                                 &rest nums)
  "Returns the flat noise function at the given coordinates,
using noise type NOISE-TYPE."
  (with-foreign-object (f :float (length nums))
    (dotimes (i (length nums))
      (setf (mem-aref f :float i) (coerce (coerce (nth i nums) 'real)
                                          'single-float)))
    (%noise-get-ex noise f noise-type)))

;;; noise-get-FBM =============================================================

(defcfun ("TCOD_noise_get_fbm" %noise-get-fbm) :float
  (noise noise) (f :pointer) (octaves :float))

(defun* (noise-get-fbm -> float) ((noise noise) (octaves float) &rest nums)
  "Returns the fractional Brownian motion function at the given coordinates."
  (with-foreign-object (f :float (length nums))
    (dotimes (i (length nums))
      (setf (mem-aref f :float i) (coerce (coerce (nth i nums) 'real)
                                          'single-float)))
    (%noise-get-fbm noise f octaves)))

(defcfun ("TCOD_noise_get_fbm_ex" %noise-get-fbm-ex) :float
  (noise noise) (f :pointer) (octaves :float) (noise-type noise-type))

(defun* (noise-get-fbm-ex -> float) ((noise noise) (noise-type noise-type)
                                     (octaves float) &rest nums)
  "Returns the fractional Brownian motion function at the given coordinates,
using noise type NOISE-TYPE."
  (with-foreign-object (f :float (length nums))
    (dotimes (i (length nums))
      (setf (mem-aref f :float i) (coerce (coerce (nth i nums) 'real)
                                          'single-float)))
    (%noise-get-fbm-ex noise f octaves noise-type)))


;;; noise-get-turbulence ======================================================


(defcfun ("TCOD_noise_get_turbulence" %noise-get-turbulence) :float
  (noise noise) (f :pointer) (octaves :float))

(defun* (noise-get-turbulence -> float) ((noise noise) (octaves float)
                                         &rest nums)
  "Returns the turbulence function at the given coordinates."
  (with-foreign-object (f :float (length nums))
    (dotimes (i (length nums))
      (setf (mem-aref f :float i) (coerce (coerce (nth i nums) 'real)
                                          'single-float)))
    (%noise-get-turbulence noise f octaves)))

(defcfun ("TCOD_noise_get_turbulence_ex" %noise-get-turbulence-ex) :float
  (noise noise) (f :pointer) (octaves :float) (noise-type noise-type))

(defun* (noise-get-turbulence-ex -> float) ((noise noise)
                                            (noise-type noise-type)
                                            (octaves float) &rest nums)
  "Returns the turbulence function at the given coordinates,
using noise type NOISE-TYPE."
  (with-foreign-object (f :float (length nums))
    (dotimes (i (length nums))
      (setf (mem-aref f :float i) (coerce (coerce (nth i nums) 'real)
                                          'single-float)))
    (%noise-get-turbulence-ex noise f octaves noise-type)))



;;;; <<Heightmap>> ============================================================



(define-c-function ("TCOD_heightmap_new" heightmap-new) heightmap-ptr
  ((width :int) (height :int))
  "Return a new heightmap with the given dimensions.")


(define-c-function ("TCOD_heightmap_get_value" heightmap-get-value) :float
  ;; 0 <= x < WIDTH
  ((heightmap heightmap-ptr) (x :int) (y :int))
  "Return the height at position =(X, Y)= in the heightmap.")


(define-c-function ("TCOD_heightmap_get_interpolated_value"
          heightmap-get-interpolated-value) :float
  ;; 0 <= x < WIDTH
  ((heightmap heightmap-ptr) (x :float) (y :float))
  "Calculate the height at position =(X, Y)= in the heightmap, where the
coordinates might not be integers.")


(define-c-function ("TCOD_heightmap_get_slope" heightmap-get-slope) :float
  ((heightmap heightmap-ptr) (x :int) (y :int))
  "Return the slope at position =(X, Y)= in the heightmap. The value returned
will be between 0 and pi/2.")


(define-c-function ("TCOD_heightmap_set_value" heightmap-set-value) :void
  ;; 0 <= x < WIDTH
  ((heightmap heightmap-ptr) (x :int) (y :int) (value :float))
  "Set the height at position =(X, Y)= in the heightmap to =VALUE=.")


(define-c-function ("TCOD_heightmap_add" heightmap-add) :void
  ((heightmap heightmap-ptr) (value :float))
  "Add =VALUE= to all heights in the heightmap.")


(define-c-function ("TCOD_heightmap_add_fbm" heightmap-add-fbm) :void
    ((heightmap heightmap-ptr) (noise noise) (mulx :float) (muly :float)
     (addx :float) (addy :float) (octaves :float) (delta :float) (scale :float))
  "Add values from the random noise object =NOISE= to all heights in
equivalent positions in =HEIGHTMAP=.")


(define-c-function ("TCOD_heightmap_scale" heightmap-scale) :void
  ((heightmap heightmap-ptr) (factor :float))
  "Multiply all the heights in the heightmap by =SCALE=.")


(define-c-function ("TCOD_heightmap_lerp_hm" heightmap-lerp-hm) :void
  ((hm1 heightmap-ptr) (hm2 heightmap-ptr) (result heightmap-ptr) (coef :float))
  "Fill the heightmap =RESULT= with the results of a lerp operation between
the two heightmaps =HM1= and =HM2=.")


(define-c-function ("TCOD_heightmap_add_hm" heightmap-add-hm) :void
  ((hm1 heightmap-ptr) (hm2 heightmap-ptr) (result heightmap-ptr))
  "Add the heights in =HM1= to heights in equivalent positions in
=HM2=, and store the results in the heightmap =RESULT=.")


(define-c-function ("TCOD_heightmap_multiply_hm" heightmap-multiply-hm) :void
  ((hm1 heightmap-ptr) (hm2 heightmap-ptr) (result heightmap-ptr))
  "Multiply the heights in =HM1= by the heights in equivalent positions in
=HM2=, and store the results in the heightmap =RESULT=.")


(define-c-function ("TCOD_heightmap_clear" heightmap-clear) :void
  ((heightmap heightmap-ptr))
  "Set all the heights in the heightmap to zero.")


(define-c-function ("TCOD_heightmap_delete" heightmap-delete) :void
  ((heightmap heightmap-ptr))
  "Destroy the heightmap object =HEIGHTMAP=.")


(define-c-function ("TCOD_heightmap_clamp" heightmap-clamp) :void
  ((heightmap heightmap-ptr) (min :float) (max :float))
  "If any height in =HEIGHTMAP= is below =MIN= or above =MAX=, set it
equal to =MIN= or =MAX= respectively.")


(define-c-function ("TCOD_heightmap_count_cells" heightmap-count-cells) :int
  ((heightmap heightmap-ptr) (min :float) (max :float))
  "Return the number of cells in =HEIGHTMAP= which contain heights between
=MIN= and =MAX=.")


(define-c-function ("TCOD_heightmap_has_land_on_border"
                    heightmap-has-land-on-border?) :boolean
  ((heightmap heightmap-ptr) (waterlevel :float))
  "Return true if any of the border cells of =HEIGHTMAP= have heights greater
than =WATERLEVEL=.")


(defcfun ("TCOD_heightmap_get_minmax" %heightmap-get-minmax) :void
  (heightmap heightmap-ptr) (minfloat :pointer) (maxfloat :pointer))


(defun* (heightmap-get-min -> float) ((heightmap heightmap-ptr))
  "Return the lowest height in =HEIGHTMAP=."
  (with-foreign-object (minf :float)
    (with-foreign-object (maxf :float)
      (%heightmap-get-minmax heightmap minf maxf)
      (mem-aref minf :float))))


(defun* (heightmap-get-max -> float) ((heightmap heightmap-ptr))
  "Return the highest height in =HEIGHTMAP=."
  (with-foreign-object (minf :float)
    (with-foreign-object (maxf :float)
      (%heightmap-get-minmax heightmap minf maxf)
      (mem-aref maxf :float))))



(define-c-function ("TCOD_heightmap_normalize" heightmap-normalize) :void
  ((heightmap heightmap-ptr) (min :float) (max :float))
  "Scale all the heights in =HEIGHTMAP= so that the lowest is equal to
=MIN= and the highest is equal to =MAX=.")


(defun heightmap-normalise (heightmap min max)
  (heightmap-normalize heightmap min max))


(define-c-function ("TCOD_heightmap_copy" heightmap-copy) :void
  ((source heightmap-ptr) (dest heightmap-ptr))
  "Copy the heightmap =SOURCE= into the heightmap object =DEST=.")


(defcfun ("TCOD_heightmap_rain_erosion" %heightmap-rain-erosion) :void
  (heightmap heightmap-ptr) (num-drops :int) (erosion-coef :float)
  (sediment-coef :float) (randomptr :pointer))


(defun* heightmap-rain-erosion ((heightmap heightmap-ptr) (num-drops fixnum)
                                (erosion-coef float)
                                (sedimentation-coef float)
                               &optional ((rng randomptr) +NULL+))
  "'Erode' the heightmap =HEIGHTMAP= by dropping =NUM-DROPS= 'raindrops' in
random locations."
  (%heightmap-rain-erosion heightmap num-drops erosion-coef
                           sedimentation-coef rng))


(defcfun ("TCOD_heightmap_dig_bezier" %heightmap-dig-bezier) :void
  (heightmap heightmap-ptr) (px :pointer) (py :pointer) (start-radius :float)
  (start-depth :float) (end-radius :float) (end-depth :float))


(defun* heightmap-dig-bezier ((heightmap heightmap-ptr) (coords list)
                              (start-radius float) (start-depth float)
                              (end-radius float) (end-depth float))
  "Carve a path through =HEIGHTMAP= using a cubic Bezier curve."
  (with-foreign-object (px :int 4)
    (with-foreign-object (py :int 4)
      (dotimes (i 4)
        (assert (realp (car (nth i coords))))
        (assert (realp (cdr (nth i coords))))
        (setf (mem-aref px :int i) (coerce (car (nth i coords)) 'integer))
        (setf (mem-aref py :int i) (coerce (cdr (nth i coords)) 'integer)))
      (%heightmap-dig-bezier heightmap px py ;(mem-ref px :int) (mem-ref py :int)
                             start-radius start-depth
                             end-radius end-depth))))


(defun* heightmap-dig-line ((heightmap heightmap-ptr)
                            (x1 fixnum) (y1 fixnum)
                            (x2 fixnum) (y2 fixnum) (radius float)
                            (depth float))
  (heightmap-dig-bezier heightmap `((,x1 . ,y1) (,x1 . ,y1) (,x2 . ,y2) (,x2 . ,y2))
                        radius depth radius depth))


(define-c-function ("TCOD_heightmap_add_hill" heightmap-add-hill) :void
  ((heightmap heightmap-ptr) (hx :float) (hy :float)
   (hradius :float) (hheight :float)))

(define-c-function ("TCOD_heightmap_dig_hill" heightmap-dig-hill) :void
  ((heightmap heightmap-ptr) (hx :float) (hy :float)
   (hradius :float) (hheight :float)))


(define-c-function ("TCOD_heightmap_kernel_transform"
                    %heightmap-kernel-transform) :void
  ((heightmap heightmap-ptr) (kernel-size :int)
   (dx-ptr :pointer) (dy-ptr :pointer)
   (weight-ptr :pointer) (min-level :float) (max-level :float)))


(defun* heightmap-kernel-transform ((heightmap heightmap-ptr)
                                    (coords list) (weights list)
                                    (min-level single-float)
                                    (max-level single-float))
  "* Arguments:
- HEIGHTMAP :: pointer to a heightmap object.
- COORDS :: a list of (X . Y) cons cells specifying coordinates relative to the
cell being processed. For example (-1 . 0) is the cell to the west, (0 . 1) is
the cell to the south, etc.
- WEIGHTS :: a list of factors by which to scale the values in processed cells.
The list must be the same length as COORDS.
- MIN-LEVEL, MAX-LEVEL :: Cells are only processed if their values lies within
these limits."
  (assert (= (length coords) (length weights)))
  (let ((ksize (length coords)))
    (with-foreign-objects ((dx-array :int ksize)
                           (dy-array :int ksize)
                           (weight-array :float ksize))
      (dotimes (i ksize)
        (setf (mem-aref dx-array :int i) (car (nth i coords))
              (mem-aref dx-array :int i) (cdr (nth i coords))
              (mem-aref weight-array :float i) (nth i weights)))
      (%heightmap-kernel-transform heightmap ksize dx-array dy-array
                                   weight-array min-level max-level))))



(define-c-function ("TCOD_heightmap_add_voronoi" %heightmap-add-voronoi) :void
    ((heightmap heightmap-ptr) (num-points :int) (num-coefs :int)
                               (coef-ptr :pointer)
     (rng randomptr)))

(defun* heightmap-add-voronoi ((heightmap heightmap-ptr) (num-points uint32)
                               (coefs list) (rng randomptr))
  "* Arguments:
- HEIGHTMAP :: pointer to a heightmap object.
- NUM-POINTS :: number of Voronoi sites to create.
- COEFS :: list of floats to use to scale the distance to each site.
- RNG :: pointer to a random number generator object."
  (with-foreign-object (coef-array :float (length coefs))
    (dotimes (i (length coefs))
      (setf (mem-aref coef-array :float i) (nth i coefs)))
    (%heightmap-add-voronoi heightmap num-points (length coefs)
                            coef-array rng)))


(define-c-function ("TCOD_heightmap_scale_fbm" heightmap-scale-fbm) :void
    ((heightmap heightmap-ptr) (noise noise) (mulx :float) (muly :float)
     (addx :float) (addy :float) (octaves :float) (delta :float)
                               (scale :float)))

(define-c-function ("TCOD_heightmap_get_normal" %heightmap-get-normal) :void
    ;; n is a pointer to an array of 3 floats.
  ((heightmap heightmap-ptr) (x :float) (y :float) (n :pointer)
   (water-level :float)))

(defun* (heightmap-get-normal -> list) ((heightmap heightmap-ptr)
                                        (x single-float) (y single-float)
                                        (water-level single-float))
  "* Returns: a list of 3 floats, representing the normalised normal
vector of the point at X, Y."
  (with-foreign-object (n-array :float 3)
    (%heightmap-get-normal heightmap x y n-array water-level)
    (loop for i from 0 below 3 collecting (mem-aref n-array :float i))))


(define-c-function ("TCOD_heightmap_islandify" heightmap-islandify) :void
    ((heightmap heightmap-ptr) (sea-level :float) (rng randomptr)))


;;;; <<Field of view>> =========================================================


;; Create a map
(define-c-function ("TCOD_map_new" map-new) mapptr
    ((width :int) (height :int))
  "Return a new map object of the given dimensions.")

(define-c-function ("TCOD_map_set_properties" map-set-properties) :void
    ((map mapptr) (x :int) (y :int) (transparent? :boolean)
                  (walkable? :boolean))
  "Set the properties of the map cell at =(X, Y)=. It is walkable if
=walkable?= is true, and transparent if =transparent?= is true.")

(define-c-function ("TCOD_map_compute_fov" map-compute-fov) :void
    ((map mapptr) (player-x :int) (player-y :int) (max-radius :int)
     (light-walls? :boolean) (algorithm fov-algorithm))
  "Compute field of view information for =MAP=, assuming the player is at
=(PLAYER-X, PLAYER-Y)=, and using the field of view algorithm =ALGORITHM=.")

(define-c-function ("TCOD_map_is_in_fov" map-is-in-fov?) :boolean
    ((map mapptr) (x :int) (y :int))
  "Return true if position =(X, Y)= on the map is visible.")

(define-c-function ("TCOD_map_set_in_fov" map-set-in-fov) :void
    ((map mapptr) (x :int) (y :int) (fov? :boolean))
  "Set whether the cell at X, Y in =MAP= is in field of view.")

(define-c-function ("TCOD_map_is_transparent" map-is-transparent?) :boolean
    ((map mapptr) (x :int) (y :int))
  "Return true if position =(X, Y)= on the map is set to be transparent.")

(define-c-function ("TCOD_map_is_walkable" map-is-walkable?) :boolean
    ((map mapptr) (x :int) (y :int))
  "Return true if position =(X, Y)= on the map is set to be walkable.")

(define-c-function ("TCOD_map_clear" map-clear) :void
    ((map mapptr) (transparent? :boolean) (walkable? :boolean))
  "Set all cells in =MAP= to be neither walkable nor transparent.")

(define-c-function ("TCOD_map_get_width" map-get-width) :int
    ((map mapptr))
  "Return the width of the map object =MAP=.")

(define-c-function ("TCOD_map_get_height" map-get-height) :int
    ((map mapptr))
  "Return the height of the map object =MAP=.")

(define-c-function ("TCOD_map_get_nb_cells" map-get-nb-cells) :int
    ((map mapptr))
  "Return the number of cells in the map object =MAP=.")

(define-c-function ("TCOD_map_delete" map-delete) :void
    ((map mapptr))
  "Destroy the map object =MAP=.")

(define-c-function ("TCOD_map_copy" map-copy) :void
    ((map-src mapptr) (map-dest mapptr))
  "Copy the map object =SRC= into the new map object =DEST=.")



;;;; <<A* pathfinding>> =======================================================


;; Example of how to define a lisp function which can be called from C,
;; for use with PATH-NEW-USING-FUNCTION.
(defcallback my-a*-callback :boolean
    ((from-x :int) (from-y :int) (to-x :int) (to-y :int) (userdata :pointer))
  ;; In the function body: all args will have been converted to lisp.
  ;; The function's return value will be converted to C.
  (declare (ignore from-x from-y to-x to-y userdata))
  )


(define-c-function ("TCOD_path_new_using_map" path-new-using-map) a*-path
    ((map mapptr) (diagonal-cost :float))
  "Return a new A* path object, using the map =MAP=.")

;; Call like this:
;;   (tcod:path-new-using-function x y (callback my-a*-callback) ptr)
;; Where 'my-a*-callback' is a lisp function defined using defcallback
;; (see above).
(define-c-function ("TCOD_path_new_using_function" path-new-using-function)
    a*-path
    ((xdim :int) (ydim :int) (callback :pointer) (user-data :pointer)
     (diagonal-cost :float))
  "Return a new A* path object, which will call the function =CALLBACK= to
calculate movement costs.")

(define-c-function ("TCOD_path_delete" path-delete) :void
    ((a*-path a*-path))
  "Delete an A* path object.")

(define-c-function ("TCOD_path_reverse" path-reverse) :void
    ((a*-path a*-path))
  "Swap origin and destination for an A* path object.")

(define-c-function ("TCOD_path_compute" path-compute) :boolean
    ((a*-path a*-path) (ox :int) (oy :int) (dx :int) (dy :int))
  "Compute the path between the two points =(OX,OY)= and =(DX,DY)=, using the
A* algorithm.")

(defcfun ("TCOD_path_get_origin" %path-get-origin) :void
  (a*-path a*-path) (xptr :pointer) (yptr :pointer))

(defun* (path-get-origin -> (cons fixnum fixnum)) ((a*-path a*-path))
  "Return the coordinates of the current origin of the A* path =PATH=."
  (with-foreign-object (x :int)
    (with-foreign-object (y :int)
      (%path-get-origin a*-path x y)
      (cons (mem-aref x :int) (mem-aref y :int)))))

(defcfun ("TCOD_path_get_destination" %path-get-destination) :void
  (a*-path a*-path) (xptr :pointer) (yptr :pointer))

(defun* (path-get-destination -> (cons fixnum fixnum)) ((a*-path a*-path))
  "Return the coordinates of the current destination of the A* path =PATH=."
  (with-foreign-object (x :int)
    (with-foreign-object (y :int)
      (%path-get-destination a*-path x y)
      (cons (mem-aref x :int) (mem-aref y :int)))))

(define-c-function ("TCOD_path_size" path-size) :int
    ((a*-path a*-path))
  "Return the number of steps in the path.")

(defcfun ("TCOD_path_get" %path-get) :void
  (a*-path a*-path) (index :int) (xptr :pointer) (yptr :pointer))

(defun* (path-get -> (cons fixnum fixnum)) ((a*-path a*-path) (index fixnum))
  "Return the INDEXth step in the path from its current origin to its current
destination."
  (with-foreign-object (x :int)
    (with-foreign-object (y :int)
      (%path-get a*-path index x y)
      (cons (mem-aref x :int) (mem-aref y :int)))))

(defcfun ("TCOD_path_walk" %path-walk) :boolean
  (a*-path a*-path) (xptr :pointer) (yptr :pointer)
  (recalc-when-needed? :boolean))

(defun* (path-walk -> (or null (cons fixnum fixnum))) ((a*-path a*-path)
                                                       (recalc-when-needed?
                                                        boolean))
  "Move one step along =PATH=. The path becomes one step shorter. Returns
the coordinates of the new location."
  (with-foreign-object (x :int)
    (with-foreign-object (y :int)
      (if (%path-walk a*-path x y recalc-when-needed?)
          (cons (mem-aref x :int) (mem-aref y :int))
          nil))))

(define-c-function ("TCOD_path_is_empty" path-is-empty?) :boolean
  ((a*-path a*-path))
  "Return true if the path object is empty (has zero steps).")


;; <<Dijkstra pathfinding>> ===================================================


(define-c-function ("TCOD_dijkstra_new" dijkstra-new) dijkstra-path
    ((map mapptr) (diagonal-cost :float))
  "Return a new Dijkstra path object which uses =MAP=.")

(define-c-function ("TCOD_dijkstra_new_using_function"
                    dijkstra-new-using-function)
    dijkstra-path
    ((xdim :int) (ydim :int) (callback :pointer) (user-data :pointer)
     (diagonal-cost :float))
  "Return a new Dijkstra path object which calls the function =CALLBACK= to
calculate movement costs.")

(define-c-function ("TCOD_dijkstra_delete" dijkstra-delete) :void
    ((dijkstra-path dijkstra-path))
  "Delete a Dijkstra path object.")

(define-c-function ("TCOD_dijkstra_reverse" dijkstra-reverse) :void
    ((dijkstra-path dijkstra-path))
  "Swap origin and destination for a Dijkstra path object.")

(define-c-function ("TCOD_dijkstra_compute" dijkstra-compute) :void
    ((dijkstra-path dijkstra-path) (rootx :int) (rooty :int))
  "Compute paths leading to the point at =(ROOTX, ROOTY)=, using the
Dijkstra algorithm.")

(define-c-function ("TCOD_dijkstra_path_set" dijkstra-path-set) :boolean
    ((dijkstra-path dijkstra-path) (to-x :int) (to-y :int))
  "Return true if a path can be found leading from the root node to the
point at =(TO-X, TO-Y)=.")

(define-c-function ("TCOD_dijkstra_size" dijkstra-size) :int
    ((dijkstra-path dijkstra-path))
  "Return the number of steps in the path.")

(define-c-function ("TCOD_dijkstra_get_distance" dijkstra-get-distance) :float
    ((dijkstra-path dijkstra-path) (to-x :int) (to-y :int))
  "Return the number of steps on the path leading from the root node to
the point at =(TO-X, TO-Y)=.")

(defcfun ("TCOD_dijkstra_get" %dijkstra-get) :void
  (dijkstra-path dijkstra-path) (index :int) (xptr :pointer) (yptr :pointer))

(defun* (dijkstra-get -> (cons fixnum fixnum)) ((dijkstra-path dijkstra-path)
                                                  (index fixnum))
  "Return the INDEXth step in the path from its current origin to its current
destination."
  (with-foreign-object (x :int)
    (with-foreign-object (y :int)
      (%dijkstra-get dijkstra-path index x y)
      (cons (mem-aref x :int) (mem-aref y :int)))))

(define-c-function ("TCOD_dijkstra_is_empty" dijkstra-is-empty?) :boolean
    ((dijkstra-path dijkstra-path))
  "Return true if the path object is empty (has zero steps).")

(defcfun ("TCOD_dijkstra_path_walk" %dijkstra-path-walk) :boolean
  (dijkstra-path dijkstra-path) (xptr :pointer) (yptr :pointer))

(defun* (dijkstra-path-walk -> (or null (cons fixnum fixnum)))
    ((dijkstra-path dijkstra-path))
  "Move one step along =PATH=. The path becomes one step shorter. Returns
the coordinates of the new location."
  (with-foreign-object (x :int)
    (with-foreign-object (y :int)
      (if (%dijkstra-path-walk dijkstra-path x y)
          (cons (mem-aref x :int) (mem-aref y :int))
          nil))))


;;;; <<Bresenham line drawing>> ===============================================


(define-c-function ("TCOD_line_init" line-init) :void
    ((xfrom :int) (yfrom :int) (xto :int) (yto :int)))

(define-c-function ("TCOD_line_step" line-step) :boolean
    ((xcur :pointer) (ycur :pointer)))

(define-c-function ("TCOD_line" line-line) :boolean
    ((xfrom :int) (yfrom :int) (xto :int) (yto :int) (callback :pointer)))

;; Example of how to define a lisp function which can be called from C
;; for use as the callback function for `line-line'.
(defcallback my-bresenham-callback :boolean
    ((x :int) (y :int))
  ;; In the function body: all args will have been converted to lisp.
  ;; The function's return value will be converted to C.
  (declare (ignore x y))
  )


;;;; <<BSP trees>> ============================================================


(define-c-function ("TCOD_bsp_new_with_size" bsp-new-with-size) bsp-ptr
    ((x :int) (y :int) (w :int) (h :int)))

(define-c-function ("TCOD_bsp_remove_sons" bsp-remove-sons) :void
    ((node bsp-ptr)))

(define-c-function ("TCOD_bsp_delete" bsp-delete) :void
    ((node bsp-ptr)))

(define-c-function ("TCOD_bsp_split_once" bsp-split-once) :void
    ((node bsp-ptr) (horizontal? :boolean) (pos :int)))

(define-c-function ("TCOD_bsp_split_recursive" bsp-split-recursive) :void
    ((node bsp-ptr) (randomiser randomptr) (nb :int) (min-h-size :int)
     (min-v-size :int) (max-h-ratio :float) (max-v-ratio :float)))

(define-c-function ("TCOD_bsp_resize" bsp-resize) :void
    ((node bsp-ptr) (x :int) (y :int) (w :int) (h :int)))

(define-c-function ("TCOD_bsp_left" bsp-left) bsp-ptr
    ((node bsp-ptr)))

(define-c-function ("TCOD_bsp_right" bsp-right) bsp-ptr
    ((node bsp-ptr)))

(define-c-function ("TCOD_bsp_father" bsp-father) bsp-ptr
    ((node bsp-ptr)))

(define-c-function ("TCOD_bsp_is_leaf" bsp-is-leaf?) :boolean
    ((node bsp-ptr)))

(define-c-function ("TCOD_bsp_contains" bsp-contains?) :boolean
    ((node bsp-ptr) (cx :int) (cy :int)))

(define-c-function ("TCOD_bsp_find_node" bsp-find-node) bsp-ptr
    ((node bsp-ptr) (cx :int) (cy :int)))

(define-c-function ("TCOD_bsp_traverse_pre_order"
                    bsp-traverse-pre-order) :boolean
    ((node bsp-ptr) (callback :pointer) (userdata :pointer)))

(define-c-function ("TCOD_bsp_traverse_in_order"
                    bsp-traverse-in-order) :boolean
    ((node bsp-ptr) (callback :pointer) (userdata :pointer)))

(define-c-function ("TCOD_bsp_traverse_post_order"
                    bsp-traverse-post-order) :boolean
    ((node bsp-ptr) (callback :pointer) (userdata :pointer)))

(define-c-function ("TCOD_bsp_traverse_level_order"
                    bsp-traverse-level-order) :boolean
    ((node bsp-ptr) (callback :pointer) (userdata :pointer)))

(define-c-function ("TCOD_bsp_traverse_inverted_level_order"
                    bsp-traverse-inverted-level-order) :boolean
    ((node bsp-ptr) (callback :pointer) (userdata :pointer)))

;; Example of how to define a lisp function which can be called from C
;; for use as the callback function for `bsp-traverse-X-order'.
(defcallback my-bsp-callback :boolean
    ((node bsp-ptr) (userdata :pointer))
  ;; In the function body: all args will have been converted to lisp.
  ;; The function's return value will be converted to C.
  (declare (ignore node userdata))
  )
