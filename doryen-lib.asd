;;;; -*- Mode: lisp; indent-tabs-mode: nil -*-

(defpackage #:tcod-system
        (:use #:cl #:asdf))

(in-package #:tcod-system)

(pushnew :tcod-legacy *features*)
;;(pushnew :tcod2 *features*)) ;; Uncomment if you want to use most recent libtcod (v2.1.1 as of August 2025)
  ;;

(defsystem doryen-lib
    :description "Common Lisp bindings for libtcod, a truecolour
terminal-emulation library written in C."
    :author "Paul Sexton <eeeickythump@gmail.com>"
    :components
  ((:file "package")
   (:file "tcod")
   (:file "console")
   #+tcod2 (:file "context")
   (:file "util")
   (:file "input")
   (:file "unicode")
   (:file "color")
   (:file "tcod-colours")
   (:file "dormouse"))
    :depends-on ("cffi" "cffi-libffi" "defstar"
                        "iterate" "alexandria"
                        "cl-ppcre"))
