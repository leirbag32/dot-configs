set nocompatible
filetype plugin indent on
syntax enable

" -----------------------------------------------------------------------------
" General behaviour
" -----------------------------------------------------------------------------
set esckeys
set ttimeout
set ttimeoutlen=1000
set encoding=utf-8
set hidden                      " keep buffers around when switching
set backspace=indent,eol,start
set autoread
set nobackup nowritebackup
set undofile undodir=~/.vim/undo//
set directory=~/.vim/swap//
set history=1000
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


" Buffer bar: list open buffers in the tabline, clickable on Vim 9.2.0338+
let s:bufline_click = has('patch-9.2.0338')

function! BufferLine() abort
  let l:s = ''
  for l:b in getbufinfo({'buflisted': 1})
    let l:name = empty(l:b.name) ? '[No Name]' : fnamemodify(l:b.name, ':t')
    let l:label = ' ' . l:b.bufnr . ':' . l:name . (l:b.changed ? ' +' : '') . ' '
    let l:s .= (l:b.bufnr == bufnr('%') ? '%#TabLineSel#' : '%#TabLine#')
    let l:s .= s:bufline_click
          \ ? '%' . l:b.bufnr . '[BufferLineClick]' . l:label . '%[]'
          \ : l:label
  endfor
  return l:s . '%#TabLineFill#'
endfunction

" Left click opens the buffer, middle click closes it
function! BufferLineClick(info) abort
  if a:info.button ==# 'l'
    execute 'buffer' a:info.minwid
  elseif a:info.button ==# 'm'
    execute 'bdelete' a:info.minwid
  endif
  return 1
endfunction

set showtabline=2
set tabline=%!BufferLine()

" -----------------------------------------------------------------------------
" Search
" -----------------------------------------------------------------------------
set incsearch hlsearch
set ignorecase smartcase

if executable('rg')
  set grepprg=rg\ --vimgrep\ --smart-case
  set grepformat=%f:%l:%c:%m
endif

" -----------------------------------------------------------------------------
" Plugins
" -----------------------------------------------------------------------------
" No plugin manager. Plugins are plain git clones under ~/.vim/pack/plugins/opt
" loaded explicitly with :packadd below, so load order stays predictable and the
" only dependency is git. :PluginInstall clones what is missing (it also runs
" itself on the first start), :PluginUpdate fast-forwards everything.

let s:pack_dir = expand('~/.vim/pack/plugins/opt')

let s:plugins = [
      \ ['fzf',        'https://github.com/junegunn/fzf.git'],
      \ ['fzf.vim',    'https://github.com/junegunn/fzf.vim.git'],
      \ ['lsp',        'https://github.com/yegappan/lsp.git'],
      \ ['catppuccin', 'https://github.com/catppuccin/vim.git'],
      \ ]

function! s:PluginInstall() abort
  if !executable('git')
    echohl WarningMsg | echomsg 'vimrc: git not found, skipping plugin install' | echohl NONE
    return
  endif
  if !isdirectory(s:pack_dir)
    call mkdir(s:pack_dir, 'p')
  endif
  for [l:name, l:url] in s:plugins
    let l:dest = s:pack_dir . '/' . l:name
    if isdirectory(l:dest)
      continue
    endif
    echo 'vimrc: cloning ' . l:name . ' ...'
    call system('git clone --depth 1 --quiet ' . shellescape(l:url) . ' ' . shellescape(l:dest))
  endfor
  " fzf keeps its binary out of the repo; the bundled installer fetches it.
  let l:installer = s:pack_dir . '/fzf/install'
  if !executable('fzf') && filereadable(l:installer)
    echo 'vimrc: fetching the fzf binary ...'
    call system(shellescape(l:installer) . ' --bin')
  endif
  silent! helptags ALL
  echomsg 'vimrc: plugins installed, restart Vim to load them'
endfunction

function! s:PluginUpdate() abort
  for [l:name, l:url] in s:plugins
    let l:dest = s:pack_dir . '/' . l:name
    if isdirectory(l:dest)
      echo 'vimrc: updating ' . l:name . ' ...'
      call system('git -C ' . shellescape(l:dest) . ' pull --quiet --ff-only')
    endif
  endfor
  silent! helptags ALL
  echomsg 'vimrc: plugins updated'
endfunction

command! PluginInstall call s:PluginInstall()
command! PluginUpdate  call s:PluginUpdate()

function! s:Packadd(name) abort
  if !isdirectory(s:pack_dir . '/' . a:name)
    return 0
  endif
  execute 'packadd' a:name
  return 1
endfunction

if !isdirectory(s:pack_dir . '/fzf') || !isdirectory(s:pack_dir . '/lsp')
      \ || !isdirectory(s:pack_dir . '/catppuccin')
  augroup PluginBootstrap
    autocmd!
    autocmd VimEnter * call s:PluginInstall()
  augroup END
endif

" -----------------------------------------------------------------------------
" Colorscheme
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
call s:Packadd('catppuccin')

" The plain 'catppuccin' scheme follows 'background': Latte when light, Mocha
" when dark. Name a flavour directly (catppuccin_frappe, catppuccin_macchiato)
" to pin one. The built-ins stay as the fallback for a bare machine.
call s:PickColors(['catppuccin', 'retrobox', 'lunaperche', 'morning'])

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
  autocmd FileType c,cpp if s:InKernelTree() | call s:KernelStyle() | else | call s:UserspaceCStyle() | endif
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

nnoremap <leader><Space> :nohlsearch<CR>
nnoremap <leader>w :write<CR>
nnoremap <leader>q :quit<CR>
nnoremap <leader>b :buffers<CR>:buffer<Space>
nnoremap <leader>e :edit <C-r>=expand('%:p:h').'/'<CR>
nnoremap <leader>g :grep! <C-r><C-w><CR>:copen<CR>
nnoremap <leader>m :make!<CR>:copen<CR>
" Reformat the whole buffer with 'formatprg' (a trailing " comment would end up
" inside the mapping, so it lives on its own line).
nnoremap <leader>f gggqG``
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
" -----------------------------------------------------------------------------
" fzf: fuzzy finding
" -----------------------------------------------------------------------------
let s:have_fzf = s:Packadd('fzf') && s:Packadd('fzf.vim')

if s:have_fzf
  " The installer drops the binary beside the plugin rather than on $PATH.
  let s:fzf_bin = s:pack_dir . '/fzf/bin'
  if isdirectory(s:fzf_bin) && stridx($PATH, s:fzf_bin) < 0
    let $PATH = s:fzf_bin . ':' . $PATH
  endif

  let g:fzf_layout = {'down': '40%'}
  let g:fzf_preview_window = ['right:50%:hidden', 'ctrl-/']
  let g:fzf_action = {'ctrl-t': 'tab split', 'ctrl-s': 'split', 'ctrl-v': 'vsplit'}

  " rg honours .gitignore, which keeps target/ and build output out of the list
  " without having to restate 'wildignore' here.
  if executable('rg')
    let $FZF_DEFAULT_COMMAND = "rg --files --hidden --follow"
          \ . " --glob '!.git' --glob '!target' --glob '!build'"
  endif

  " Search from the repo root, not from wherever the current buffer sits: in a
  " kernel or cargo tree the buffer is usually many levels down.
  function! s:ProjectRoot() abort
    let l:dir = empty(expand('%')) ? getcwd() : expand('%:p:h')
    let l:root = systemlist('git -C ' . shellescape(l:dir) . ' rev-parse --show-toplevel')
    return (v:shell_error == 0 && !empty(l:root)) ? l:root[0] : getcwd()
  endfunction

  nnoremap <silent> <leader>o :execute 'Files' fnameescape(<SID>ProjectRoot())<CR>
  nnoremap <silent> <leader>O :Files<CR>
  nnoremap <silent> <leader>h :History<CR>
  nnoremap <silent> <leader>/ :Rg<CR>
  nnoremap <silent> <leader>t :Tags<CR>
  nnoremap <silent> <leader>T :BTags<CR>
  " Same key as the vanilla :buffers prompt above, just the picker version.
  nnoremap <silent> <leader>b :Buffers<CR>
endif

" -----------------------------------------------------------------------------
" LSP: rust-analyzer
" -----------------------------------------------------------------------------
" yegappan/lsp is written in Vim9 script and needs Vim 9.0+. On anything older
" this block is skipped and the ctags/cscope setup above stays the whole story.
let s:have_lsp = has('patch-9.0.0000') && s:Packadd('lsp')

if s:have_lsp
  set completeopt=menuone,popup,noselect
  set shortmess+=c

  call LspOptionsSet({
        \ 'autoComplete': v:true,
        \ 'omniComplete': v:false,
        \ 'autoHighlight': v:false,
        \ 'autoHighlightDiags': v:true,
        \ 'showDiagInPopup': v:true,
        \ 'showDiagOnStatusLine': v:false,
        \ 'showDiagWithSign': v:true,
        \ 'showDiagWithVirtualText': v:false,
        \ 'showInlayHints': v:false,
        \ 'showSignature': v:true,
        \ 'echoSignature': v:false,
        \ 'usePopupInCodeAction': v:true,
        \ 'useQuickfixForLocations': v:true,
        \ 'keepFocusInReferences': v:true,
        \ 'ignoreMissingServer': v:true,
        \ 'snippetSupport': v:false,
        \ 'diagSignErrorText': 'E>',
        \ 'diagSignWarningText': 'W>',
        \ 'diagSignInfoText': 'I>',
        \ 'diagSignHintText': 'H>',
        \ })

  " rust-analyzer reports cfg-disabled code as a Hint whose range covers the
  " whole block, and 'highlightDiagInline' then paints every line of it. Keep
  " the H> sign in the gutter and drop the block colouring. A :colorscheme
  " resets highlight groups, so reassert it on ColorScheme as well.
  augroup LspDiagHintQuiet
    autocmd!
    autocmd ColorScheme * highlight! link LspDiagInlineHint NONE
  augroup END
  highlight! link LspDiagInlineHint NONE

  " rootSearch also lists rust-project.json so Rust-for-Linux trees, which have
  " no Cargo.toml, still resolve a workspace root.
  if executable('rust-analyzer')
    call LspAddServer([{
          \ 'name': 'rustanalyzer',
          \ 'filetype': ['rust'],
          \ 'path': exepath('rust-analyzer'),
          \ 'args': [],
          \ 'syncInit': v:true,
          \ 'rootSearch': ['Cargo.toml', 'rust-project.json'],
          \ 'workspaceConfig': {
          \   'rust-analyzer': {
          \     'cargo': {'buildScripts': {'enable': v:true}},
          \     'procMacro': {'enable': v:true},
          \     'checkOnSave': v:true,
          \     'check': {'command': 'clippy'},
          \     'inlayHints': {
          \       'typeHints': {'enable': v:true},
          \       'parameterHints': {'enable': v:true},
          \       'chainingHints': {'enable': v:true},
          \     },
          \   },
          \ },
          \ }])
  endif

  " Buffer-local, so gd/K/gr keep their built-in meaning everywhere the server
  " is not attached (kernel C files included).
  function! s:LspMaps() abort
    nnoremap <buffer> <silent> gd         :LspGotoDefinition<CR>
    nnoremap <buffer> <silent> gD         :LspGotoDeclaration<CR>
    nnoremap <buffer> <silent> gy         :LspGotoTypeDef<CR>
    nnoremap <buffer> <silent> gi         :LspGotoImpl<CR>
    nnoremap <buffer> <silent> gr         :LspShowReferences<CR>
    nnoremap <buffer> <silent> K          :LspHover<CR>
    nnoremap <buffer> <silent> <leader>p  :LspPeekDefinition<CR>
    nnoremap <buffer> <silent> <leader>r  :LspRename<CR>
    nnoremap <buffer> <silent> <leader>a  :LspCodeAction<CR>
    nnoremap <buffer> <silent> <leader>s  :LspDocumentSymbol<CR>
    nnoremap <buffer> <silent> <leader>S  :LspSymbolSearch<CR>
    nnoremap <buffer> <silent> <leader>u  :LspOutline<CR>
    nnoremap <buffer> <silent> <leader>d  :LspDiag show<CR>
    nnoremap <buffer> <silent> <leader>i  :LspInlayHints toggle<CR>
    nnoremap <buffer> <silent> <leader>ci :LspIncomingCalls<CR>
    nnoremap <buffer> <silent> <leader>co :LspOutgoingCalls<CR>
    nnoremap <buffer> <silent> [d         :LspDiag prev<CR>
    nnoremap <buffer> <silent> ]d         :LspDiag next<CR>
  endfunction

  augroup LspMappings
    autocmd!
    autocmd User LspAttached call s:LspMaps()
  augroup END
endif
