
(in-package :tcod)

;;;; <<Image>> ================================================================


;;; image.h


;;TCODLIB_API TCOD_image_t TCOD_image_new(int width, int height);
(define-c-function ("TCOD_image_new" image-new) image
  ((width :int) (height :int))
  "Return a new image, filled with black.")

(define-c-function ("TCOD_image_refresh_console" image-refresh-console) :void
  ((image image) (con console)))

(define-c-function ("TCOD_image_delete" image-delete) :void
  ((image image)))

;;TCODLIB_API TCOD_image_t TCOD_image_from_console(TCOD_console_t console);
(define-c-function ("TCOD_image_from_console" image-from-console) image
  ((con console))
  "Return a new image whose contents are a 'screenshot' of the
console =CON=.")

;;TCODLIB_API TCOD_image_t TCOD_image_load(const char *filename);
(define-c-function ("TCOD_image_load" image-load) image
  ((filename :string))
  "Read an image from a file and return it.")

(define-c-function ("TCOD_image_invert" image-invert) :void
  ((image image)))

(define-c-function ("TCOD_image_hflip" image-hflip) :void
  ((image image)))

(define-c-function ("TCOD_image_vflip" image-vflip) :void
  ((image image)))

(define-c-function ("TCOD_image_rotate90" image-rotate90) :void
  ((image image) (num-rotations :int)))

(define-c-function ("TCOD_image_scale" image-scale) :void
  ((image image) (new-width :int) (new-height :int)))

(define-c-function ("TCOD_image_clear_wrapper" image-clear) :void
  ((image image) (colour colournum))
  "Fill the image =IMAGE= with the colour =COLOUR=.")

;;TCODLIB_API void TCOD_image_save(TCOD_image_t image, const char *filename);
(define-c-function ("TCOD_image_save" image-save) :void
  ((image image) (filename :string))
  "Write the image =IMAGE= to a file. The filename must end in =.BMP=
or =.PNG=.")


;;TCODLIB_API void TCOD_image_get_size(TCOD_image_t image, int *w,int *h);
;;TCODLIB_API TCOD_color_t TCOD_image_get_pixel(TCOD_image_t image,int x, int y);
(define-c-function ("TCOD_image_get_pixel_wrapper" image-get-pixel) colournum
  ((image image) (pixel-x :int) (pixel-y :int))
  "Return the colour of the pixel at =(PIXEL-X, PIXEL-Y)= in =IMAGE=.")


;;TCODLIB_API TCOD_color_t TCOD_image_get_mipmap_pixel(TCOD_image_t image,
;; float x0,float y0, float x1, float y1);
(define-c-function ("TCOD_image_get_mipmap_pixel_wrapper"
          image-get-mipmap-pixel) colournum
  ((image image) (x0 :float) (y0 :float) (x1 :float) (y1 :float))
  "Calculate the interpolated colour of the pixel at =(PIXEL-X, PIXEL-Y)=
in =IMAGE=.")


;;TCODLIB_API void TCOD_image_put_pixel(TCOD_image_t image,int x, int y,
;; TCOD_color_t col);
(define-c-function ("TCOD_image_put_pixel_wrapper" image-put-pixel) :void
  ((image image) (pixel-x :int) (pixel-y :int) (colour colournum))
  "Set the colour of the pixel at =(PIXEL-X, PIXEL-Y)= in =IMAGE= to =COLOUR=.")

;;TCODLIB_API void TCOD_image_blit(TCOD_image_t image, TCOD_console_t console,
;; float x, float y,
;;      TCOD_bkgnd_flag_t bkgnd_flag, float scalex, float scaley, float angle);
(define-c-function ("TCOD_image_blit" image-blit) :void
    ((image image) (con console) (x :int) (y :int) (flag background-flag)
     (scalex :float) (scaley :float) (angle :float))
  (assert (legal-console-coordinates? con x y))
  (call-it))


;;TCODLIB_API void TCOD_image_blit_rect(TCOD_image_t image,
;; TCOD_console_t console, int x, int y, int w, int h,
;;      TCOD_bkgnd_flag_t bkgnd_flag);
(define-c-function ("TCOD_image_blit_rect" image-blit-rect) :void
    ((image image) (con console) (x :int) (y :int) (width :int) (height :int)
     (flag background-flag))
  (assert (legal-console-coordinates? con x y))
  (call-it))


(define-c-function ("TCOD_image_blit_2x" image-blit-2x) :void
    ((image image) (dest console) (dx :int) (dy :int) (sx :int) (sy :int)
     (width :int) (height :int)))


;;TCODLIB_API void TCOD_image_delete(TCOD_image_t image);
;;TCODLIB_API void TCOD_image_set_key_color(TCOD_image_t image,
;; TCOD_color_t key_color);
(define-c-function ("TCOD_image_set_key_color" image-set-key-color) :void
  ((image image) (key-color colournum)))
(defun image-set-key-colour (image key-colour)
  (image-set-key-color image key-colour))


(defcfun ("TCOD_image_get_size" %image-get-size) :void
  (image image) (widthptr :pointer) (heightptr :pointer))


(defun* (image-get-width -> uint32) ((image image))
  (with-foreign-object (width :int)
    (with-foreign-object (height :int)
      (%image-get-size image width height)
      (mem-aref width :int))))


(defun* (image-get-height -> uint32) ((image image))
  (with-foreign-object (width :int)
    (with-foreign-object (height :int)
      (%image-get-size image width height)
      (mem-aref height :int))))


(define-c-function ("TCOD_image_get_alpha" image-get-alpha) :int
  ((image image) (x :int) (y :int)))

(define-c-function ("TCOD_image_is_pixel_transparent"
                    image-is-pixel-transparent?) :boolean
  ((image image) (x :int) (y :int)))
