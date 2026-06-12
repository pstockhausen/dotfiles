" general
set history=500

filetype plugin on
filetype indent on

set autoread
au FocusGained,BufEnter * silent! checktime

" interface
" set 7 lines to the cursor - when moving vertically using j/k
set so=7

let $LANG='en'
set langmenu=en

" always show current position
set ruler

" colors & fonts
syntax enable
set regexpengine=0

if $COLORTERM == 'gnome-terminal'
    set t_Co=256
endif
