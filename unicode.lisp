;; -*- Mode: lisp; coding: utf-8-unix -*- ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;80
;;

(in-package :tcod)

;; ;; <<Unicode>> ==============================================================

(define-c-function ("TCOD_console_map_string_to_font_utf"
                    %console-map-string-to-font-utf) :void
    ((str :string) (fontchar-x :int) (fontchar-y :int)))


(defun* console-map-string-to-font-utf ((str string) (fontchar-x uint)
                                        (fontchar-y uint))
  (with-foreign-pointer-as-string (strbuf (length str))
    (%console-map-string-to-font-utf
     (lisp-string-to-foreign str strbuf (length str)
                             :encoding :utf-16)
     fontchar-x fontchar-y)))


(defcfun ("TCOD_console_print_utf" %console-print-utf) :void
  (con console) (x :int) (y :int) (fmt :string) &rest)

(defun* console-print-utf ((con console) (x ucoord) (y ucoord)
                           (fmt string) &rest args)
  (let ((str (apply #'format nil fmt args)))
    (with-foreign-pointer-as-string (strbuf (length str))
      (%console-print-utf con x y
                          (lisp-string-to-foreign str strbuf (length str)
                                                  :encoding :utf-16)))))


(defcfun ("TCOD_console_print_ex_utf" %console-print-ex-utf) :void
  (con console) (x :int) (y :int) (flag background-flag) (align alignment)
  (fmt :string) &rest)


(defun* console-print-ex-utf ((con console) (x ucoord) (y ucoord)
                              (flag background-flag) (align alignment)
                              (fmt string) &rest args)
  (let ((str (apply #'format nil fmt args)))
    (with-foreign-pointer-as-string (strbuf (length str))
      (%console-print-ex-utf con x y flag align
                             (lisp-string-to-foreign str strbuf (length str)
                                                     :encoding :utf-16)))))


(defcfun ("TCOD_console_print_rect_utf" %console-print-rect-utf) :void
  (con console) (x :int) (y :int) (w :int) (h :int)
  (fmt :string) &rest)


(defun* console-print-rect-utf ((con console) (x ucoord) (y ucoord)
                                (w ucoord) (h ucoord)
                                (fmt string) &rest args)
  (let ((str (apply #'format nil fmt args)))
    (with-foreign-pointer-as-string (strbuf (length str))
      (%console-print-rect-utf con x y w h
                               (lisp-string-to-foreign str strbuf (length str)
                                                       :encoding :utf-16)))))


(defcfun ("TCOD_console_print_rect_ex_utf" %console-print-rect-ex-utf) :void
  (con console) (x :int) (y :int) (w :int) (h :int)
  (flag background-flag) (align alignment) (fmt :string) &rest)


(defun* console-print-rect-ex-utf ((con console) (x ucoord) (y ucoord)
                                                 (w ucoord) (h ucoord)
                                                 (flag background-flag)
                                                 (align alignment)
                                                 (fmt string) &rest args)
  (let ((str (apply #'format nil fmt args)))
    (with-foreign-pointer-as-string (strbuf (length str))
      (%console-print-rect-ex-utf con x y w h flag align
                                  (lisp-string-to-foreign str strbuf
                                                          (length str)
                                                          :encoding :utf-16)))))


(defcfun ("TCOD_console_get_height_rect_utf" %console-get-height-rect-utf) :void
  (con console) (x :int) (y :int) (w :int) (h :int)
  (fmt :string) &rest)


(defun* console-get-height-rect-utf ((con console) (x ucoord) (y ucoord)
                                                   (w ucoord) (h ucoord)
                                                   (fmt string) &rest args)
  (let ((str (apply #'format nil fmt args)))
    (with-foreign-pointer-as-string (strbuf (length str))
      (%console-get-height-rect-utf con x y w h
                                    (lisp-string-to-foreign
                                     str strbuf
                                     (length str)
                                     :encoding :utf-16)))))
