;;;; -*- Mode: lisp; coding: utf-8-unix -*- ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;80

(in-package :tcod)

;;;; <<Context>> ==============================================================
;;;;

(defcstruct context-params
  (tcod-version :int)
  (window-x :int)
  (window-y :int)
  (pixel-width :int)
  (pixel-height :int)
  (columns :int)
  (rows :int)
  (renderer-type :int)
  (tileset :pointer)
  (vsync :int)
  (sdl-window-flags :int)
  (window-title :string)
  (argc :int)
  (argv :pointer) ;; const char * const *
  (cli-output :pointer) ;; void (*cli_output)(void *userdata, const char *output)
  (cli-userdata :pointer)
  (window-xy-defined :boolean)
  (console :pointer))

(defcstruct viewport-options
  (tcod-version :int)
  (keep-aspect :boolean)
  (integer-scaling :boolean)
  (clear-color :pointer)
  (align-x :double)
  (align-y :double))

(defcstruct context)

(define-c-function ("TCOD_context_new" context-new) :int
                    ((params :pointer) (context-out :pointer)))

(define-c-function ("TCOD_context_present" context-present) :int
                   ((context :pointer) (console :pointer) (viewport :pointer)))

(define-c-function ("TCOD_context_get_renderer_type" context-renderer-type) :int
                   ((context :pointer)))

(define-c-function ("TCOD_context_delete" context-delete) :void
                   ((context :pointer)))
