let $CACHE = expand('~/.cache')
if !($CACHE->isdirectory())
  call mkdir($CACHE, 'p')
endif
if &runtimepath !~# '/dein.vim'
  let s:dir = 'dein.vim'->fnamemodify(':p')
  if !(s:dir->isdirectory())
    let s:dir = $CACHE .. '/dein/repos/github.com/Shougo/dein.vim'
    if !(s:dir->isdirectory())
      execute '!git clone https://github.com/Shougo/dein.vim' s:dir
    endif
  endif
  execute 'set runtimepath^='
        \ .. s:dir->fnamemodify(':p')->substitute('[/\\]$', '', '')
endif

if dein#load_state('~/.cache/dein')
  call dein#begin('~/.cache/dein')
  call dein#add('tyru/eskk.vim')
  call dein#end()
endif

inoremap <silent> jj <ESC>

"SKKの辞書ファイルの場所
let g:eskk#directory = "~/.cache/dein/repos/github.com/tyru/eskk.vim"
"macSKK の辞書があればそれを、なければ AquaSKK の辞書を使う
let s:skk_dict_macskk = expand("~/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries/SKK-JISYO.L")
let s:skk_dict_aquaskk = expand("~/Library/Application Support/AquaSKK/SKK-JISYO.L")
let g:eskk#large_dictionary = {'path': filereadable(s:skk_dict_macskk) ? s:skk_dict_macskk : s:skk_dict_aquaskk, 'sorted': 1, 'encoding': 'euc-jp',}

"自動改行させないように
autocmd FileType gitcommit :set formatoptions=q

autocmd FileType gitcommit setlocal spell

set clipboard+=unnamed
