set nocompatible              " be iMproved, required
filetype off                  " required

" set the runtime path to include Vundle and initialize
set rtp+=~/.vim/bundle/Vundle.vim
call vundle#begin()
" alternatively, pass a path where Vundle should install plugins
"call vundle#begin('~/some/path/here')

" let Vundle manage Vundle, required
Plugin 'VundleVim/Vundle.vim'

" The following are examples of different formats supported.
" Keep Plugin commands between vundle#begin/end.
" plugin on GitHub repo
Plugin 'tpope/vim-fugitive'
" plugin from http://vim-scripts.org/vim/scripts.html
" Plugin 'L9'
" Git plugin not hosted on GitHub
Plugin 'git://git.wincent.com/command-t.git'
" git repos on your local machine (i.e. when working on your own plugin)
Plugin 'file:///home/gmarik/path/to/plugin'
" The sparkup vim script is in a subdirectory of this repo called vim.
" Pass the path to set the runtimepath properly.
Plugin 'rstacruz/sparkup', {'rtp': 'vim/'}
" Install L9 and avoid a Naming conflict if you've already installed a
" different version somewhere else.
" Plugin 'ascenator/L9', {'name': 'newL9'}

Plugin 'davidhalter/jedi-vim'

" All of your Plugins must be added before the following line
call vundle#end()            " required
filetype plugin indent on    " required
" To ignore plugin indent changes, instead use:
"filetype plugin on
"
" Brief help
" :PluginList       - lists configured plugins
" :PluginInstall    - installs plugins; append `!` to update or just :PluginUpdate
" :PluginSearch foo - searches for foo; append `!` to refresh local cache
" :PluginClean      - confirms removal of unused plugins; append `!` to auto-approve removal
"
" see :h vundle for more details or wiki for FAQ
" Put your non-Plugin stuff after this line

""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""

nmap <silent> <C-N> :cn<CR>zv
nmap <silent> <C-P> :cp<CR>zv

" Define a custom function to open a terminal on the right side
function! OpenTerminalRight()
  botright vsplit
  wincmd l
  terminal
endfunction

" Define a custom command :T to call the function
command! T call OpenTerminalRight()
command! E Ex

command! -range=% C silent! execute 'normal! "+y'<CR>
xmap <silent> <Leader>c :C<CR>
nmap <silent> <Leader>c :'<,'>C<CR>

set number
set relativenumber
set nowrap
set ruler

call plug#begin('~/.vim/plugged')
Plug 'drewtempelmeyer/palenight.vim'
Plug 'OmniSharp/omnisharp-vim'
Plug 'powerman/vim-plugin-AnsiEsc'
Plug 'dense-analysis/ale'
Plug 'vim-scripts/AnsiEsc.vim'

Plug 'hashivim/vim-terraform'

Plug 'junegunn/fzf'
Plug 'junegunn/fzf.vim'

call plug#end()

" colorscheme palenight

set backspace=indent,eol,start

command! -nargs=1 G execute 'vimgrep /' . <q-args> . '/gj **/*' | copen | wincmd = | set nowrap

vmap <leader>c "+y

let g:clang_library_path='/usr/lib/llvm-17/lib/libclang-17.so.1'

if !exists(":DiffOrig")
    command DiffOrig vert new | set bt=nofile | r # | 0d_ | diffthis
          \ | wincmd p | diffthis
endif

command! D exec "vert new | setlocal buftype=nofile | read !git diff --word-diff=color --word-diff-regex=. " . shellescape(expand('%')) . " | colordiff" | exec "AnsiEsc"

command L set listchars=tab:→\ ,space:·,nbsp:␣,trail:•,eol:¶,precedes:«,extends:» | set list

command -nargs=1 -complete=file -bang TT tabnew<bang> <args>
nnoremap <C-Left> :tabprevious<CR>
nnoremap <C-Right> :tabnext<CR>
nnoremap <C-h> :tabprevious<CR>
nnoremap <C-l> :tabnext<CR>

" nnoremap <silent> <leader>G :

" Auto stuffs
" Only lint while you type, not on every file write
let g:ale_lint_on_text_changed = 'normal'
let g:ale_lint_on_enter = 1
" let g:ale_virtualtext_cursor = 'current'

" Use whichever linters you enabled above
let g:ale_linters = {
\   'python': [ 'pyright' ],
\   'terraform': [ 'tflint' ],
\   'sh': [ 'shellcheck' ],
\   'yaml': [ 'yamllint' ],
\}

let b:ale_python_pyright_config = {
\ 'python': {
\   'pythonPath': '/usr/bin/python3',
\   'venvPath': '/home/Absolution/venv/KALI_VENV/',
\ },
\}

" let g:ale_warn_about_trailing_whitespace = 0
" let g:ale_warn_about_trailing_blank_lines = 0
nnoremap <leader>p :ALEToggle<CR>
nnoremap <leader>] :ALENext<CR>
nnoremap <leader>[ :ALEPrevious<CR>
" <leader>b toggle just this buffer
" nnoremap <leader>b :ALEToggleBuffer<CR>
" <leader>c run checks once even if disabled
" nnoremap <leader>c :ALELint<CR>

" ANSI ESC Stuff """""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
function! AutoAnsiEsc() abort
    if get(b:, 'ansi_esc_applied', 0)
        return
    endif

    if exists(':AnsiEsc') == 2
                \ && search('\e\[[0-9;]*[[:alpha:]]', 'nw')
        silent AnsiEsc
        let b:ansi_esc_applied = 1
    endif
endfunction

augroup auto_ansi_esc
    autocmd!
    autocmd BufReadPost * call AutoAnsiEsc()
augroup END

" fzf """"""""""""""""""""""" """"""""""""""""""""""""""""""""""""""""""""""""""
set wildmenu
set wildmode=longest,full
set wildignorecase

function! s:FPathPicked(state, lines) abort
  try
    if len(a:lines) < 2 || empty(a:lines[1])
      return
    endif
    let l:key = a:lines[0]
    let l:entry = a:lines[1]
    let l:dir = get(readfile(a:state . '/cwd'), 0, '')
    let l:path = l:dir . '/' . substitute(l:entry, '/$', '', '')
    if isdirectory(l:path)
      execute 'Explore ' . fnameescape(l:path)
      return
    endif
    let l:cmd = get({
      \ 'ctrl-x': 'rightbelow split',
      \ 'ctrl-v': 'rightbelow vsplit',
      \ 'ctrl-t': 'tabedit'
      \ }, l:key, 'edit')
    execute l:cmd . ' ' . fnameescape(l:path)
  finally
    call delete(a:state, 'rf')
  endtry
endfunction

function! s:FPathExit(state, status) abort
  if a:status != 0
    call delete(a:state, 'rf')
  endif
endfunction

function! s:BrowseFiles(start) abort
  let l:script = shellescape(expand('~/.vim/scripts/fzf-path.py'))
  let l:ignore = shellescape(expand('~/.vim/scripts/fzfignore'))
  let l:state = tempname()
  call mkdir(l:state, 'p')
  let l:base_dir = getcwd()
  let l:requested = empty(a:start) ? l:base_dir : fnamemodify(a:start, ':p')
  let l:start_dir = isdirectory(l:requested) ? l:requested : l:base_dir
  let l:initial = isdirectory(l:requested) ? '' : a:start
  call writefile([l:base_dir], l:state . '/base')
  call writefile([l:start_dir], l:state . '/cwd')
  call writefile(['dir'], l:state . '/mode')

  let l:base = 'python3 ' . l:script . ' '
  let l:args = ' ' . l:ignore . ' ' . shellescape(l:state)
  let l:list = l:base . 'list' . l:args
  let l:tab = l:base . 'tab' . l:args
  let l:up = l:base . 'up' . l:args
  let l:enter = l:base . 'enter' . l:args
  let l:prompt = l:base . 'prompt' . l:args
  let l:toggle = l:base . 'toggle' . l:args

  let l:options = [
        \ '--query', l:initial,
        \ '--prompt', '[DIR] ./ > ',
        \ '--tiebreak=index', '--scheme=path', '--layout=reverse-list',
        \ '--no-multi', '--expect=ctrl-x,ctrl-v,ctrl-t',
        \ '--header', 'C-A DIR/ALL  TAB complete/enter dir  C-W/S-TAB back  ENTER open/enter  C-X/C-V/C-T split/tab',
        \ '--bind', 'start:transform-prompt(' . l:prompt . ')',
        \ '--bind', 'ctrl-a:transform(' . l:toggle . ')',
        \ '--bind', 'tab:transform-query(' . l:tab . ' {})+reload(' . l:list . ')+transform-prompt(' . l:prompt . ')',
        \ '--bind', 'btab,ctrl-w:transform-query(' . l:up . ')+reload(' . l:list . ')+transform-prompt(' . l:prompt . ')',
        \ '--bind', 'enter:transform(' . l:enter . ' {})',
        \ ]
  let l:spec = {
        \ 'source': l:list,
        \ 'options': l:options,
        \ 'sink*': function('s:FPathPicked', [l:state]),
        \ 'exit': function('s:FPathExit', [l:state]),
        \ }
  " Optional: preserve your personalised popup dimensions in .vimrc using:
  " let g:fzf_path_window = {'width': 0.75, 'height': 0.55, 'border': 'rounded'}
  if exists('g:fzf_path_window')
    let l:spec.window = g:fzf_path_window
  endif
  call fzf#run(fzf#wrap('Files', l:spec))
endfunction

command! -nargs=? -complete=dir Files call <SID>BrowseFiles(<q-args>)
command! -nargs=? -complete=dir FPath call <SID>BrowseFiles(<q-args>)
nnoremap <silent> <leader>F :Files<CR>
command! -nargs=? -complete=dir FilesAll call fzf#vim#files(<q-args>)
nnoremap <silent> <leader>A :FilesAll<CR>

" vim-fugitive """""""""""""" """"""""""""""""""""""""""""""""""""""""""""""""""

function! s:OpenHeadDiff() abort
    let l:work = win_getid()

    Gvdiffsplit HEAD

    let l:head = win_getid()

    " HEAD comparison pane
    let b:head_diff_work = l:work
    let b:head_diff_ref = l:head
    nnoremap <silent> <buffer> q :call <SID>CloseHeadDiff()<CR>

    " Original working file pane
    call win_gotoid(l:work)
    let b:head_diff_work = l:work
    let b:head_diff_ref = l:head
    nnoremap <silent> <buffer> q :call <SID>CloseHeadDiff()<CR>

    call win_gotoid(l:head)
endfunction

function! s:CloseHeadDiff() abort
    let l:work = get(b:, 'head_diff_work', 0)
    let l:head = get(b:, 'head_diff_ref', 0)

    " Close the HEAD comparison
    if win_gotoid(l:head)
        silent! nunmap <buffer> q
        close
    endif

    " Return to original working file
    if win_gotoid(l:work)
        silent! nunmap <buffer> q
        diffoff
    endif
endfunction

nnoremap <silent> <leader>D :call <SID>OpenHeadDiff()<CR>
