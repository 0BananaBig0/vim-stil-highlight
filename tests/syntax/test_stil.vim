" Run from the plugin root with vim -Nu NONE -i NONE -n -es -S tests/syntax/test_stil.vim
set runtimepath=.,$VIMRUNTIME
filetype plugin on
syntax enable
highlight link stilData Special
set shiftwidth=3 noexpandtab

edit example.STIL
call assert_equal('stil', &filetype)
call assert_equal('// %s', &l:commentstring)
call assert_equal(3, &l:shiftwidth)
call assert_false(&l:expandtab)
setlocal filetype=unknown
call assert_equal(&g:commentstring, &l:commentstring)
call assert_equal(&g:comments, &l:comments)
edit example.v
call assert_notequal('stil', &filetype)

edit example.stil
call assert_equal('stil', &filetype)
call assert_equal('stil', get(b:, 'current_syntax', ''))

function! s:Check(line, token, group) abort
  let col = stridx(getline(a:line), a:token) + 1
  call assert_true(col > 0, 'Missing test token ' . a:token)
  let actual = synIDattr(synID(a:line, col, 1), 'name')
  call assert_equal('stil' . a:group, actual, a:line . ' ' . a:token)
endfunction

call setline(1, [
      \ 'STIL 1.0;',
      \ 'Signals { "In" Out; clk In { ScanClock; } }',
      \ "SignalGroups { pins = 'clk + \"data\"[7..0]'; }",
      \ "Timing { WaveformTable fast { Period '1.5e-9s';",
      \ "Waveforms { clk { 01 { '0ns' D/U; '2ns' L/V; } } } } }",
      \ 'Pattern run { W fast; again: V { pins=000011P1; clk=V; }',
      \ 'Call load { pins = \hLH \r2 F8',
      \ '  /* ; */ 0E; } } // TODO Pattern',
      \ 'Ann {* "this" //',
      \ '  V { pins=0; } *} Include "a//b.stil";',
      \ 'ScanStructures { ScanChain chain { ScanLength 4; } }',
      \ 'Procedures { send { Shift { V { si=#; en=%; } } } }',
      \ '/* Pattern',
      \ '   V */ pattern PatternSuffix',
      \ 'FreeRunningClock LeadingEdge TrailingEdge OffState Gated',
      \ 'FreeRunningClockStart FreeRunningClockStop ShiftMultiple',
      \ '"cycle 1": Vector { "data"=\l4 \w00LH; }',
      \ "'5ns' /* drive */ D/ // one",
      \ '  U; DefaultState Z;',
      \ "Spec { Category fast { delay = '1/200MHz'; } }",
      \ 'Loop 10 { Macro load; }',
      \ "'0ns' CompareZ/V; '1ns' CompareZWindow/H;",
      \ "'2ns' L /* note */ /V; '3ns' CompareOff // comment",
      \ '  /U;',
      \ ])
call s:Check(1, 'STIL', 'Block')
call s:Check(1, '1.0', 'Number')
call s:Check(2, 'In', 'String')
call s:Check(2, 'Out', 'Type')
call s:Check(3, 'clk', 'Name')
call s:Check(3, 'data', 'String')
call s:Check(3, '..', 'Operator')
call s:Check(4, 'Period', 'Property')
call s:Check(4, '1.5e-9s', 'Unit')
call s:Check(5, '0ns', 'Unit')
call s:Check(5, 'D/', 'Event')
call s:Check(5, 'U;', 'Event')
call s:Check(5, 'V;', 'Event')
call s:Check(6, 'again', 'Label')
call s:Check(6, 'V {', 'Statement')
call s:Check(6, '000011P1', 'Data')
call s:Check(6, 'V;', 'Data')
call assert_equal('Special', synIDattr(synIDtrans(hlID('stilData')), 'name'))
call s:Check(7, '\h', 'Flag')
call s:Check(7, '\r', 'Flag')
call s:Check(7, 'F8', 'Data')
call s:Check(8, '; */', 'BlockComment')
call s:Check(8, '0E', 'Data')
call s:Check(8, 'TODO', 'Todo')
call s:Check(8, 'Pattern', 'LineComment')
call s:Check(9, 'this', 'Annotation')
call s:Check(10, 'pins', 'Annotation')
call s:Check(10, 'Include', 'Include')
call s:Check(10, '//', 'String')
call s:Check(11, 'ScanLength', 'Property')
call s:Check(12, '#', 'Substitution')
call s:Check(12, '%', 'Substitution')
call s:Check(14, 'V', 'BlockComment')
call s:Check(14, 'pattern', 'Name')
call s:Check(14, 'PatternSuffix', 'Name')
call s:Check(17, 'cycle', 'Label')
call s:Check(17, 'data', 'String')
call s:Check(17, '\l4', 'Flag')
call s:Check(17, '00LH', 'Data')
call s:Check(18, 'drive', 'BlockComment')
call s:Check(18, 'D/', 'Event')
call s:Check(18, 'one', 'LineComment')
call s:Check(19, 'U;', 'Event')
call s:Check(19, 'Z;', 'Event')
call s:Check(20, '200MHz', 'Unit')
call s:Check(21, 'Loop', 'Repeat')

" Default 2023 even with a 1.0 header. Reload the same buffer in both modes.
call s:Check(2, 'ScanClock', 'Property')
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Check(2, 'ScanClock', g:stil_version == 1999 ? 'Name' : 'Property')
  for keyword in split(getline(15))
    call s:Check(15, keyword, g:stil_version == 1999 ? 'Name' : 'Property')
  endfor
  for keyword in split(getline(16))
    call s:Check(16, keyword, g:stil_version == 1999 ? 'Name' : 'Statement')
  endfor
  call s:Check(12, 'Shift', 'Statement')
  call s:Check(22, 'CompareZ/', g:stil_version == 1999 ? 'Event' : 'Name')
  call s:Check(22, 'CompareZWindow', g:stil_version == 1999 ? 'Event' : 'Name')
  if g:stil_version == 1999
    call s:Check(22, 'V;', 'Event')
    call s:Check(22, 'H;', 'Event')
  endif
  call s:Check(23, 'note', 'BlockComment')
  call s:Check(23, 'V;', 'Event')
  call s:Check(23, 'CompareOff', 'Event')
  call s:Check(23, 'comment', 'LineComment')
  call s:Check(24, 'U;', 'Event')
endfor

call append('$', repeat(['V { pins=01HX; }'], 100000))
call s:Check(line('$'), '01HX', 'Data')

if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
qa!
