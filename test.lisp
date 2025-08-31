;;;; -*- Mode: lisp; coding: utf-8-unix -*- ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;80

(in-package :tcod)

;;;; <<Testing>> ==============================================================

(defun test ()
  (with-foreign-object (params '(:pointer (:struct context-params)))
    (with-foreign-object (c '(:pointer (:struct context)))
      (let ((console (tcod:console-new 80 25)))
        (setf (foreign-slot-value params '(:struct context-params) 'console) console
              ;; (foreign-slot-value params '(:struct context-params) 'window-title) "Libtcod Project"
              (foreign-slot-value params '(:struct context-params) 'vsync) t)
        (context-new params c)
        c))))

(defun hello-world ()
  (tcod:console-init-root 80 50 :title "Libtcod Hello World")
  (tcod:console-set-alignment *root* :center)
  (tcod:console-print tcod:*root* 40 25 "Hello World!")
  (tcod:console-flush)
  (tcod:console-wait-for-keypress t))
