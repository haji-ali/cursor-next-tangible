# cursor-next-tangible.el - Push point past intangible text
This package defines `cursor-next-tangible-mode`, a small modification of
`cursor-intangible-mode` that *pushes* point to the nearest tangible position
whenever it lands inside text with the `cursor-intangible` property. The
cursor is moved or backward depending on movement direction.
