" Commit each comment at its first closer. Batch adjacent comments to
" bound the backtracking stack even at the 8 KiB detection limit.
let s:comment = '\%(//.\{-}\n\|/\*\_.\{-}\*/\)\@>\_s*'
let s:gap = '\_s*\%(\%(\%(' . s:comment . '\)\{1,128}\)\@>\)*'
let s:header = '\%#=1^' . s:gap . 'STIL\%(\_s\|/\)\@=' . s:gap . '[12]\.0' . s:gap . '[;{]'
unlet s:comment s:gap

function! s:DetectSpf() abort
  if !empty(&l:filetype)
    return
  endif
  " Check the first line before copying a potentially large scan payload.
  let prefix = ''
  let last = min([64, line('$')])
  for n in range(1, last)
    " getline() represents an embedded NUL as NL. Keep its byte width
    " without letting it end a line comment or separate STIL tokens.
    let part = strpart(getline(n), 0, 8192 - strlen(prefix))
    let prefix .= (stridx(part, "\n") < 0 ? part : tr(part, "\n", "\x01")) . "\n"
    if (n == 1 || n == last || strlen(prefix) >= 8192) && prefix =~# s:header
      setfiletype stil
      return
    endif
    if strlen(prefix) >= 8192
      break
    endif
  endfor
endfunction

augroup vim_stil_highlight
  autocmd!
  autocmd BufRead,BufNewFile *.[sS][tT][iI][lL],*.[sS][tT][iI][lL].[pP][aA][tT] if empty(&l:filetype) | setfiletype stil | endif
  autocmd BufRead *.[sS][pP][fF] call s:DetectSpf()
augroup END
