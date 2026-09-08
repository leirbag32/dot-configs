set nocompatible
filetype plugin indent on
syntax enable

" -----------------------------------------------------------------------------
" General behaviour
" -----------------------------------------------------------------------------
set encoding=utf-8
set hidden                      " keep buffers around when switching
set backspace=indent,eol,start
set autoread
set nobackup nowritebackup
set undofile undodir=~/.vim/undo//
set directory=~/.vim/swap//
set history=1000
set ttimeoutlen=10              " no delay leaving insert mode
set updatetime=300
set splitbelow splitright
set lazyredraw

if !isdirectory(expand('~/.vim/undo')) | call mkdir(expand('~/.vim/undo'), 'p') | endif
if !isdirectory(expand('~/.vim/swap')) | call mkdir(expand('~/.vim/swap'), 'p') | endif

if has('clipboard')
  set clipboard^=unnamed,unnamedplus
endif

if has('mouse')
  set mouse=a
endif

" -----------------------------------------------------------------------------
" UI
" -----------------------------------------------------------------------------
set number relativenumber
set signcolumn=number
set ruler showcmd
set laststatus=2
set cursorline
set scrolloff=5 sidescrolloff=8
set display=lastline
set nowrap
set list listchars=tab:\ \ ,trail:·,nbsp:+,extends:>,precedes:<
set wildmenu wildmode=longest:full,full
set wildignore+=*.o,*.ko,*.a,*.so,*.cmd,*.mod.c,*.order,*.symvers,tags,cscope.*
set wildignore+=*/target/*,*/build/*,*/.git/*

" Statusline: shows whether the buffer is on tabs or spaces, which matters a lot
" when you bounce between kernel C and Rust in the same session.
function! StatusIndent() abort
  return (&expandtab ? 'sp:' : 'tab:') . &shiftwidth
endfunction
set statusline=%<%f\ %h%m%r%=%{StatusIndent()}\ \ %{&ft}\ \ %-14.(%l,%c%V%)\ %P

" -----------------------------------------------------------------------------
" Search
" -----------------------------------------------------------------------------
set incsearch hlsearch
set ignorecase smartcase
nnoremap <silent> <Esc><Esc> :nohlsearch<CR>

if executable('rg')
  set grepprg=rg\ --vimgrep\ --smart-case
  set grepformat=%f:%l:%c:%m
endif

" -----------------------------------------------------------------------------
" Colorscheme (light)
" -----------------------------------------------------------------------------
set background=light

if has('termguicolors') && ($COLORTERM ==# 'truecolor' || $COLORTERM ==# '24bit')
  set termguicolors
endif

function! s:PickColors(names) abort
  for l:name in a:names
    try
      execute 'colorscheme' l:name
      return
    catch /^Vim\%((\a\+)\)\=:E185/
      continue
    endtry
  endfor
endfunction
call s:PickColors(['retrobox', 'lunaperche', 'morning'])

" Trailing whitespace: an instant patch rejection, so make it loud.
augroup ExtraWhitespaceHi
  autocmd!
  autocmd ColorScheme * highlight ExtraWhitespace ctermbg=217 guibg=#ffb3b3
  autocmd BufWinEnter,InsertLeave * match ExtraWhitespace /\s\+$/
  autocmd InsertEnter * match ExtraWhitespace /\s\+\%#\@<!$/
augroup END
highlight ExtraWhitespace ctermbg=217 guibg=#ffb3b3

" -----------------------------------------------------------------------------
" Indentation defaults (per-filetype rules below override these)
" -----------------------------------------------------------------------------
set autoindent
set expandtab tabstop=4 softtabstop=4 shiftwidth=4
set shiftround

" -----------------------------------------------------------------------------
" Kernel / U-Boot C style
" -----------------------------------------------------------------------------
" Both trees carry Kconfig + MAINTAINERS at the root, so search upwards for one.
function! s:InKernelTree() abort
  let l:dir = expand('%:p:h') . ';'
  return !empty(findfile('Kbuild', l:dir))
        \ || !empty(findfile('MAINTAINERS', l:dir))
        \ || !empty(findfile('Kconfig', l:dir))
endfunction

function! s:KernelStyle() abort
  setlocal noexpandtab
  setlocal tabstop=8 softtabstop=8 shiftwidth=8
  setlocal textwidth=80
  setlocal colorcolumn=81,101         " 80 preferred, 100 is the hard limit
  setlocal cindent
  setlocal cinoptions=:0,l1,t0,g0,(0,W8
  setlocal formatoptions=tcqlron
  setlocal path+=include,arch/**/include,tools/include
  setlocal comments^=s:/*,mb:\ *,ex:\ */
endfunction

function! s:UserspaceCStyle() abort
  setlocal expandtab tabstop=4 softtabstop=4 shiftwidth=4
  setlocal textwidth=100 colorcolumn=101
  setlocal cindent
endfunction

" -----------------------------------------------------------------------------
" Rust
" -----------------------------------------------------------------------------
function! s:RustStyle() abort
  setlocal expandtab tabstop=4 softtabstop=4 shiftwidth=4
  setlocal textwidth=100 colorcolumn=101
  setlocal formatoptions-=t formatoptions+=croqlj
  if executable('rustfmt')
    setlocal formatprg=rustfmt\ --emit=stdout\ --quiet
  endif
  " Rust-for-Linux still uses rustfmt, so no special case needed there.
  if filereadable('Cargo.toml')
    setlocal makeprg=cargo\ build
    setlocal errorformat=
          \%-G,%-Gerror:\ aborting\ %.%#,%-Gerror:\ Could\ not\ compile\ %.%#,
          \%Eerror:\ %m,%Eerror[E%n]:\ %m,%Wwarning:\ %m,%Inote:\ %m,
          \%C\ %#-->\ %f:%l:%c,%-G%.%#
  endif
endfunction

" -----------------------------------------------------------------------------
" Filetype hooks
" -----------------------------------------------------------------------------
augroup DevFiletypes
  autocmd!
  autocmd FileType c,cpp call s:InKernelTree() ? s:KernelStyle() : s:UserspaceCStyle()
  autocmd FileType rust call s:RustStyle()

  " Tab-indented by convention
  autocmd FileType make,kconfig,dts,dtsi,gitconfig
        \ setlocal noexpandtab tabstop=8 softtabstop=8 shiftwidth=8
  autocmd BufRead,BufNewFile *.dts,*.dtsi,*.dtso setfiletype dts
  autocmd BufRead,BufNewFile Kconfig*,*.defconfig setfiletype kconfig
  autocmd BufRead,BufNewFile *.its,*.cfg
        \ if expand('%:p') =~# 'u-boot' | setlocal noexpandtab shiftwidth=8 | endif

  " Patches and commit messages
  autocmd FileType gitcommit setlocal textwidth=72 colorcolumn=73 spell
  autocmd FileType diff setlocal noexpandtab nolist

  " Jump back to the last cursor position
  autocmd BufReadPost * if line("'\"") > 0 && line("'\"") <= line('$')
        \ | execute 'normal! g`"' | endif
augroup END

" -----------------------------------------------------------------------------
" Tags / navigation
" -----------------------------------------------------------------------------
set tags=./tags;,tags;                " search upwards to the tree root
if has('cscope') && filereadable('cscope.out')
  set cscopetag cscopeverbose
  silent! cscope add cscope.out
endif

" -----------------------------------------------------------------------------
" Mappings
" -----------------------------------------------------------------------------
let mapleader = ','

nnoremap <leader>w :write<CR>
nnoremap <leader>q :quit<CR>
nnoremap <leader>b :buffers<CR>:buffer<Space>
nnoremap <leader>e :edit <C-r>=expand('%:p:h').'/'<CR>
nnoremap <leader>g :grep! <C-r><C-w><CR>:copen<CR>
nnoremap <leader>m :make!<CR>:copen<CR>
nnoremap <leader>f gggqG``                     " reformat buffer with formatprg
nnoremap <leader>l :setlocal list!<CR>
nnoremap <leader>n :setlocal relativenumber!<CR>

" Quickfix / location list stepping
nnoremap [q :cprevious<CR>
nnoremap ]q :cnext<CR>
nnoremap [Q :cfirst<CR>
nnoremap ]Q :clast<CR>

" Window movement
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

" Keep the selection when re-indenting
vnoremap < <gv
vnoremap > >gv

" Strip trailing whitespace on the current buffer
command! StripWhitespace call s:StripWhitespace()
function! s:StripWhitespace() abort
  let l:view = winsaveview()
  keeppatterns %substitute/\s\+$//e
  call winrestview(l:view)
endfunction

" Run checkpatch on the current file (kernel and U-Boot both ship it)
command! Checkpatch execute '!'
      \ . fnameescape(findfile('scripts/checkpatch.pl', expand('%:p:h') . ';'))
      \ . ' --strict --file ' . shellescape(expand('%:p'))
