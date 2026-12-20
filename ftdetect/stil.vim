function! s:DetectSpf() abort
  if !empty(&l:filetype)
    return
  endif
  " A long scan payload can start just after the header.
  let prefix = ''
  for n in range(1, min([64, line('$')]))
    let prefix .= strpart(getline(n), 0, 8192 - strlen(prefix)) . "\n"
    if strlen(prefix) >= 8192
      break
    endif
  endfor
  let gap = '\%(\_s\|//[^\n]*\n\|/\*\%([^*]\|\*\+[^*/]\)*\*\+/\)*'
  if prefix =~# '^' . gap . 'STIL\%(\_s\|/\)\@=' . gap . '[12]\.0' . gap . '[;{]'
    setfiletype stil
  endif
endfunction

augroup vim_stil_highlight
  autocmd!
  autocmd BufRead,BufNewFile *.[sS][tT][iI][lL],*.[sS][tT][iI][lL].[pP][aA][tT] setfiletype stil
  autocmd BufRead *.[sS][pP][fF] call s:DetectSpf()
augroup END
