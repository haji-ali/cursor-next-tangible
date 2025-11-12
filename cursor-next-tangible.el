;;; cursor-next-tangible.el --- Push point past intangible text -*- lexical-binding: t; -*-

;; Author: Abdul-Lateef Haji-Ali
;; Version: 0.1
;; Keywords: convenience, cursor, editing
;; Package-Requires: ((emacs "26.1"))
;; URL: https://github.com/haji-ali/cursor-next-tangible

;;; Commentary:
;;
;; This package defines `cursor-next-tangible-mode`, a small modification of
;; `cursor-intangible-mode` that *pushes* point to the nearest tangible
;; position whenever it lands inside text with the `cursor-intangible`
;; property. The cursor is moved or backward depending on movement direction.

;;; Code:

(defcustom cursor-next-tangible-intangible-point-max nil
  "If non-nil, treat (point-max) as intangible."
  :type 'boolean
  :group 'cursor-next-tangible)

(defun cursor-next-tangible--skip-p (pos)
  "Test if position POS should be skipped as intangible."
  (or (get-char-property pos 'cursor-intangible)
      (invisible-p pos)
      (and cursor-next-tangible-intangible-point-max
           (eq pos (point-max)))))

(defun cursor-next-tangible--advance (pos limit)
  "Advance POS in direction of LIMIT.
If POS is in display, advance display."
  (let* ((dir (if (> limit pos) +1 -1))
         (ret (if (get-char-property pos 'display)
                  (or (if (> dir 0)
                          (next-single-property-change pos 'display)
                        ;; TODO: If we are going back, we should go the beginning of the
                        ;; display.
                        (previous-single-property-change pos 'display))
                      limit)
                (+ pos dir))))
    (or (and (< dir 0)
             (get-char-property ret 'display)
             ;; If we are moving back and there's a display property,
             ;; then move to the beginning of it
             (or (previous-single-property-change ret 'display) limit))
        ret)))

(defun cursor-next-tangible--find (pos limit)
  "Return the nearest tangible position from POS moving in direction DIR.
DIR should be +1 or -1."
  (let ((dir (if (> limit pos) +1 -1)))
    (while (and (/= pos limit)
                (cursor-next-tangible--skip-p pos))
      (setq pos (cursor-next-tangible--advance pos limit)))
    (and (not (cursor-next-tangible--skip-p pos))
         pos)))

(defun cursor-next-tangible--move (window &optional curpos)
  "If point in WINDOW is on intangible text, move it to the next
tangible spot."
  (let* ((curpos (or curpos (window-point window)))
         (lastpos (or (window-parameter window 'cursor-next-tangible--last-pos)
                      curpos))
         (dir (if (> curpos lastpos) +1 -1))
         (limit (if (> dir 0) (point-max) (point-min)))
         (newpos curpos))
    (when (cursor-next-tangible--skip-p curpos)
      ;; We can't go to this location.
      (setq newpos (or
                    ;; First try to move as much as possible to curpos
                    (cursor-next-tangible--find
                     curpos
                     (cursor-next-tangible--advance lastpos limit))
                    ;; If not possible, try to continue in the same direction
                    (cursor-next-tangible--find curpos limit)
                    lastpos))
      (when (/= newpos curpos)
        (set-window-point window newpos)))
    (set-window-parameter window 'cursor-next-tangible--last-pos newpos)))

(defun cursor-next-tangible--pre-redisplay (window)
  "Function for `pre-redisplay-functions' to enforce tangible cursor positions."
  (ignore-errors
    (cursor-next-tangible--move window)))

;;;###autoload
(define-minor-mode cursor-next-tangible-mode
  "Keep point in tangible regions of text.

When enabled, point will be automatically pushed to the nearest
tangible position whenever it moves into a region that has the
`cursor-intangible` text property."
  :lighter " Tang"
  :group 'editing
  (if cursor-next-tangible-mode
      (progn
        (when cursor-intangible-mode
          (cursor-intangible-mode -1))
        (add-hook 'pre-redisplay-functions
                  #'cursor-next-tangible--pre-redisplay nil t))
    (remove-hook 'pre-redisplay-functions
                 #'cursor-next-tangible--pre-redisplay t)))

(provide 'cursor-next-tangible)

;;; cursor-next-tangible.el ends here
