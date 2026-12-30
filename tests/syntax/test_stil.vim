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
edit example.pat
call assert_notequal('stil', &filetype)
for suffix in ['stil.pat', 'STIL.PAT', 'STIL.pat']
  execute 'edit example.' . suffix
  call assert_equal('stil', &filetype, suffix)
endfor

" SPF is shared with unrelated formats. Detect only a leading STIL declaration.
for [suffix, lines, expected] in [
      \ ['spf', ['STIL 1.0;'], 'stil'],
      \ ['SPF', ['// generated', ' /* first', '  */ STIL /* edition */ 2.0 {'], 'stil'],
      \ ['sPf', ['// STIL 1.0;', 'other', 'STIL 1.0;'], ''],
      \ ['spf', ['/* STIL 1.0; */', 'STIL 1.0invalid'], ''],
      \ ['spf', ['stil 1.0;'], ''],
      \ ['spf', ['STIL1.0;'], ''],
      \ ['spf', [repeat(' ', 8192) . 'STIL 1.0;'], ''],
      \ ['spf', repeat(['// header'], 65) + ['STIL 1.0;'], '']]
  enew!
  call setline(1, lines)
  execute 'doautocmd BufRead example.' . suffix
  call assert_equal(expected, &l:filetype, lines[0])
  call assert_equal(expected, &l:syntax, lines[0])
endfor

" Reloading file detection must work even with line continuation disabled.
let saved_cpo = &cpoptions
set cpoptions+=C
source ftdetect/stil.vim
call assert_true(&cpoptions =~# 'C')
let &cpoptions = saved_cpo

" Replaying detection must preserve a filetype chosen in an earlier event.
for event in ['BufRead', 'BufNewFile']
  for suffix in ['StIl', 'StIl.PaT', 'SpF']
    enew!
    setlocal filetype=text
    call setline(1, 'STIL 1.0;')
    execute 'doautocmd ' . event . ' example.' . suffix
    call assert_equal('text', &l:filetype, event . ' ' . suffix)
  endfor
endfor

" Clause 6 comments can occupy any gap in a clause 8 declaration.
" A backtracking engine must not need one stack frame per byte.
let saved_engine = &regexpengine
let saved_memory = &maxmempattern
set maxmempattern=256
for engine in [0, 1, 2]
  let &regexpengine = engine
  for [lines, expected] in [
        \ [[repeat(' ', 8183) . 'STIL 1.0;'], 'stil'],
        \ [[repeat(' ', 8184) . 'STIL 1.0;'], ''],
        \ [repeat(['// header'], 63) + ['STIL 2.0;'], 'stil'],
        \ [repeat(['// header'], 64) + ['STIL 2.0;'], ''],
        \ [['/*' . repeat('x', 8170) . '*/STIL 1.0;'], 'stil'],
        \ [['STIL' . repeat('/**/', 2045) . '2.0;'], 'stil'],
        \ [['STIL 1.0/*' . repeat('a*', 4075) . '/{ Design 2005; }'], 'stil'],
        \ [['/* first', '// still a comment', '*/STIL// version', '2.0/* end */;'], 'stil'],
        \ [['/* STIL 1.0; */ other /**/ STIL 2.0;'], ''],
        \ [['/* open' . repeat('*', 8170) . ' STIL 1.0;'], ''],
        \ [['STIL 1.0/* ; */'], ''],
        \ [['// comment', 'other', '// continuation', 'STIL 1.0;'], ''],
        \ [["// ignored\nSTIL 1.0;"], ''],
        \ [["// ignored\nother", 'STIL 2.0;'], 'stil'],
        \ [["STIL\n1.0;"], ''],
        \ [["STIL 2.0\n;"], ''],
        \ [["/* note\ntext */STIL 2.0;"], 'stil'],
        \ [["STIL 1.0;\n"], 'stil'],
        \ [['STIL 2.0;'] + repeat(['V { pin=LH; }'], 64), 'stil']]
    enew!
    call setline(1, lines)
    doautocmd vim_stil_highlight BufRead example.sPf
    let context = string([engine, len(lines), lines[0][:20]])
    call assert_equal(expected, &l:filetype, context)
    call assert_equal(expected, &l:syntax, context)
  endfor
endfor
let &regexpengine = saved_engine
let &maxmempattern = saved_memory

edit! example.stil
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

" Each example starts after the previous one and can span multiple lines.
function! s:Example(lines, checks) abort
  let first = line('$') + 1
  call append('$', a:lines)
  for [offset, token, group] in a:checks
    call s:Check(first + offset, token, group)
  endfor
endfunction

call s:Example(['Signals { "trail\" In; data Out; }', 'Pattern run { V { data=H; } }'],
      \ [[0, 'In;', 'Type'], [1, 'Pattern', 'Block']])
call s:Example(['again /* gap */ : Stop;', '"cycle', 'two" // note', ': V { }'],
      \ [[0, 'again', 'Label'], [0, 'gap', 'BlockComment'], [1, 'cycle', 'Label'],
      \  [2, 'two', 'Label'], [2, 'note', 'LineComment']])
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['STIL 1.0 { Design 2005; }', 'ScanCellType tap { CellIn SI; CellOut ! QN; }',
        \ 'IddqTestPoint; IDDQTestPoint;', 'Signals { Design In; }'],
        \ [[0, 'Design', 'Property'], [1, 'ScanCellType', 'Block'], [1, 'CellIn', 'Property'],
        \  [1, 'CellOut', 'Property'], [2, 'Iddq', 'Statement'], [2, 'IDDQ', 'Statement'],
        \  [3, 'Design', 'Name']])
endfor
call s:Example(['Ann {* TESSENT_PRAGMA bit_annotation reg -type read -var_bits {0} *}',
      \ 'Ann {* variable -type *} TESSENT_PRAGMA'],
      \ [[0, 'TESSENT_PRAGMA', 'Pragma'], [0, 'bit_annotation', 'PragmaKind'],
      \  [0, '-type', 'PragmaOption'], [0, 'reg', 'Annotation'],
      \  [1, 'variable', 'Annotation'], [1, 'TESSENT_PRAGMA', 'Name']])

call s:Example(["Period 'max(one, two) >= 2ns ? min(ts.Typ, x) : y';",
      \ "Period 'a == b != c <= d = 2ns';", "SignalGroups { sum = 'min + max'; }"],
      \ [[0, 'max', 'Function'], [0, 'min', 'Function'], [0, 'Typ', 'Property'],
      \  [0, '= 2ns', 'Operator'], [0, '?', 'Operator'], [0, ':', 'Operator'],
      \  [1, '==', 'Operator'], [1, '= c', 'Operator'], [1, '= d', 'Operator'],
      \  [1, '= 2ns', 'Operator'], [2, 'min', 'Name']])
call s:Example(['SignalGroups /*pins*/ domain {',
      \ '  alias = single_pin; bus = "chip"[7..0];',
      \ "  lane = 'io[1]' { ScanIn 7; Base Hex LH; }",
      \ '  last = pin; }', 'PatternBurst run { SignalGroups domain; }',
      \ 'V { pins = single; }'],
      \ [[0, 'SignalGroups', 'Block'], [1, 'single_pin', 'Name'], [1, 'chip', 'String'],
      \  [1, '7', 'Number'], [1, '..', 'Operator'], [2, 'ScanIn', 'Property'],
      \  [2, 'LH', 'WaveformChar'], [3, 'pin', 'Name'], [5, 'single', 'Data']])

call s:Example(['Waveforms /*pin table*/ {', " clk { 0P { '0ns' D/U; } N1 { '1ns' U/D; } }",
      \ ' pins { 01N { D/U/N; } LHXT { L/H/X/T; } }',
      \ ' "clock" "shape" { C { ForceUp; ForceDown; } V { V; } W { Z; } }',
      \ " bus { InheritWaveform t.bus; 01 /*wf*/ { '5ns' \\r5 pulse[#]; } }",
      \ '}', "SubWaveforms { pulse: Duration '1ns' { D/U[0]; } }",
      \ 'C { clk=V; }'],
      \ [[1, '0P', 'WaveformChar'], [1, 'N1', 'WaveformChar'], [2, '01N', 'WaveformChar'],
      \  [2, 'LHXT', 'WaveformChar'], [2, 'D/', 'Event'], [2, 'X/', 'Event'],
      \  [3, 'C {', 'WaveformChar'], [3, 'V {', 'WaveformChar'], [3, 'V;', 'Event'],
      \  [3, 'W {', 'WaveformChar'], [4, 'InheritWaveform', 'Property'], [4, 't.bus', 'Name'],
      \  [4, '01', 'WaveformChar'], [4, '\r5', 'Flag'], [4, '#', 'Substitution'],
      \  [6, 'pulse', 'Label'], [6, 'Duration', 'Property'], [6, 'U[', 'Event'],
      \  [7, 'C', 'Statement'], [7, 'V', 'Data']])

call s:Example(['V { control=1; @30 control=U; @200 { A1=U; A2=D; } result=V; }',
      \ 'Vector /* gap */ { data { 01; XH; V; 10H; \r4 X; } }',
      \ 'Call load { @25 "data"=V; pins { 00; H; } }',
      \ "Macro \"capture\" { @5 'sig+bus' = DU; pins { 1; X; } }",
      \ 'Condition { data { 01; 11; } }', 'C { clk=1; } Stop;'],
      \ [[0, '1;', 'Data'], [0, '30', 'Number'], [0, 'U;', 'Event'], [0, 'D;', 'Event'],
      \  [0, 'V;', 'Data'], [1, '01', 'Data'], [1, 'XH', 'Data'], [1, 'V;', 'Data'],
      \  [1, '10H', 'Data'], [1, '\r4', 'Flag'], [2, 'V;', 'Event'], [2, '00', 'Data'],
      \  [3, 'DU', 'Event'], [3, 'X;', 'Data'], [4, '11', 'Data'], [5, 'Stop', 'Statement']])

call s:Example(['Signals { ScanCellType In; CellOut Out; }',
      \ "SignalGroups { pair = 'CellIn + CellOut'; }",
      \ 'V { Ann {* note *} pin=1; }',
      \ "Spec { Category fast { t = '1ns'; } }",
      \ 'Waveforms { clk { 01 { InheritWaveform fst.clk.V; } } }'],
      \ [[0, 'ScanCellType', 'Name'], [0, 'Out;', 'Type'], [1, 'CellIn', 'Name'],
      \  [2, 'Ann', 'Statement'], [2, '1', 'Data'], [3, '=', 'Operator'],
      \  [4, 'V;', 'WaveformChar']])

call s:Example(['Call "scan"."load" { scan=01X; }', 'Macro hier.load { scan=V; }',
      \ 'Waveforms { clk { InheritWaveform fast.a; 01 { InheritWaveform V; }',
      \ " LH { InheritWaveform fst.clk.H /* gap */; DATA: '0ns' L/H; } } }",
      \ 'Signals { pins In { Base Hex /* gap */ 01; } }'],
      \ [[0, '01X', 'Data'], [1, 'V;', 'Data'], [2, 'a;', 'Name'],
      \  [2, 'V;', 'WaveformChar'], [3, 'H /*', 'WaveformChar'],
      \  [3, 'DATA', 'Label'], [4, '01', 'WaveformChar']])
call s:Example(['Call top /* target */ .load { scan=01; }',
      \ '"a//b" /* label */ .next: V { pins=01; }'],
      \ [[0, 'target', 'BlockComment'], [0, '01', 'Data'],
      \  [1, '//b', 'Label'], [1, 'label', 'BlockComment'], [1, 'next', 'Label']])

for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  " Non-cyclized data in 1999 Figure 25 and 2023 Table 16 separates @ and time.
  call s:Example(['V { pins=XX; @ 0', '  { DIR=U; A0=?; } @ 306 { busBEN=A; }',
        \ '  @ /* time */ 330 "port;1"=D; @ // offset', '  464 /* { */ { bus[1..0]=HL; }',
        \ '  @ 488 clk=U; next=V; multi { 01; LH; } } Stop;'],
        \ [[0, 'XX', 'Data'], [0, '@', 'Operator'], [0, '0', 'Number'],
        \  [1, 'DIR', 'Name'], [1, 'U;', 'Event'], [1, '?', 'Event'],
        \  [1, '306', 'Number'], [1, 'busBEN', 'Name'], [1, 'A;', 'Event'],
        \  [2, 'time', 'BlockComment'], [2, 'port', 'String'], [2, 'D;', 'Event'],
        \  [2, 'offset', 'LineComment'], [3, '464', 'Number'], [3, '..', 'Operator'],
        \  [3, 'HL', 'Event'], [4, 'U;', 'Event'], [4, 'V;', 'Data'],
        \  [4, 'LH', 'Data'], [4, 'Stop', 'Statement']])
  call s:Example(['V { @30 x[-1]=U; @40 { y[-2..0]=DUH; } }',
        \ 'ScanMasterClock clk[-3..-1]; ScanSlaveClock ck[-2];'],
        \ [[0, '-1', 'Operator'], [0, 'U;', 'Event'], [0, '-2', 'Operator'],
        \  [0, '..', 'Operator'], [0, 'DUH', 'Event'], [1, '-3', 'Operator'],
        \  [1, '-1', 'Operator'], [1, '-2', 'Operator']])
  " While typing, an unfinished event list must stop at the closing brace.
  call s:Example(['V { @30 clk=U } Stop;', 'V { @40 { clk=D } pins=01; }'],
        \ [[0, 'U', 'Event'], [0, 'Stop', 'Statement'], [1, 'D', 'Event'], [1, '01', 'Data']])
  call s:Example(['SignalGroups "io" /* join */ . "pins" { pair=bus[1..0]; }',
        \ 'PatternBurst burst { SignalGroups "io"."pins"; }'],
        \ [[0, '. "', 'Delimiter'], [0, 'join', 'BlockComment'], [0, '..', 'Operator'],
        \  [1, '."', 'Delimiter']])
  " IEEE 1450 clauses 20 and 22.12 use ScanChain in different roles.
  call s:Example(['ScanStructures { ScanChain chain { ScanLength 1; } }',
        \ 'Pattern run { ScanChain /* active */ "chip".chain', '  ; }'],
        \ [[0, 'ScanChain', 'Block'], [1, 'ScanChain', 'Statement'],
        \  [1, 'active', 'BlockComment'], [1, 'chip', 'String']])
  call s:Example(['STIL 1.0 { Design /* extension */ 2005; }',
        \ "Period 'a. /* slow */ Max + b .", " Typ + c.Meas';"],
        \ [[0, 'Design', 'Property'], [1, 'slow', 'BlockComment'], [1, 'Max', 'Property'],
        \  [2, 'Typ', 'Property'], [2, 'Meas', 'Property']])

  " The characters immediately after \h or \d define a local mapping.
  call s:Example(['Signals { bus Out { Base Hex L /* gap */ h', ' X T; Alignment MSB; } }',
        \ 'V { bus=\hLH AF; other=\d01 75; raw=\wLH; }',
        \ 'Call load { bus=\h AF; other=\d 75; }'],
        \ [[0, 'L ', 'WaveformChar'], [0, 'gap', 'BlockComment'], [0, 'h', 'WaveformChar'],
        \  [1, 'X', 'WaveformChar'], [1, 'T', 'WaveformChar'], [1, 'MSB', 'Constant'],
        \  [2, '\h', 'Flag'], [2, 'LH', 'WaveformChar'], [2, 'AF', 'Data'],
        \  [2, '01', 'WaveformChar'], [2, '75', 'Data'], [2, 'LH;', 'Data'],
        \  [3, 'AF', 'Data'], [3, '75', 'Data']])
  call s:Example(["Waveforms { bus { Ann { '0ns' D/U/Z; } Ann {* note *} } }"],
        \ [[0, "Ann { '", 'WaveformChar'], [0, 'Ann {*', 'Statement']])
  call s:Example(['ScanCellType ff { Ann {* pins *} CellIn SI; CellOut Q; }',
        \ 'V { @10 { Ann {* timing *} clk=U; } }',
        \ 'V { bus { 01; Ann {* TESSENT_PRAGMA pattern_set test *} LH; Ann; } b=0; }',
        \ 'Stop;'],
        \ [[0, 'Ann', 'Statement'], [0, 'CellOut', 'Property'], [1, 'Ann', 'Statement'],
        \  [1, 'U;', 'Event'], [2, 'Ann {', 'Statement'], [2, 'TESSENT_PRAGMA', 'Pragma'],
        \  [2, 'LH;', 'Data'], [2, 'Ann;', 'Data'], [2, '0;', 'Data'], [3, 'Stop', 'Statement']])
endfor

for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  " A subwaveform reference may consist entirely of event letters.
  call s:Example(["SubWaveforms { DATA: Duration '1ns' { D/U[0]; }",
        \ "  CellIn: Duration '1ns' { L/H; } }",
        \ "Waveforms { pins { 01 { '0ns' DATA[2]; '2ns' \\r2 DATA[#];",
        \ "  '3ns' D/U; '4ns' ForceDown/ForceUp; } } }",
        \ 'V { @5 bus=DU; }'],
        \ [[0, 'DATA', 'Label'], [1, 'CellIn', 'Label'], [1, 'Duration', 'Property'],
        \  [2, 'DATA[2]', 'Name'], [2, '\r2', 'Flag'], [2, 'DATA[#]', 'Name'], [2, '#', 'Substitution'],
        \  [3, 'D/', 'Event'], [3, 'U;', 'Event'], [3, 'ForceDown', 'Event'],
        \  [3, 'ForceUp', 'Event'], [4, 'DU', 'Event']])
  call s:Example(["Waveforms { bus { InheritWaveform /* symbols */ { '0ns' D/U; }",
        \ "  01 { '2ns' D/U; } } } Stop;"],
        \ [[0, 'InheritWaveform', 'WaveformChar'], [0, '0ns', 'Unit'],
        \  [1, '01', 'WaveformChar'], [1, 'U;', 'Event'], [1, 'Stop', 'Statement']])
  call s:Example(['Ann {* TESSENT_PRAGMA bit_annotation test',
        \ '-type read -pin TDO -var_bits {0} *}', 'Ann {* note', '-type read *}'],
        \ [[1, '-type', 'PragmaOption'], [1, '-pin', 'PragmaOption'],
        \  [3, '-type', 'Annotation']])
  call s:Example(['Ann {* TESSENT_PRAGMA annotation "first',
        \ '-type more" -type read *}', 'Ann {* TESSENT_PRAGMA variable "open *} Stop;'],
        \ [[1, '-type more', 'Annotation'], [1, '-type read', 'PragmaOption'],
        \  [2, 'Stop', 'Statement']])
  call s:Example(['V { @5 bus=U /* gap */ DU; @6 { bus=DU // gap',
        \ '  HL; } }', "Waveforms { pins { 01 { '1ns' /* gap */ DATA[0]; } } }"],
        \ [[0, 'DU;', 'Event'], [1, 'HL;', 'Event'], [2, 'DATA', 'Name']])
  call s:Example(['UserFunctions abs_min;', "Period 'abs_min /* gap */ (5ns, delay.Typ)';",
        \ 'Signals { bus[7..0] Out; }', "SignalGroups { hi = 'bus[7..4]'; }",
        \ 'V { bus[3..0]=0010; }'],
        \ [[0, 'abs_min', 'Name'], [1, 'abs_min', 'Function'], [1, 'gap', 'BlockComment'],
        \  [1, ',', 'Delimiter'], [1, '.Typ', 'Delimiter'], [1, 'Typ', 'Property'],
        \  [2, '[', 'Delimiter'], [2, '..', 'Operator'], [3, ']', 'Delimiter'],
        \  [4, '[', 'Delimiter'], [4, '0010', 'Data']])
  " Clause 12 uses the general name grammar, including quoted segments.
  call s:Example(['UserFunctions "rate+delay" lib.adjust;',
        \ 'Period ''"rate+delay"(lib.adjust(2ns), rise.Typ)'';',
        \ 'Period ''"chip//1" /* join */ . "delay/*x*/" // args',
        \ '  (5ns, "limit")'';',
        \ 'Period ''"plain" + ref.Typ + max(1ns, 2ns)'';',
        \ 'Period ''"line', 'break".adjust(3ns)'';'],
        \ [[0, 'rate+', 'String'], [0, 'lib', 'Name'], [1, 'rate+', 'Function'],
        \  [1, 'lib', 'Function'], [1, '.adjust', 'Delimiter'], [1, 'adjust', 'Function'],
        \  [1, 'Typ', 'Property'], [2, '//1', 'Function'], [2, 'join', 'BlockComment'],
        \  [2, '/*x', 'Function'], [2, 'args', 'LineComment'], [3, '5ns', 'Unit'],
        \  [3, 'limit', 'String'], [4, 'plain', 'String'], [4, 'ref', 'Name'],
        \  [4, 'Typ', 'Property'], [4, 'max', 'Function'], [5, 'line', 'Function'],
        \  [6, 'break', 'Function'], [6, 'adjust', 'Function'], [6, '3ns', 'Unit']])
  " Tessent Shell STIL_CHAIN_CELLS and STIL_CHANNEL_CELLS.
  call s:Example(['ScanStructures {', ' ScanChain chain1 { ScanLength 100; ScanInversion 0;',
        \ ' ScanIn "sci"; ScanOut "sco"; }', ' ScanChain channel { ScanLength 2;',
        \ ' ScanCells cell1 cell2; ScanIn IddqTestPoint; ScanOut so; }', '}'],
        \ [[1, 'ScanChain', 'Block'], [1, '100', 'Number'], [1, 'ScanInversion', 'Property'],
        \  [2, 'sci', 'String'], [2, 'sco', 'String'], [3, 'channel', 'Name'],
        \  [4, 'cell2', 'Name'], [4, 'Iddq', 'Name'], [4, 'ScanOut', 'Property']])
  call s:Example(['ScanCells ! chip.ff "scan;out" ! ; ScanIn si;',
        \ 'ScanCells /* list */ { "a}" CTSIQ; Ann {* note *} "b"; } ScanOut so;',
        \ 'ScanCellType tap { CellIn si[2]; CellOut ! q[1]; }'],
        \ [[0, 'ScanCells', 'Property'], [0, '!', 'Operator'], [0, 'chip', 'Name'],
        \  [0, '.ff', 'Delimiter'], [0, 'scan;', 'String'], [0, 'ScanIn', 'Property'],
        \  [1, 'list', 'BlockComment'], [1, 'a}', 'String'], [1, 'CTSIQ', 'Name'],
        \  [1, 'Ann', 'Statement'], [1, 'note', 'Annotation'], [1, 'ScanOut', 'Property'],
        \  [2, '2', 'Number'], [2, '1', 'Number'], [2, '!', 'Operator']])
endfor

" User word-motion settings must not change STIL token boundaries.
let s:saved_isk = &l:iskeyword
setlocal iskeyword+=.,-,+,:,91,93
let s:custom_isk = &l:iskeyword
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call assert_equal(s:custom_isk, &l:iskeyword)
  call s:Example(["Period 'one-two+delay.Typ+1.5ns';",
        \ 'again: V { pins[3..0]=01LH; }', 'Call top.load { si=01; }'],
        \ [[0, 'one', 'Name'], [0, 'two', 'Name'], [0, 'Typ', 'Property'], [0, '1.5ns', 'Unit'],
        \  [1, 'again', 'Label'], [1, 'pins', 'Name'], [1, '3', 'Number'], [1, '01LH', 'Data'],
        \  [2, 'top', 'Name'], [2, '01', 'Data']])
  " Tessent IJTAG retargeted variables and consecutive wrapped annotations.
  call s:Example(['ANN {* Pattern:0 Vector:124 TesterCycle:243 *}',
        \ 'Ann {* TESSENT_PRAGMA variable dut.status -type read -var_bits {4:0}',
        \ ' -var_length 5 -pin ijtag_so -relative_cycles {8 10 7 12:11} *}',
        \ 'Ann /* gap */ {* plain *} ANN {* -type *} V { ANN=LH; }'],
        \ [[0, 'ANN', 'Statement'], [0, 'TesterCycle', 'Annotation'],
        \  [1, 'variable', 'PragmaKind'], [1, '-type', 'PragmaOption'],
        \  [2, '-relative_cycles', 'PragmaOption'], [2, '12:11', 'Annotation'],
        \  [3, 'gap', 'BlockComment'], [3, 'plain', 'Annotation'], [3, '-type', 'Annotation'],
        \  [3, 'ANN=', 'Name'], [3, 'LH', 'Data']])
  for [kind, args] in [
        \ ['annotation', 'reg -type read'], ['bit_annotation', 'reg -type write'],
        \ ['variable', 'status -type read'], ['bit_variable', 'status -type read'],
        \ ['pattern_set', 'run_test'], ['vector_set', 'load'], ['icl_checksum', '1234'],
        \ ['boundary_scan', 'reg -begin'], ['boundary_scan_bit', '-relative_cycles 0 -top_port io_0'],
        \ ['ssn_mapping', '-datapath_id 1 -cycle_mod 0 -design_port "out[3]"'],
        \ ['procedure', 'power_cycle_sequence'], ['simulation_only', 'begin']]
    call s:Example(['Ann {* TESSENT_PRAGMA ' . kind . ' ' . args . ' *}',
          \ 'Ann {* ' . kind . ' *}', 'Signals { ' . kind . ' In; }'],
          \ [[0, kind, 'PragmaKind'], [1, kind, 'Annotation'], [2, kind, 'Name']])
  endfor
endfor
let &l:iskeyword = s:saved_isk
setlocal syntax=stil

" Clause 21 requires a count for repeat and length flags.
call s:Example(['Call load { si=\l8 \r4 01 /* ; } */ #%; } Stop;',
      \ 'V { bus=01LH } Stop;', 'V { bus=\r X \l Y; }'],
      \ [[0, '\l8', 'Flag'], [0, '\r4', 'Flag'], [0, '01', 'Data'],
      \  [0, '/*', 'BlockComment'], [0, '#', 'Substitution'], [0, '%', 'Substitution'],
      \  [0, '; } Stop', 'Operator'], [0, 'Stop', 'Statement'],
      \  [1, '}', 'Delimiter'], [1, 'Stop', 'Statement']])
for flag in ['\r', '\l']
  let col = stridx(getline('$'), flag) + 1
  call assert_true(col > 0)
  call assert_notequal('stilFlag', synIDattr(synID(line('$'), col, 1), 'name'), flag)
endfor

for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  " Check the last digit of each count as well as the following data.
  call s:Example(['Call load { si=\l246 \r123 01; }'],
        \ [[0, '\l246', 'Flag'], [0, '6 ', 'Flag'], [0, '\r123', 'Flag'],
        \  [0, '3 ', 'Flag'], [0, '01', 'Data']])
  call s:Example(['Signals /* ports */ { ScanCellType In { ScanIn 246; }',
        \ '  IddqTestPoint Out; Ann {* pins *} "a;}"[2..0] InOut; }',
        \ 'MacroDefs { ScanCellType { Ann {* setup *} V { si=01; } } }',
        \ 'Procedures { ScanCellType { Shift { V { si=#; } } } }',
        \ 'IddqTestPoint: V { si=0; } IddqTestPoint /* test */ ;',
        \ 'ScanCellType /* type */ ff { Ann {* record *} CellIn SI; CellOut Q; }'],
        \ [[0, 'ScanCellType', 'Name'], [0, 'In {', 'Type'], [0, 'ScanIn', 'Property'],
        \  [1, 'IddqTestPoint', 'Name'], [1, 'Ann', 'Statement'], [1, 'a;}', 'String'],
        \  [1, '2', 'Number'], [1, '..', 'Operator'], [1, 'InOut', 'Type'],
        \  [2, 'ScanCellType', 'Name'], [2, '01', 'Data'], [3, 'Shift', 'Statement'],
        \  [3, '#', 'Substitution'], [4, 'IddqTestPoint:', 'Label'],
        \  [4, 'IddqTestPoint /*', 'Statement'], [5, 'ScanCellType', 'Block'],
        \  [5, 'CellIn', 'Property'], [5, 'CellOut', 'Property']])
  call s:Example(['Pattern ScanCellType { CellOut: W tbl; V { a=01; } }',
        \ 'Procedures { ScanCellType { CellIn /* label */ : V { si=#; } } }',
        \ 'MacroDefs { ScanCellType { CellOut.part: V { so=%; } } }',
        \ 'ScanCellType ff { CellOut /* invert */ ! "Q"; }'],
        \ [[0, 'ScanCellType', 'Name'], [0, 'CellOut', 'Label'], [0, '01', 'Data'],
        \  [1, 'CellIn', 'Label'], [1, '#', 'Substitution'], [2, 'CellOut', 'Label'],
        \  [2, '%', 'Substitution'], [3, 'ScanCellType', 'Block'], [3, 'CellOut', 'Property']])
  " The 1999 statement example has a space, the reserved-word table does not.
  let iddq_role = g:stil_version == 1999 ? 'Statement' : 'Name'
  call s:Example(['IDDQ TestPoint;', 'IDDQ /* gap */ TestPoint;',
        \ 'IDDQTestPoint; IddqTestPoint;', 'Signals { IDDQ In; TestPoint Out; }'],
        \ [[0, 'IDDQ', iddq_role], [0, 'TestPoint', iddq_role],
        \  [1, 'TestPoint', iddq_role], [1, 'gap', 'BlockComment'],
        \  [2, 'IDDQTestPoint', 'Statement'], [2, 'IddqTestPoint', 'Statement'],
        \  [3, 'IDDQ', 'Name'], [3, 'TestPoint', 'Name']])
  call s:Example(['W IddqTestPoint;', 'Goto /* label */', '  IddqTestPoint;',
        \ 'Start IddqTestPoint;', 'Stop IddqTestPoint;', 'ScanIn IddqTestPoint;',
        \ 'Timing IddqTestPoint;', 'ScanChain IddqTestPoint;', 'W top.IddqTestPoint;',
        \ '/* test */ IddqTestPoint;'],
        \ [[0, 'Iddq', 'Name'], [2, 'Iddq', 'Name'], [3, 'Iddq', 'Name'],
        \  [4, 'Iddq', 'Name'], [5, 'Iddq', 'Name'], [6, 'Iddq', 'Name'],
        \  [7, 'Iddq', 'Name'], [8, 'Iddq', 'Name'], [9, 'Iddq', 'Statement']])
  call s:Example(['ScanOut', ' IddqTestPoint;', 'Timing /* domain */', ' IddqTestPoint;',
        \ 'W top.', ' IddqTestPoint;', '/* tester', '  note', ' */ IddqTestPoint;'],
        \ [[1, 'Iddq', 'Name'], [3, 'Iddq', 'Name'], [5, 'Iddq', 'Name'], [8, 'Iddq', 'Statement']])
  call s:Example(['PatternBurst b { PatList { test { Start first; } IddqTestPoint; } }',
        \ 'ScanMasterClock clk1 /* pin */ IddqTestPoint; ScanSlaveClock clk[2..0];',
        \ 'UserFunctions abs_min IddqTestPoint;', 'WaveformTable all.IddqTestPoint;'],
        \ [[0, 'Start', 'Statement'], [0, 'Iddq', 'Name'], [1, 'pin', 'BlockComment'],
        \  [1, 'Iddq', 'Name'], [1, '2', 'Number'], [1, '..', 'Operator'],
        \  [2, 'Iddq', 'Name'], [3, 'Iddq', 'Name']])
  " Clause 10 permits includes wherever a statement may occur.
  call s:Example(['Signals { Include "pins;1.stil" IfNeed Signals; pin In; }',
        \ 'PatList { Include /* path */ "list.stil"; test; }',
        \ 'SignalGroups { Include "g.stil" IfNeed SignalGroups; alias = pin; }',
        \ 'V { Include "data.stil" IfNeed Pattern; x=Include; }',
        \ 'Waveforms { pin { Include "map.stil"; Include { D/U; } } }'],
        \ [[0, 'Include', 'Include'], [0, 'pins;', 'String'], [0, 'IfNeed', 'Include'],
        \  [0, 'Signals;', 'Block'], [0, 'In;', 'Type'], [1, 'Include', 'Include'],
        \  [1, 'path', 'BlockComment'], [1, 'test', 'Name'], [2, 'Include', 'Include'],
        \  [2, 'SignalGroups;', 'Block'], [2, 'alias', 'Name'], [3, 'Pattern', 'Block'],
        \  [3, 'Include;', 'Data'], [4, 'Include "', 'Include'], [4, 'map', 'String'],
        \  [4, 'Include {', 'WaveformChar'], [4, 'D/', 'Event']])
endfor
call s:Example(['FreeRunningClockStart IddqTestPoint;', 'FreeRunningClockStop IddqTestPoint;'],
      \ [[0, 'Iddq', 'Name'], [1, 'Iddq', 'Name']])
call s:Example(['Include "pins.stil" IfNeed Signals;',
      \ 'Signals { clk In { FreeRunningClock { Period ''10ns''; Gated; } ScanClock; }',
      \ '  data Out { Base Hex LH; } } Pattern run { V { data=L; } }'],
      \ [[0, 'Signals', 'Block'], [1, 'Gated', 'Property'], [1, 'ScanClock', 'Property'],
      \  [2, 'Out', 'Type'], [2, 'LH', 'WaveformChar'], [2, 'Pattern', 'Block'], [2, 'L;', 'Data']])

for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['Timing { WaveformTable fast { } }',
        \ 'Pattern run { WaveformTable /* select */', '  "chip".fast; W fast; }',
        \ 'STIL 1.0 { Extension /* old */ Design P2000.5; TRC 2006; }',
        \ 'STIL 1.0 { DCLevels 2002; Design 2005; }',
        \ 'ANN {* Pattern:0 Vector:6 *} Stop;',
        \ 'Signals { ANN In; Design Out; TRC In; DCLevels Out; }',
        \ 'Waveforms { io { ANN { F; } } }'],
        \ [[0, 'WaveformTable', 'Block'], [1, 'WaveformTable', 'Statement'],
        \  [2, 'chip', 'String'], [2, 'fast', 'Name'], [3, 'Extension', 'Property'],
        \  [3, 'old', 'BlockComment'], [3, 'Design', 'Property'], [3, 'P2000', 'Revision'],
        \  [3, 'TRC', 'Property'], [4, 'DCLevels', 'Property'], [4, 'Design', 'Property'],
        \  [5, 'ANN', 'Statement'], [5, 'Pattern', 'Annotation'], [5, 'Stop', 'Statement'],
        \  [6, 'ANN', 'Name'], [6, 'Design', 'Name'], [6, 'TRC', 'Name'],
        \  [6, 'DCLevels', 'Name'], [7, 'ANN', 'WaveformChar']])

  call s:Example(['Signals { P2011 In; WFCMap Out; io InOut { WFCMap /* table */ {',
        \ '   0X->0; P[0|1] -> P; V -> LH; } ScanIn; } }',
        \ "SignalGroups { pins='io' { WFCMap 1X->1; WFCMap L -> LH; } }",
        \ 'Call load { io=\j ##; other=\m 01; }', 'V { x { \m 1; \j 0; } }'],
        \ [[0, 'P2011', 'Name'], [0, 'WFCMap Out', 'Name'], [0, 'WFCMap /', 'Property'],
        \  [1, '0X', 'WaveformChar'], [1, '->', 'Operator'], [1, '0;', 'WaveformChar'],
        \  [1, '|', 'Operator'], [1, 'P;', 'WaveformChar'], [1, 'V', 'WaveformChar'],
        \  [1, 'ScanIn', 'Property'], [2, 'WFCMap', 'Property'], [2, '1X', 'WaveformChar'],
        \  [2, 'LH', 'WaveformChar'], [3, '\j', 'Flag'], [3, '##', 'Substitution'],
        \  [3, '\m', 'Flag'], [3, '01', 'Data'], [4, '\m', 'Flag'], [4, '\j', 'Flag']])
  call s:Example(['Fixed /* hold */ { io=01; } F { out=X; }',
        \ 'Equivalent io \m pin; E clk /* gap */ \m inv; Stop;',
        \ 'SignalGroups { rc=clk { FreeRunning { Period ''1ns''; LeadingEdge ''0ns'';',
        \ '  TrailingEdge ''500ps''; OffState D; } } }',
        \ 'Signals { Fixed In; Equivalent Out; FreeRunning In; }',
        \ 'Waveforms { io { Fixed { F; } } } V { io=Fixed; }',
        \ 'Fixed: Call Fixed { io=H; } Goto Equivalent;',
        \ 'Procedures { Fixed { V { io=01; } } }'],
        \ [[0, 'Fixed', 'Statement'], [0, '01', 'Data'], [0, 'F {', 'Statement'],
        \  [0, 'X', 'Data'], [1, 'Equivalent', 'Statement'], [1, '\m', 'Flag'],
        \  [1, 'E clk', 'Statement'], [1, 'inv', 'Name'], [1, 'Stop', 'Statement'],
        \  [2, 'FreeRunning', 'Property'], [2, 'LeadingEdge', 'Property'],
        \  [3, 'TrailingEdge', 'Property'], [3, 'OffState', 'Property'], [3, 'D;', 'Event'],
        \  [4, 'Fixed', 'Name'], [4, 'Equivalent', 'Name'], [4, 'FreeRunning', 'Name'],
        \  [5, 'Fixed', 'WaveformChar'], [5, 'F;', 'Event'], [5, 'Fixed;', 'Data'],
        \  [6, 'Fixed:', 'Label'], [6, 'Fixed {', 'Name'], [6, 'Equivalent', 'Name'],
        \  [7, 'Fixed', 'Name'], [7, '01', 'Data']])

  call s:Example(['ScanStructures { ScanChainGroups grp { pair { first; second; } }',
        \ '  ScanChain first { ScanEnable ena & enb; ScanLength 1; }',
        \ '  ScanChainPartition "p" { } ObserveValue { sig=LH; } }',
        \ 'ActiveScanChains /* select */ pair first; Stop;',
        \ 'UserKeywords ActiveScanChains DontSimulate; DontSimulate ATPGDRC;',
        \ 'Signals { ScanEnable In; ActiveScanChains Out; ATPGDRC In; }',
        \ 'Goto ActiveScanChains; ObserveValue: V { sig=H; }'],
        \ [[0, 'ScanChainGroups', 'Block'], [0, 'pair', 'Name'], [0, 'first', 'Name'],
        \  [1, 'ScanEnable', 'Property'], [1, '&', 'Operator'], [1, 'ScanLength', 'Property'],
        \  [2, 'ScanChainPartition', 'Block'], [2, 'ObserveValue', 'Statement'], [2, 'LH', 'Data'],
        \  [3, 'ActiveScanChains', 'Statement'], [3, 'pair', 'Name'], [3, 'Stop', 'Statement'],
        \  [4, 'ActiveScanChains', 'Name'], [4, 'DontSimulate ATPG', 'Statement'],
        \  [4, 'ATPGDRC', 'Constant'], [5, 'ScanEnable', 'Name'], [5, 'ActiveScanChains', 'Name'],
        \  [5, 'ATPGDRC', 'Name'], [6, 'ActiveScanChains', 'Name'], [6, 'ObserveValue', 'Label']])
  for op in ['~', '|', '^']
    call s:Example(['ScanChain sc { ScanEnable en ' . op . ' test } Stop;'],
          \ [[0, op, 'Operator'], [0, 'Stop', 'Statement']])
  endfor
  for mode in ['SyncStart', 'Independent', 'LockStep']
    call s:Example(['PatternBurst run { ParallelPatList ' . mode . ' {',
          \ '  Extend; item { Extend; } } } Stop;'],
          \ [[0, 'ParallelPatList', 'Block'], [0, mode, 'Constant'], [1, 'Extend;', 'Name'],
          \  [1, 'Extend; }', 'Statement'], [1, 'Stop', 'Statement']])
  endfor
  call s:Example(['Variables { Integer "idx"; } LoopData { count := 3; }',
        \ 'Loop count { V { "idx" := 7; io=LH; } } MatchLoop tries { BreakPoint {} }',
        \ 'count: Stop; Goto Integer;'],
        \ [[0, 'Variables', 'Block'], [0, 'Integer', 'Type'], [0, 'idx', 'String'],
        \  [0, 'LoopData', 'Block'], [0, 'count', 'Name'], [0, ':=', 'Operator'], [0, '3', 'Number'],
        \  [1, 'count', 'Name'], [1, 'idx', 'String'], [1, '7', 'Number'], [1, 'LH', 'Data'],
        \  [1, 'tries', 'Name'], [2, 'count', 'Label'], [2, 'Integer', 'Name']])

  call s:Example(['UserKeywords ClockStructures; ClockStructures /* domain */ "scan" {',
        \ ' PLLStructures pll { PLLCycles 3; RefCycles 1; Latency 2; Clocks {',
        \ '  "ref" Reference; "src" PLL { Offstate 0; }',
        \ '  "out" Internal { OffState 0; PLLSource "src"; Cycle 0 AlwaysOn; } } }',
        \ ' ClockTiming t { SynchronizedClocks grp { Clock clk { Location "out";',
        \ '  Period ''2ns''; Waveform ''0ns'' ''1ns''; } MultiCyclePath 2 End { From clk; To clk; } } }',
        \ ' ClockController ctl { MinSysCycles 1; InstructionRegister ir { bit; } }',
        \ ' ClockConstraints cfg { ClockingProcedure pr { UnspecifiedClockValue 0; clk=01; } }',
        \ '} Stop; Goto Cycle; Location: V { Clock=H; }',
        \ 'ClockStructures { PLLStructures p { Clocks { "r" Reference; } } }',
        \ 'ScanCellType ff { CellIn Cycle; CellOut PLL; }'],
        \ [[0, 'ClockStructures;', 'Name'], [0, 'ClockStructures /', 'Block'], [0, 'scan', 'String'],
        \  [1, 'PLLStructures', 'Block'], [1, 'PLLCycles', 'Property'], [1, 'RefCycles', 'Property'],
        \  [1, 'Latency', 'Property'], [1, 'Clocks', 'Block'], [2, 'Reference', 'Constant'],
        \  [2, 'PLL', 'Constant'], [2, 'Offstate', 'Property'], [3, 'Internal', 'Constant'],
        \  [3, 'OffState', 'Property'], [3, 'PLLSource', 'Property'], [3, 'Cycle', 'Property'],
        \  [3, 'AlwaysOn', 'Constant'], [4, 'ClockTiming', 'Block'], [4, 'Synchronized', 'Block'],
        \  [4, 'Clock clk', 'Block'], [4, 'Location', 'Property'], [5, 'Period', 'Property'],
        \  [5, '2ns', 'Unit'], [5, 'Waveform', 'Property'], [5, 'MultiCyclePath', 'Block'],
        \  [5, 'End', 'Constant'], [5, 'From', 'Property'], [5, 'To', 'Property'],
        \  [6, 'ClockController', 'Block'], [6, 'MinSysCycles', 'Property'],
        \  [6, 'InstructionRegister', 'Block'], [7, 'ClockConstraints', 'Block'],
        \  [7, 'ClockingProcedure', 'Block'], [7, 'Unspecified', 'Property'], [7, '01', 'Data'],
        \  [8, 'Stop', 'Statement'], [8, 'Cycle', 'Name'], [8, 'Location', 'Label'],
        \  [8, 'Clock', 'Name'], [8, 'H;', 'Data'], [9, 'Reference', 'Constant'],
        \  [10, 'Cycle', 'Name'], [10, 'PLL', 'Name']])

  call s:Example(['Pattern ClockStructures { W tbl; V { pin=0; } }',
        \ 'Procedures /* defs */ chip.dom { Variables { V { pin=H; } }',
        \ '  ClockStructures { Shift { V { pin=#; } } } ObserveValue { W tbl; } }',
        \ 'MacroDefs { LoopData { Loop 3 { V { io=L; } } } Fixed { W tbl; } }',
        \ 'Pattern run { Fixed { io { 0; 1; } } }',
        \ 'PatternBurst b { Procedures chip.dom; MacroDefs mac; PatList { run; } }'],
        \ [[0, 'ClockStructures', 'Name'], [0, 'W', 'Statement'], [0, '0;', 'Data'],
        \  [1, 'Variables', 'Name'], [1, 'H;', 'Data'], [2, 'ClockStructures', 'Name'],
        \  [2, 'Shift', 'Statement'], [2, '#', 'Substitution'], [2, 'ObserveValue', 'Name'],
        \  [2, 'W', 'Statement'], [3, 'LoopData', 'Name'], [3, 'L;', 'Data'],
        \  [3, 'Fixed', 'Name'], [4, 'Fixed', 'Statement'], [4, '1;', 'Data'],
        \  [5, 'mac', 'Name'], [5, 'PatList', 'Block']])
endfor

call s:Example(['Procedures { Ann {* setup *} prepare { Fixed { ctrl=1; } } }',
      \ 'ClockStructures { Ann {* config *} PLLStructures pll { PLLCycles 2; } }',
      \ 'Signals { io In { FreeRunning { Period 10ns; } } }'],
      \ [[0, 'Ann', 'Statement'], [0, 'setup', 'Annotation'], [0, '1;', 'Data'],
      \  [1, 'Ann', 'Statement'], [1, 'PLLCycles', 'Property'], [2, '10ns', 'Unit']])

call s:Example(['Loop /* variable */ Fixed { V { p=01; } }',
      \ 'MatchLoop', ' ClockStructures { BreakPoint {} }',
      \ 'MatchLoop /* until */ Infinite { BreakPoint {} }'],
      \ [[0, 'Fixed', 'Name'], [0, 'V', 'Statement'], [0, 'p=', 'Name'],
      \  [2, 'ClockStructures', 'Name'], [2, 'BreakPoint', 'Statement'], [3, 'Infinite', 'Constant']])

call s:Example(['ClockStructures { ClockConstraints cfg { ClockingProcedure pr {',
      \ '  Cycle=H; Clock /* pin */ =L; PLL=X; UnspecifiedClockValue 0; } }',
      \ '  PLLStructures src { PLLCycles 2; } } Stop;'],
      \ [[0, 'ClockingProcedure', 'Block'], [1, 'Cycle', 'Name'], [1, 'Clock /', 'Name'],
      \  [1, 'PLL', 'Name'], [1, 'H;', 'Data'], [1, 'Unspecified', 'Property'],
      \  [2, 'PLLCycles', 'Property'], [2, 'Stop', 'Statement']])

call s:Example(['ScanChainGroups group { Fixed { c; } pair { ActiveScanChains; } }',
      \ 'ScanChainGroups { ClockStructures { a; b; } } ActiveScanChains pair;'],
      \ [[0, 'ScanChainGroups', 'Block'], [0, 'Fixed', 'Name'], [0, 'ActiveScanChains', 'Name'],
      \  [1, 'ClockStructures', 'Name'], [1, 'ActiveScanChains', 'Statement']])

" A vector sync point in a previous routine may hide the list opener.
for routine in ['Fixed', 'ClockStructures', 'Variables', 'ObserveValue', 'LoopData']
  call append('$', ['Procedures {', 'first {', 'V { pin=1; }', '// gap', '// gap', '}',
        \ routine . ' { W fast; V { p=0; } }', '}'])
  setlocal syntax=stil
  call s:Check(line('$') - 1, routine, 'Name')
  call s:Check(line('$') - 1, 'W', 'Statement')
  call s:Check(line('$') - 1, '0;', 'Data')
endfor

for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(["Spec { Category slow { Fixed { Min '1ns'; Typ '2ns'; Max '3ns'; } } }",
        \ "Spec /* domain */ lib.fast { Variable ObserveValue { Fixed = '5ns'; } }",
        \ 'Selector sel { ScanEnable Typ; ActiveScanChains Max; Equivalent Min; }',
        \ 'PatternExec { Selector /* selected */ lib.sel; Timing fast; }',
        \ 'Fixed { ctrl=H; }'],
        \ [[0, 'Category', 'Block'], [0, 'Fixed', 'Name'], [0, 'Min', 'Property'], [0, '1ns', 'Unit'],
        \  [1, 'Variable', 'Property'], [1, 'ObserveValue', 'Name'], [1, '5ns', 'Unit'],
        \  [2, 'ScanEnable', 'Name'], [2, 'Typ', 'Property'], [2, 'ActiveScanChains', 'Name'],
        \  [2, 'Max', 'Property'], [2, 'Equivalent', 'Name'], [2, 'Min', 'Property'],
        \  [3, 'Selector', 'Block'], [3, 'Timing', 'Block'], [4, 'Fixed', 'Statement'], [4, 'H;', 'Data']])
endfor

call s:Example(['PatternExec { Category IddqTestPoint; Selector Fixed; }'],
      \ [[0, 'IddqTestPoint', 'Name'], [0, 'Fixed', 'Name']])
for op in ['&', '~', '|', '^']
  call s:Example(['ScanChain sc { ScanEnable /* en */ lib.en ' . op . ' "test"',
        \ '  ScanLength 7; ScanOut so; }'],
        \ [[0, 'ScanEnable', 'Property'], [0, op, 'Operator'], [0, 'test', 'String'],
        \  [1, 'ScanLength', 'Property'], [1, 'ScanOut', 'Property']])
  call s:Example(['ScanChain sc { ScanEnable en[0] ' . op . ' IddqTestPoint[1]; ScanLength 2; }'],
        \ [[0, '0]', 'Number'], [0, op, 'Operator'], [0, 'IddqTestPoint', 'Name'],
        \  [0, '1]', 'Number'], [0, 'ScanLength', 'Property']])
endfor

call s:Example(['ScanChain sc { ScanEnable /* input */ ScanEnable & ScanEnable /* end */',
      \ '  ScanLength 3; }'],
      \ [[0, 'ScanEnable /', 'Property'], [0, 'ScanEnable &', 'Name'], [0, 'ScanEnable /* end', 'Name'],
      \  [1, 'ScanLength', 'Property']])

" Statements from clauses 10 and 13 in nested lists and extension bodies.
for [opening, closing] in [
      \ ['ScanChainGroups { pair {', '} }'],
      \ ['Variables {', 'Integer idx; }'],
      \ ['Spec { Category slow {', "delay = '1ns'; } }"],
      \ ['ClockStructures { ClockConstraints cfg { ClockingProcedure pr {', 'clk=H; } } }'],
      \ ['Signals { io In { WFCMap {', 'Ann->0; Include->1; } } }']]
  call s:Example([opening, 'Ann {* note *} ANN {* generated *}',
        \ 'Include "lib;2.stil" IfNeed Selector;', closing, 'Stop;'],
        \ [[1, 'Ann', 'Statement'], [1, 'note', 'Annotation'], [1, 'ANN', 'Statement'],
        \  [2, 'Include', 'Include'], [2, 'lib', 'String'], [2, 'IfNeed', 'Include'],
        \  [2, 'Selector', 'Block'], [4, 'Stop', 'Statement']])
endfor
call s:Example(['Signals { io In { WFCMap { Ann->0; Include->1; ANN->1; } } }'],
      \ [[0, 'Ann', 'WaveformChar'], [0, 'Include', 'WaveformChar'], [0, 'ANN', 'WaveformChar']])

for block in ['BistStructures', 'SeqCompressorStructures', 'SerializerStructures']
  call s:Example(['UserKeywords ' . block . ';', block . ' /* optional name */ { }',
        \ block . ' "unit" { }', 'Signals { ' . block . ' In; }',
        \ 'Procedures { ' . block . ' { V { p=1; } } }', block . ' /* domain */ Fixed { }'],
        \ [[0, block, 'Name'], [1, block, 'Block'], [2, block, 'Block'], [2, 'unit', 'String'],
        \  [3, block, 'Name'], [4, block, 'Name'], [4, '1;', 'Data'], [5, 'Fixed', 'Name']])
endfor

for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  if g:stil_version == 1999
    call s:Example(['Timing { FreeRunningClock { Gated; } }'],
          \ [[0, 'FreeRunningClock', 'Name'], [0, 'Gated', 'Name']])
    continue
  endif
  call s:Example(['Timing { FreeRunningClock /* clocks */ { Ann {* first *}',
        \ " Fixed { Period '10ns'; LeadingEdge '1ns'; OffState D; Gated; }",
        \ " Variables { Period '20ns'; TrailingEdge '9ns'; }",
        \ " ClockStructures { Period '15ns'; OffState ForceDown; }",
        \ " 'a+b' { Period '1ns'; } Include \"clk.stil\"; }",
        \ " WaveformTable t { Period '3ns'; } }",
        \ "Signals { a In { FreeRunningClock { Period '2ns'; Gated; } ScanClock; } }",
        \ 'Fixed { pins=01; }'],
        \ [[0, 'FreeRunningClock', 'Property'], [0, 'Ann', 'Statement'], [1, 'Fixed', 'Name'],
        \  [1, 'Period', 'Property'], [1, 'LeadingEdge', 'Property'], [1, 'OffState', 'Property'],
        \  [1, 'D;', 'Event'], [1, 'Gated', 'Property'], [2, 'Variables', 'Name'],
        \  [2, 'TrailingEdge', 'Property'], [2, '9ns', 'Unit'], [3, 'ClockStructures', 'Name'],
        \  [3, 'ForceDown', 'Event'], [4, '+', 'Operator'], [4, 'Include', 'Include'],
        \  [5, 'WaveformTable', 'Block'], [6, 'Period', 'Property'], [6, 'ScanClock', 'Property'],
        \  [7, 'Fixed', 'Statement'], [7, '01', 'Data']])
endfor

for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['ScanChain sc { ScanEnable en[-1] & /* tap */ ctl[-2] ScanLength 2;',
        \ ' ScanCells a[-2] ! b[-1]; ScanOut so; }',
        \ 'ScanCells { cell[-1] CTSIQ; }',
        \ 'ClockStructures { ClockingProcedure pr { pins[-1..-2]=HL; } }'],
        \ [[0, '-1', 'Operator'], [0, '&', 'Operator'], [0, '-2', 'Operator'], [0, 'ScanLength', 'Property'],
        \  [1, '-2', 'Operator'], [1, '!', 'Operator'], [1, 'ScanOut', 'Property'], [2, '-1', 'Operator'],
        \  [3, '-1', 'Operator'], [3, '..', 'Operator'], [3, '-2', 'Operator'], [3, 'HL', 'Data']])
  call s:Example(['ScanChain sc { ScanEnable en[-1 /* bit */ .. -2] ^ ctl[1..0] ScanLength 2; }'],
        \ [[0, '..', 'Operator'], [0, '-2', 'Operator'], [0, '^', 'Operator'],
        \  [0, 'ctl', 'Name'], [0, 'ScanLength', 'Property']])
endfor

" A complete, simple vector can skip its assignments during off-screen replay.
for command in ['V', 'Condition', 'Call load', 'Macro init', 'Fixed', 'ObserveValue']
  call s:Example([command . ' { pins=01HX; clk=P; bus=111; } Stop;',
        \ command . ' { pins=01; } V { clk=H; }',
        \ command . ' { pins=01; /* } */ clk=#; }',
        \ command . ' { pins=01; clk=', '  \r2 X; } Stop;'],
        \ [[0, '{', 'Delimiter'], [0, 'pins', 'Name'], [0, '=', 'Operator'], [0, '01HX', 'Data'],
        \  [0, ';', 'Operator'], [0, 'clk', 'Name'], [0, 'P;', 'Data'], [0, '111', 'Data'],
        \  [0, '}', 'Delimiter'], [0, 'Stop', 'Statement'], [1, 'H;', 'Data'],
        \  [2, '/*', 'BlockComment'], [2, '#', 'Substitution'], [3, 'clk', 'Name'],
        \  [4, '\r2', 'Flag'], [4, 'X;', 'Data'], [4, 'Stop', 'Statement']])
  let row = line('$') - 4
  call assert_true(index(map(synstack(row, stridx(getline(row), '01HX') + 1),
        \ 'synIDattr(v:val, "name")'), 'stilFlatVector') >= 0, command)
endfor

" Preserve unit highlighting in generated files with bare time values.
call s:Example(['Signals { clk In { FreeRunningClock { Period 10ns; OffState U; } } }'],
      \ [[0, '10ns', 'Unit'], [0, 'U;', 'Event']])

" Vim stops starting new matches past synmaxcol. A closing brace there
" must still end the vector for the next line, even on a cold lookup.
let saved_limit = &l:synmaxcol
for g:stil_version in [1999, 2023]
  for limit in [saved_limit, 48]
    let &l:synmaxcol = limit
    setlocal syntax=stil
    call s:Example(['V { si=' . repeat('01', 8192) . '; }', 'W main;', 'V { clk=P; } Stop;'],
          \ [[0, 'si', 'Name'], [0, '01', 'Data'], [1, 'W', 'Statement'],
          \  [2, 'P;', 'Data'], [2, 'Stop', 'Statement']])
    setlocal syntax=stil
    call s:Check(line('$') - 1, 'W', 'Statement')
    call assert_equal(limit, &l:synmaxcol)
  endfor
endfor
let &l:synmaxcol = saved_limit
setlocal syntax=stil

" Keep the pin and data roles on the visible part of a long scan row.
for g:stil_version in [1999, 2023]
  for [prefix, token, group] in [
        \ ['Call load { si=\l4096 \r2 ', '\l4096', 'Flag'],
        \ ['Macro send { port[-1..-2]=', '..', 'Operator'],
        \ ['V { "port}/0"=\h01 ', 'port}', 'String'],
        \ ['Condition { top.si=\j ', '.si', 'Delimiter'],
        \ ['Fixed { hold=\m ', '\m', 'Flag'],
        \ ['ObserveValue { p=#% ', '%', 'Substitution']]
    setlocal syntax=stil
    call s:Example([prefix . repeat('HX', 2048) . '; }', 'Stop;'],
          \ [[0, token, group], [0, 'HX', 'Data'], [1, 'Stop', 'Statement']])
  endfor
endfor

" A scan stream may start one line below its assignment.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['V { si=', '  ' . repeat('01', 8192) . '; }', 'W t;',
        \ 'Call load { "si[0]"=\r2', '  ' . repeat('LH', 2048) . '; clk=P; }', 'Stop;'],
        \ [[0, 'si', 'Name'], [1, '01', 'Data'], [2, 'W', 'Statement'],
        \  [3, 'si', 'String'], [3, '\r2', 'Flag'], [4, 'LH', 'Data'], [5, 'Stop', 'Statement']])
endfor

" Thousands of quoted names must not exhaust Vim's regex stack (E363).
let many_pins = repeat('"si"=01; ', 10000)
setlocal syntax=stil
call s:Example(['V { ' . many_pins . '}', 'Stop;'],
      \ [[0, 'si', 'String'], [0, '01', 'Data'], [1, 'Stop', 'Statement']])
call s:Example(['V { ' . many_pins, ' clk=P; }', 'Stop;'],
      \ [[0, '01', 'Data'], [1, 'P;', 'Data'], [2, 'Stop', 'Statement']])
unlet many_pins

" A column limit inside a quoted pin must not leave an open string.
setlocal synmaxcol=48 syntax=stil
call s:Example(['V { ' . repeat('"a"=X;', 1000), ' pin=H; }', 'W t;'],
      \ [[0, 'a"', 'String'], [1, 'pin', 'Name'], [1, 'H;', 'Data'], [2, 'W', 'Statement']])
let &l:synmaxcol = saved_limit
setlocal syntax=stil

" A separator past synmaxcol cannot decide the role of the next line.
for g:stil_version in [1999, 2023]
  setlocal synmaxcol=48 syntax=stil
  for n in [48, 4096]
    call s:Example(['V {si=' . repeat('0', n) . ';', 'clk=01; }', 'W t;',
          \ 'Call load { ' . repeat('p', n) . '=', 'LH; }', 'Stop;',
          \ 'Macro send { si=' . repeat('H', n) . '; x=', '  \r2 #%; clk=P; }',
          \ 'V { out=' . repeat('1', n) . ';', '  bus[-1..-2]=HL; } V { p=0; }'],
          \ [[1, 'clk', 'Name'], [1, '=', 'Operator'], [1, '01', 'Data'], [1, '}', 'Delimiter'],
          \  [2, 'W', 'Statement'], [4, 'LH', 'Data'], [4, ';', 'Operator'], [5, 'Stop', 'Statement'],
          \  [7, '\r2', 'Flag'], [7, '#', 'Substitution'], [7, '%', 'Substitution'], [7, 'clk', 'Name'],
          \  [9, 'bus', 'Name'], [9, '..', 'Operator'], [9, 'HL', 'Data'], [9, 'V', 'Statement']])
    setlocal syntax=stil
    call s:Check(line('$'), 'bus', 'Name')
    setlocal syntax=stil
    call s:Check(line('$') - 5, 'LH', 'Data')
  endfor
endfor
let &l:synmaxcol = saved_limit
setlocal syntax=stil

" Starting a continuation with a delimiter must not consume it.
for opening in [['V { p='], ['V { "p}"', '='], ['V {', ' io=P; pins=']]
  for ending in ['; q=L; }', '  ; q=L; }']
    let row = line('$') + 1
    call append('$', opening + [' HL', ending, 'Stop;'])
    " Query only visible bytes in order. Looking past EOL can hide a lost end.
    for n in range(row, row + len(opening) + 1)
      let roles = map(range(1, strlen(getline(n))), 'synIDattr(synID(n, v:val, 1), "name")')
    endfor
    call assert_equal(['stilOperator', '', 'stilName', 'stilOperator', 'stilData'],
          \ roles[-8:-4], string([opening, ending]))
  endfor
endfor
call s:Example(['V { si=H', '; clk=P; }', 'V { a=01;', '}', 'W t;'],
      \ [[0, 'H', 'Data'], [1, ';', 'Operator'], [1, 'clk', 'Name'], [1, '}', 'Delimiter'],
      \  [2, '01', 'Data'], [3, '}', 'Delimiter'], [4, 'W', 'Statement']])
call s:Example(['V { bus=0', '  ; clk=1; }', 'V { a=01;', '  } Stop;'],
      \ [[0, '0', 'Data'], [1, ';', 'Operator'], [1, 'clk', 'Name'],
      \  [2, '01', 'Data'], [3, '}', 'Delimiter'], [3, 'Stop', 'Statement']])

" On longer vectors the next assignment starts a new pin, even after
" a payload ran past the editor's syntax column limit.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    let &l:synmaxcol = limit
    setlocal syntax=stil
    let gap = repeat(' ', limit + 1)
    " A visible offset whose entire assignment is hidden ends at its own
    " semicolon. The same pin on the next line takes ordinary data.
    call s:Example(['V {', ' clk=L;' . repeat(' ', max([0, limit - 9])) . '@30 io=HL;',
          \ ' io=LH; } Stop;'], [[2, 'io', 'Name'], [2, 'LH', 'Data'], [2, 'Stop', 'Statement']])
    " A hidden offset may wrap before its time, pin, operator or block.
    call s:Example(['Call load {', ' clk=P;', ' @30 { io=' . repeat('DU', limit + 1)
          \ . '; } } ANN {* TESSENT_PRAGMA procedure *}', ' Stop; V { io=LH; }'],
          \ [[1, 'P;', 'Data'], [2, '@', 'Operator'], [2, 'io', 'Name'], [2, 'DU', 'Event'],
          \  [3, 'Stop', 'Statement'], [3, 'LH', 'Data']])
    call s:Example(['V {', gap . '@30', '', '/* pins */', 'io=LH; clk=P; } Stop;'],
          \ [[4, 'LH', 'Event'], [4, 'P;', 'Data'], [4, 'Stop', 'Statement']])
    for [prefix, continuation] in [['@', '30 io=LH;'], ['@30', 'io=LH;'], ['@30 io', '=LH;'],
          \ ['@ /* t */ 30', '{ io=LH; }'], ['@30 // edge', ' { io=LH; }'],
          \ ['@30 "p=;@"', ' =LH;']]
      call s:Example(['V {', ' clk=P;' . gap . prefix, continuation, ' io=LH; } Stop;'],
            \ [[2, '=', 'Operator'], [2, 'LH', 'Event'], [3, 'io', 'Name'],
            \  [3, 'LH', 'Data'], [3, 'Stop', 'Statement']])
    endfor
    " A hidden semicolon or brace can separate two different kinds of data.
    for [suffix, tail] in [['io', '=LH;'], ['io= /* @30 { */', 'LH;'],
          \ ['"io;@"[0] /* } */', '=LH;'], ['io= // @30 {', 'LH;']]
      call s:Example(['Pattern run {', 'V {', ' @10 { p=' . repeat('D', limit + 1)
            \ . '; } ' . suffix, tail, ' clk=LH; } Stop;', '}'],
            \ [[3, 'LH', 'Data'], [4, 'clk', 'Name'], [4, 'LH', 'Data'], [4, 'Stop', 'Statement']])
    endfor
    call s:Example(['V {', ' @10 { p=' . repeat('D', limit + 1)
          \ . '; } ANN {* TESSENT_PRAGMA procedure -type "@50" *} @30',
          \ 'io=LH;', ' clk=LH; } Stop;'], [[2, 'io', 'Name'], [2, 'LH', 'Event'],
          \  [3, 'clk', 'Name'], [3, 'LH', 'Data'], [3, 'Stop', 'Statement']])
    for prev in [' p=DU;', ' @10 p=DU;', ' @10 { p=DU; }']
      let row = substitute(prev, 'DU', repeat('DU', limit + 1), '')
      for [suffix, continuation] in [['@30', 'io=LH;'], ['@30 io=', 'LH;'],
            \ ['@30 { p=D; io=', 'LH; }']]
        call s:Example(['V {', row . ' ' . suffix, '', '', continuation, ' clk=LH; } Stop;'],
              \ [[4, 'LH', 'Event'], [5, 'LH', 'Data'], [5, 'Stop', 'Statement']])
      endfor
      for [suffix, continuation, role] in [['@30', ' io=LH;', 'Event'],
            \ ['@30 io', ' =LH;', 'Event'], ['@30', ' { io=LH; }', 'Event'],
            \ ['@30 io=', ' LH;', 'Event'], ['@30 { io=', ' LH; }', 'Event'],
            \ ['@30 { x=D; io=', ' LH; }', 'Event'], ['io=', ' LH;', 'Data']]
        call s:Example(['V {', row . ' ' . suffix, continuation, ' clk=LH; } Stop;'],
              \ [[2, 'LH', role], [3, 'clk', 'Name'], [3, 'LH', 'Data'], [3, 'Stop', 'Statement']])
      endfor
    endfor
    for protected in ['/* @30 */', '// @30', 'ANN {* TESSENT_PRAGMA procedure -type "@30" *}']
      call s:Example(['V {', ' clk=P;' . gap . protected, ' io=LH; } Stop;'],
            \ [[2, 'io', 'Name'], [2, 'LH', 'Data'], [2, 'Stop', 'Statement']])
    endfor
    for flag in ['\r(2)', '\l(128)', '\r((N - 1) * 2)', '\l(WIDTH) \dLH (K+1)',
          \ '\r("size;0" /* ; */ + 1)']
      call s:Example(['Call load {', ' p' . gap . '= ' . flag] + repeat(['LH'], 20)
            \ + ['; clk=P; } Stop;'], [[2, 'LH', 'Data'], [21, 'LH', 'Data'],
            \  [22, 'clk', 'Name'], [22, 'P;', 'Data'], [22, 'Stop', 'Statement']])
    endfor
    for flag in ['\r(', '\l(WIDTH +', '\r((1+2) *', '\r("a)" /* ) */ +', '\d(', '\dLH (N +']
      call s:Example(['V {', ' p' . gap . '= ' . flag, ' count) LH; clk=P; } Stop;'],
            \ [[2, 'count', 'Name'], [2, ')', 'Operator'], [2, 'LH', 'Data'],
            \  [2, 'clk', 'Name'], [2, 'Stop', 'Statement']])
    endfor
    for [offset, role] in [['', 'Data'], ['@10 ', 'Event']]
      call s:Example(['V {', offset . "'\"p=;\" + \"q@\" + \"r\"'" . gap . '=']
            \ + repeat([' LH'], 22) + [' DU; clk=P; } Stop;'],
            \ [[2, 'LH', role], [24, 'DU', role], [24, 'P;', 'Data'], [24, 'Stop', 'Statement']])
    endfor
    for [first, role] in [['L', 'Data'], ['0', 'Data'], ['\r2', 'Flag'],
          \ ['#', 'Substitution'], ['%', 'Substitution'], ['/* =; */', 'BlockComment'],
          \ ['// note', 'LineComment']]
      call s:Example(['V {', ' pin' . gap . '=', first] + repeat(['LH'], 33)
            \ + ['; } Stop;'], [[2, first, role], [3, 'LH', 'Data'], [35, 'LH', 'Data'],
            \  [36, 'Stop', 'Statement']])
    endfor
    for [prefix, close] in [[' @10 p' . gap . '=', ''], [' @10' . gap . 'p= /* edge */', ''],
          \ [' clk=P;' . gap . '@20 io=', ''], [' @10 { p' . gap . '=DU // edge', ' }'],
          \ [' @10' . gap . '{ io=', ' }'], [gap . '@20 { io=', ' }']]
      call s:Example(['V {', prefix] + repeat([' LH'], 20)
            \ + [' DU;' . close . ' clk=P; } Stop;'],
            \ [[2, 'LH', 'Event'], [21, 'LH', 'Event'], [22, 'DU', 'Event'],
            \  [22, 'clk', 'Name'], [22, 'P;', 'Data'], [22, 'Stop', 'Statement']])
    endfor
    for [prefix, close] in [[[' @10', ' p' . gap . '='], ''], [[' @10', gap . '{ p='], ' }'],
          \ [[gap . '@10 { x=H; y='], ' }'], [[' @10' . gap . '{ x=H; y='], ' }'],
          \ [[' @10 p' . gap . '=H/L'], '']]
      call s:Example(['V {'] + prefix + ['LH;', close . ' clk=P; } Stop;'],
            \ [[len(prefix)+1, 'LH', 'Event'], [len(prefix)+2, 'P;', 'Data'],
            \  [len(prefix)+2, 'Stop', 'Statement']])
    endfor
    for opener in ['V {', 'Condition {', 'Call load {', 'Macro send {']
      call s:Example([opener, ' "si=0;".bus[2] /* = */' . gap . '= \l128 // bits']
            \ + repeat([' \r2 LH', ' 0 /* =; */', ' H#%L'], 12)
            \ + [' \hLH A0; clk=P;', ' ANN {* Pattern:0 *}', '} Stop;'],
            \ [[1, 'si=0', 'String'], [2, '\r2', 'Flag'], [2, 'LH', 'Data'],
            \  [3, '0', 'Data'], [3, '=;', 'BlockComment'], [4, '#', 'Substitution'],
            \  [4, '%', 'Substitution'], [17, 'LH', 'Data'], [34, 'L', 'Data'],
            \  [38, 'LH', 'WaveformChar'], [38, 'A0', 'Data'], [38, 'clk', 'Name'],
            \  [39, 'ANN', 'Statement'], [40, 'Stop', 'Statement']])
      call s:Example([opener . ' p=H; si' . gap . '='] + repeat([' 0011'], 33)
            \ + [' ; out=HL; } Stop;'], [[1, '0011', 'Data'], [16, '0011', 'Data'],
            \ [33, '0011', 'Data'], [34, 'out', 'Name'], [34, 'Stop', 'Statement']])
    endfor
    call s:Example(['V {', ' pin /*' . gap . '= */', ' =L;', ' // ' . gap . '=',
          \ ' next', ' =H;', ' ANN {* ' . gap . '= *}', ' last', ' =0; } Stop;'],
          \ [[1, 'pin', 'Name'], [2, 'L', 'Data'], [4, 'next', 'Name'],
          \  [7, 'last', 'Name'], [8, '0', 'Data'], [8, 'Stop', 'Statement']])
  endfor
  setlocal synmaxcol=48 syntax=stil
  call s:Example(['V { si=', repeat('0', 100) . ';', '  clk=01;', '  bus=HL;', '} Stop;',
        \ 'Call load {', '  x=' . repeat('1', 64) . ';', '  "out/0"[3..0]=HHLL;', '}',
        \ 'V {', '  ' . repeat('a', 56) . '=', '  \r2 LH;', '  ctrl=1; }',
        \ 'V { a=H', '/* ignored= */ L', '  X; }'],
        \ [[2, 'clk', 'Name'], [2, '01', 'Data'], [3, 'bus', 'Name'], [4, 'Stop', 'Statement'],
        \  [7, 'out/0', 'String'], [7, '..', 'Operator'], [7, 'HHLL', 'Data'],
        \  [11, '\r2', 'Flag'], [11, 'LH', 'Data'], [12, 'ctrl', 'Name'], [12, '1;', 'Data'],
        \  [14, 'ignored', 'BlockComment'], [14, 'L', 'Data'], [15, 'X;', 'Data']])
endfor
let &l:synmaxcol = saved_limit
setlocal syntax=stil

setlocal synmaxcol=48 syntax=stil
call s:Example(['V {', 'a=' . repeat('0', 64) . ';', 'Ann {* first *}',
      \ 'b=' . repeat('1', 64) . ';', 'Include "pins.stil";',
      \ 'c=' . repeat('H', 64) . ';', 'pin /* port */ = 0;', 'clk=P; }',
      \ 'V { data=', 'Ann', 'Include;', 'clk=P; } Stop;'],
      \ [[2, 'Ann', 'Statement'], [2, 'first', 'Annotation'], [4, 'Include', 'Include'],
      \  [4, 'pins', 'String'], [6, 'pin', 'Name'], [6, 'port', 'BlockComment'], [6, '=', 'Operator'],
      \  [9, 'Ann', 'Data'], [10, 'Include', 'Data'], [11, 'Stop', 'Statement']])
let &l:synmaxcol = saved_limit
setlocal syntax=stil

for [head, rest] in [['Include', '"pins" IfNeed Pattern;'],
      \ ['Include "pins"', 'IfNeed Pattern;'], ['Include "pins" IfNeed', 'Pattern;']]
  call s:Example(['V { ' . head, rest . ' clk=P; } Stop;'],
        \ [[0, 'Include', 'Include'], [1, 'Pattern', 'Block'], [1, 'clk', 'Name'],
        \  [1, 'P;', 'Data'], [1, 'Stop', 'Statement']])
  setlocal syntax=stil
  call s:Check(line('$'), 'Pattern', 'Block')
endfor
call s:Example(['V { data=', 'Ann; clk=P; }', 'V { data=', 'Include; }'],
      \ [[1, 'Ann', 'Data'], [1, 'clk', 'Name'], [3, 'Include', 'Data']])

" A hidden end of Signals or PatList must release the next block.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    let &l:synmaxcol = limit
    for [head, tail] in [['Signals { ', '" In; }'], ['PatternBurst burst { PatList { ', '"; } }']]
      setlocal syntax=stil
      call s:Example([head . '"Timing' . repeat('x', 64) . tail, 'Timing fast {', '}', 'Stop;'],
            \ [[0, 'Timing', 'String'], [1, 'Timing', 'Block'], [3, 'Stop', 'Statement']])
    endfor
    for [keyword, role] in [['SignalGroups', 'Block'], ['Variables', 'Block'],
          \ ['PatternExec', 'Block'], ['ScanChain', 'Statement'], ['WaveformTable', 'Statement']]
      call s:Example(['Signals { "' . repeat('x', 70) . '" In; } /* done */',
            \ keyword . ' ctl;', 'Stop;', 'Timing { }'],
            \ [[1, keyword, role], [2, 'Stop', 'Statement'], [3, 'Timing', 'Block']])
    endfor
    call s:Example(['PatternBurst suite { PatList { "' . repeat('q', 64) . '"; }',
          \ ' SignalGroups /* test */ lib.pins;', ' Stop;', '}'],
          \ [[1, 'SignalGroups', 'Block'], [1, 'test', 'BlockComment'], [2, 'Stop', 'Statement']])
    call s:Example(['Signals {', ' p In { DefaultState U; ' . repeat(' ', 56) . '}',
          \ ' Variables In;', ' ScanCellType Out;', '}'],
          \ [[2, 'Variables', 'Name'], [3, 'ScanCellType', 'Name']])
    " A qualified pin can start after an attribute block with a hidden end.
    call s:Example(['Signals {', ' p In { DefaultState U; /* high */' . repeat(' ', 56) . '}',
          \ ' top."a}".ScanEnable In;', ' chip.data[7..0] Out;', '}', 'Timing { }'],
          \ [[2, 'a}', 'String'], [2, 'ScanEnable', 'Name'], [2, 'In', 'Type'],
          \  [3, '..', 'Operator'], [3, 'Out', 'Type'], [5, 'Timing', 'Block']])
    " IEEE 14 and 15. Only a real semicolon ends a Base mapping.
    for base in ['Hex', 'Dec']
      let mapping = 'Base ' . base . ' LH' . repeat(' ', 56)
      call s:Example(['Signals {', ' p In { ' . mapping . '; } // done',
            \ ' ScanEnable In;', ' q Out { ' . mapping . '/* ; */ // ;',
            \ ' X;', ' Alignment LSB; }', '}'],
            \ [[1, 'LH', 'WaveformChar'], [2, 'ScanEnable', 'Name'], [2, 'In', 'Type'],
            \  [4, 'X', 'WaveformChar'], [5, 'Alignment', 'Property']])
      call s:Example(['SignalGroups {', ' pair = pin { ' . mapping . ';',
            \ ' Alignment MSB; }', ' bus = pin { ' . mapping . '/* ; */ ; }',
            \ ' IddqTestPoint = pin;', '}'],
            \ [[2, 'Alignment', 'Property'], [4, 'IddqTestPoint', 'Name']])
      call s:Example(['Signals {', ' p In { ' . mapping . '; Ann {* note *}',
            \ ' Alignment MSB; }', '}'], [[2, 'Alignment', 'Property']])
    endfor
    call s:Example(['PatternBurst suite {' . repeat(' ', 48) . 'PatList {',
          \ ' "entry' . repeat('x', 64) . '"; } }', 'Timing fast { }'],
          \ [[1, 'entry', 'String'], [2, 'Timing', 'Block']])
    call s:Example(['Signals {', ' "Timing" In;', ' ANN {* note', 'Timing t { } *}',
          \ ' ScanCellType Out;', '}', 'ScanStructures scan { }'],
          \ [[1, 'Timing', 'String'], [2, 'ANN', 'Statement'], [3, 'Timing', 'Annotation'],
          \  [4, 'ScanCellType', 'Name'], [4, 'Out', 'Type'], [6, 'ScanStructures', 'Block']])
    call s:Example(['SignalGroups global {', " bus = 'a[0..7]' { Base Hex 01; " . repeat(' ', 48) . ' }',
          \ ' IddqTestPoint = pin;', ' alias = "' . repeat('q', 64) . '"; }',
          \ 'Timing /* domain */', ' fast { }', 'Stop;'],
          \ [[1, '01', 'WaveformChar'], [2, 'IddqTestPoint', 'Name'], [2, '=', 'Operator'],
          \  [4, 'Timing', 'Block'], [6, 'Stop', 'Statement']])
    " IEEE 6 and 15. Tessent can quote each name, or include the index
    " inside the quotes for a scalar. A hidden quote must release the next group.
    call s:Example(['SignalGroups {', " bbus_odd = 'bbus_pins-B[0]-B[2]-B[4]-B[6]';",
          \ " scan_out = 'scan1' { ScanOut 289; Base Hex LHX; Alignment", ' MSB; }', '}'],
          \ [[1, 'bbus_pins', 'Name'], [1, '-B', 'Operator'], [1, '6]', 'Number'],
          \  [2, 'ScanOut', 'Property'], [2, '289', 'Number'], [2, 'LHX', 'WaveformChar'],
          \  [3, 'MSB', 'Constant']])
    let pins = '''"io_west"[3] + "io_west"[2] + "io_west[1]" + "io_west[0]"'''
    call s:Example(['Signals {', ' "io_west"[3] InOut' . repeat(' ', 48) . '{',
          \ ' DefaultState U; Base Hex LH; }', ' IddqTestPoint In;', '}'],
          \ [[1, 'io_west', 'String'], [1, 'InOut', 'Type'], [2, 'DefaultState', 'Property'],
          \  [2, 'U;', 'Event'], [2, 'LH', 'WaveformChar'], [3, 'IddqTestPoint', 'Name']])
    call s:Example(['SignalGroups quality {', ' all = ' . pins . ';',
          \ ' IddqTestPoint = io_west[3..0] { ScanIn 4; }', ' last = ' . pins . '; }',
          \ 'Pattern p { IddqTestPoint; }'],
          \ [[1, 'io_west', 'String'], [1, '3]', 'Number'], [1, '+', 'Operator'],
          \  [1, '[1]', 'String'], [2, 'IddqTestPoint', 'Name'], [2, '..', 'Operator'],
          \  [2, 'ScanIn', 'Property'], [4, 'Pattern', 'Block'], [4, 'IddqTestPoint', 'Statement']])
    " The attribute opener can also be hidden beyond the expression.
    call s:Example(['SignalGroups {', ' pins = ' . pins . ' { // attributes',
          \ ' ScanOut 289; Base Hex LHX;', ' Alignment MSB; }',
          \ ' more = bus[7..0]' . repeat(' ', 48) . '{',
          \ ' DefaultState Z; DataBitCount 2; }', ' last = "tck";', '}'],
          \ [[1, 'io_west', 'String'], [2, 'ScanOut', 'Property'], [2, 'LHX', 'WaveformChar'],
          \  [3, 'MSB', 'Constant'], [4, 'more', 'Name'], [5, 'Z;', 'Event'],
          \  [5, 'DataBitCount', 'Property'], [6, 'tck', 'String']])
    call s:Example(['Signals {', ' "io_west"[3] InOut /* port */' . repeat(' ', 48) . '{ ScanOut 1;',
          \ ' Base Hex 01; }', ' "io_west"[2]', ' InOut' . repeat(' ', 48) . '{',
          \ ' DefaultState U; }', '}', 'SignalGroups {', ' bank = /* group */',
          \ ' ' . pins . ' /* trailing */ { ScanIn 4;', ' Alignment LSB; }', '}'],
          \ [[1, 'port', 'BlockComment'], [2, '01', 'WaveformChar'], [5, 'U;', 'Event'],
          \  [9, 'io_west', 'String'], [10, 'Alignment', 'Property'], [10, 'LSB', 'Constant']])
    " Ignore braces and apostrophes inside a quoted pin or a comment.
    call s:Example(['SignalGroups {'] + repeat([' bank = ' . pins . ';'], 32)
          \ + [' pair = ''"a}''b" + /* '' { */ clk'';', ' other = pin; // ' . repeat(' ', 48) . '{',
          \    ' IddqTestPoint = ''clk + // end of line', ' "io_west"[1]'';', '}', 'Pattern p { Stop; }'],
          \ [[32, 'io_west', 'String'], [33, 'a}', 'String'], [33, '/*', 'BlockComment'],
          \  [33, 'clk', 'Name'], [35, 'Iddq', 'Name'], [35, 'end', 'LineComment'],
          \  [36, 'io_west', 'String'], [36, '1]', 'Number'], [38, 'Stop', 'Statement']])
    call s:Example(['PatternBurst suite { PatList { run {', ' SignalGroups group;',
          \ ' Procedures procs;', ' Start first;', '} IddqTestPoint; } }'],
          \ [[1, 'SignalGroups', 'Block'], [2, 'Procedures', 'Block'],
          \  [3, 'Start', 'Statement'], [4, 'IddqTestPoint', 'Name']])
    " Check both sides of a batch boundary and fallback to nested syntax.
    " Dense qualified names must not exhaust 'maxmempattern' during replay.
    call s:Example(['Signals {'] + repeat([repeat('foo.x In; ', 32)], 32) + ['}', 'Stop;'],
          \ [[33, '}', 'Delimiter'], [32, 'x', 'Name'], [34, 'Stop', 'Statement']])
    call s:Example(['Signals {'] + repeat([' pin In { DefaultState U; }'], 31)
          \ + [' "p}"[3..0] InOut { Base Hex LH; } clk In; // tail',
          \    ' q Out { ScanOut 4; ' . repeat(' ', 56) . '}',
          \    ' ScanEnable', ' In;', ' other In { /* field */ DefaultState D; }', '}'],
          \ [[1, 'DefaultState', 'Property'], [31, 'U;', 'Event'], [32, 'p}', 'String'],
          \  [32, '..', 'Operator'], [32, 'LH', 'WaveformChar'], [32, 'clk', 'Name'],
          \  [33, 'ScanOut', 'Property'], [33, '4', 'Number'], [34, 'ScanEnable', 'Name'],
          \  [35, 'In', 'Type'], [36, 'field', 'BlockComment'], [36, 'D;', 'Event']])
    call s:Example(['Signals {'] + repeat([' pin In; "a;}" Out;'], 31)
          \ + [' IddqTestPoint[7..0] InOut; // note', ' "x//y" Supply; dummy Pseudo;',
          \    ' split', ' In { DefaultState U; }', ' Include "extra.stil" IfNeed Signals;',
          \    ' last Out;', '}', 'Timing { }'],
          \ [[31, 'pin', 'Name'], [31, 'a;', 'String'], [31, 'Out', 'Type'],
          \  [32, 'Iddq', 'Name'], [32, '..', 'Operator'], [32, '7', 'Number'],
          \  [32, 'InOut', 'Type'], [32, 'note', 'LineComment'], [33, 'x//', 'String'],
          \  [33, 'Supply', 'Type'], [33, 'Pseudo', 'Type'], [34, 'split', 'Name'],
          \  [35, 'DefaultState', 'Property'], [35, 'U;', 'Event'], [36, 'IfNeed', 'Include'],
          \  [37, 'Out', 'Type'], [39, 'Timing', 'Block']])
    " A hidden closing brace must not absorb the next subwaveform.
    call s:Example(['SubWaveforms {']
          \ + repeat(["pulse: Duration '1ns' { '0ns' D/U;" . repeat(' ', 48) . '}'], 32)
          \ + ["Duration: Duration '2ns' { '0ns' L; } // end",
          \    "split: Duration '3ns' { /* }", " still inside */ '1ns' H;", '}', '}', 'Pattern run { Stop; }'],
          \ [[1, 'pulse', 'Label'], [32, 'Duration', 'Property'], [32, 'U;', 'Event'],
          \  [33, 'Duration:', 'Label'], [33, "Duration '", 'Property'], [33, '{', 'Delimiter'],
          \  [33, 'L;', 'Event'], [33, 'end', 'LineComment'], [34, '{', 'Delimiter'],
          \  [35, 'inside', 'BlockComment'], [35, 'H;', 'Event'], [37, '}', 'Delimiter'], [38, 'Pattern', 'Block']])
    for [header, tail] in [["pulse: Duration /*x*/ '1ns'", ''],
          \ ["/*a*/ p /*b*/ : /*c*/ Duration '1ns' /*d*/", ' /* } */']]
      call s:Example(['SubWaveforms {', header . " { '0ns' D/U;" . repeat(' ', 48) . '}' . tail,
            \ "Duration: Duration '2ns' { '0ns' L; }", '}'],
            \ [[1, '/*', 'BlockComment'], [2, 'Duration:', 'Label'], [2, "Duration '", 'Property'],
            \  [2, '{', 'Delimiter'], [2, 'L;', 'Event'], [3, '}', 'Delimiter']])
    endfor
    if !limit
      call s:Example(['SubWaveforms {', "pulse: Duration '1ns'" . repeat(' ', 16000) . '{',
            \ " '0ns' D; }", '}'], [[1, 'Duration', 'Property'], [1, '{', 'Delimiter'],
            \ [2, 'D;', 'Event'], [3, '}', 'Delimiter']])
    endif
    " Split definitions can hide either brace on a different line.
    let gap = repeat(' ', 48)
    for [header, closer] in [
          \ [["SubWaveforms { pulse: Duration '1ns'" . gap . '{'], ' }'],
          \ [['SubWaveforms {', "pulse: Duration '1ns'" . gap . '{'], ' }'],
          \ [['SubWaveforms {', "pulse: Duration '1ns'", gap . '{'], ' }'],
          \ [['SubWaveforms {', 'pulse: Duration', " '1ns'" . gap . '{ D; // first'], ' }'],
          \ [['SubWaveforms {', 'pulse', ": Duration '1ns'" . gap . '{'], ' }'],
          \ [['SubWaveforms {', "pulse: Duration '1ns' /* open", '*/' . gap . '{'], ' }'],
          \ [['SubWaveforms {', "pulse: Duration 'a +", "1ns'" . gap . '{'], ' }'],
          \ [['SubWaveforms {', "pulse: Duration '1ns' {",
          \    " '0ns' D;" . gap . "} next: Duration '1ns' {"], ' }'],
          \ [['SubWaveforms {', "pulse: Duration '1ns' {"], gap . '} /* end */'],
          \ [['SubWaveforms {', "pulse: Duration '1ns' {"], gap . '} // end']]
      let row = len(header)
      call s:Example(header + [" '0ns' D/U[0];" . closer,
            \ "Duration: Duration '2ns' { L; }", '}', 'Waveforms { pin { 01 { D; } } }'],
            \ [[row, 'U[', 'Event'], [row, '0]', 'Number'],
            \  [row+1, 'Duration:', 'Label'], [row+1, "Duration '", 'Property'],
            \  [row+1, '{', 'Delimiter'], [row+1, 'L;', 'Event'],
            \  [row+2, '}', 'Delimiter'], [row+3, '01', 'WaveformChar']])
    endfor
    for [opening, closing, role] in [['/*', '*/', 'BlockComment'], ['Ann {*', '*}', 'Annotation'],
          \ ['ANN {*', '*}', 'Annotation']]
      call s:Example(['SubWaveforms {', "pulse: Duration '1ns' {",
            \ " '0ns' D;" . gap . '} ' . opening . ' start', ' note ' . closing,
            \ " /* next */ Duration: Duration '2ns' { L; }", '}'],
            \ [[3, 'note', role], [4, "Duration '", 'Property'], [4, '{', 'Delimiter'], [5, '}', 'Delimiter']])
    endfor
    call s:Example(['SubWaveforms {', "pulse: Duration '1ns' {",
          \ " '0ns' D;" . gap . '}', '} Waveforms { pin { 01 { D/U; } } }'],
          \ [[3, 'Waveforms', 'Block'], [3, '01', 'WaveformChar'], [3, 'U;', 'Event']])
    call s:Example(['SubWaveforms {', "pulse: Duration '1ns' {"]
          \ + repeat([" edge: '0ns' D/U[0]; '1ns' V;"], 33)
          \ + [' /* ignore' . gap . '} */', ' ANN {* TESSENT_PRAGMA procedure load' . gap . '} *}',
          \    ' Ann {* note' . gap . '} *}', ' L/H[1];', '}', '}', 'Timing next { }'],
          \ [[2, 'edge', 'Label'], [33, 'D/', 'Event'], [33, '/', 'EventSlash'],
          \  [34, '0]', 'Number'], [34, 'V;', 'Event'], [35, 'ignore', 'BlockComment'],
          \  [36, 'procedure', 'PragmaKind'], [37, 'note', 'Annotation'], [38, 'H[', 'Event'],
          \  [38, '1]', 'Number'], [40, '}', 'Delimiter'], [41, 'Timing', 'Block']])
    " A complete nested block has its own closing brace in either edition.
    call s:Example(['Signals {', ' clk In {', " FreeRunningClock { Period '10ns'; OffState U; Gated; }",
          \ ' }', '}', 'Pattern run { Stop; }'],
          \ [[2, 'FreeRunningClock', g:stil_version == 2023 ? 'Property' : 'Name'],
          \  [2, '10ns', 'Unit'], [2, 'OffState', g:stil_version == 2023 ? 'Property' : 'Name'],
          \  [4, '}', 'Delimiter'], [5, 'Pattern', 'Block']])
    if g:stil_version == 2023
      setlocal syntax=stil
      call s:Example(['Signals { clk In { FreeRunningClock {', " Period '10ns';" . repeat(' ', 48) . '}',
            \ ' ScanClock /* field */', ' ; } }', 'Pattern run { Stop; }'],
            \ [[2, 'ScanClock', 'Property'], [4, 'Pattern', 'Block']])
      call s:Example(['Signals { clk In { FreeRunningClock {', " Period '10ns';" . repeat(' ', 48) . '}',
            \ ' DefaultState D;', '} }', 'Timing { FreeRunningClock { clk {',
            \ " Period '10ns';" . repeat(' ', 48) . '} }', ' WaveformTable fast {', " Period '20ns'; } }"],
            \ [[2, 'DefaultState', 'Property'], [2, 'D;', 'Event'], [6, 'WaveformTable', 'Block'],
            \  [7, '20ns', 'Unit']])
      call s:Example(['Signals { clk In { FreeRunningClock {', " Period '10ns'; OffState D; "
            \ . repeat(' ', 48) . 'Gated; } } }', 'SignalGroups {', " clocks = 'clk' { ScanClock; }",
            \ '}', 'Timing { }'], [[0, 'FreeRunningClock', 'Property'], [1, 'D;', 'Event'],
            \ [2, 'SignalGroups', 'Block'], [3, 'ScanClock', 'Property'], [5, 'Timing', 'Block']])
    endif
  endfor
endfor
let &l:synmaxcol = saved_limit

" Cold jumps near the end of multi-bit vector data.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    for [head, row, tail, token, role] in [
          \ ['V', ' LH; HL;', ' } pin=X; } Stop;', 'HL', 'Data'],
          \ ['Condition', ' 01;', ' } pin=X; } Stop;', '01', 'Data'],
          \ ['C', ' LH; HL;', ' } chip.pin[0]=X; Ann {* note *} } Stop;', 'HL', 'Data'],
          \ ['Vector', ' LH; HL; // row', ' } /* next */ pin=X; } Stop;', 'HL', 'Data'],
          \ ['V', ' LH; HL;', ' } "pin"=X; } Stop;', 'LH', 'Data'],
          \ ['Call load', ' \h01 FF; \r2 01;', ' } @20 pin=DU; } Stop;', '\h', 'Flag'],
          \ ['Macro load', ' LH; HL;', ' }', 'LH', 'Data']]
      enew!
      call setline(1, ['Pattern p {', head . ' { bus {'] + repeat([row], 1200)
            \ + [tail] + (tail ==# ' }' ? [' pin=X; } Stop;'] : []) + ['}'])
      let &l:synmaxcol = limit
      setlocal syntax=stil
      call s:Check(1202, token, role)
      call s:Check(line('$') - 1, 'pin', tail =~# '"' ? 'String' : 'Name')
      call s:Check(line('$') - 1, '=', 'Operator')
      if tail =~# '@'
        call s:Check(line('$') - 1, 'DU', 'Event')
      else
        call s:Check(line('$') - 1, 'X', 'Data')
      endif
      call s:Check(line('$') - 1, 'Stop', 'Statement')
    endfor
    " Comments can separate the values, the inner brace and the next pin.
    for [row, suffix] in [
          \ [' /* lead */ LH; HL;', [' } pin=X;']],
          \ [' LH; /* mid */ HL;', [' } pin=X;']],
          \ [' LH; HL; /* end */', [' } pin=X;']],
          \ [' LH; HL;', [' /* end */ } // next', ' pin=X;']],
          \ [' LH; HL;', [' }', ' /* gap */', ' pin /* set */ =X;']],
          \ [' LH; HL;', [' } /* gap', ' ends */ pin=X;']],
          \ [' LH; HL;', [' /* end */', ' } /* gap', ' continued', ' */ pin /* set */', ' =X;']],
          \ [' LH; HL;', [' } pin', ' = // set', ' X;']],
          \ [' LH; HL;', [' } pin=X; /* done */']],
          \ [' LH; HL;', [' } pin=X; /* done */', ' q=X;']],
          \ [' LH; HL;', [' } pin=X; /* done */', ' "q"=X;']],
          \ [' LH; HL;', [' } pin=X; /* done */', ' lib.q[0]=X;']],
          \ [' LH; HL;', [' } pin=X; /* done */', ' q[0]=X;']],
          \ [' LH; HL;', [' } pin=X; /* done */', ' @20 q=DU;']],
          \ [' LH; HL;', [' } pin=X; /* done */', ' Ann {* note *} q=X;']],
          \ [' LH; HL;', [' } Ann {* note *}', ' pin=X;']],
          \ [' LH; HL;', [' } ANN {* TESSENT_PRAGMA vector_set', ' test *} pin=X;']],
          \ [' LH; HL;', [' }', ' ANN {* TESSENT_PRAGMA vector_set test *}', ' pin=X;']]]
      enew!
      call setline(1, ['V { bus {'] + repeat([row], 1200) + suffix + [' } Stop;'])
      let &l:synmaxcol = limit
      setlocal syntax=stil
      call s:Check(1201, 'LH', 'Data')
      call s:Check(1201, 'HL', 'Data')
      if suffix[-1] =~# '@20'
        call s:Check(line('$') - 1, 'DU', 'Event')
      else
        call s:Check(line('$') - 1, 'X', 'Data')
      endif
      call s:Check(line('$'), 'Stop', 'Statement')
      if row =~# '/\*'
        call s:Check(1201, '/*', 'BlockComment')
      elseif suffix[0] =~# '//'
        call s:Check(1202, '//', 'LineComment')
      elseif suffix[0] =~# 'Ann'
        call s:Check(1202, 'note', 'Annotation')
      elseif get(suffix, 1, '') =~# 'ANN'
        call s:Check(1203, 'vector_set', 'PragmaKind')
      endif
    endfor
  endfor
  " A closing marker in a line comment needs the enclosing context.
  enew!
  call setline(1, ['V { bus {'] + repeat([' LH; HL;'], 40) + [' } pin=X; // *}', ' } Stop;'])
  setlocal synmaxcol=48 syntax=stil
  call s:Check(41, 'HL', 'Data')
  call s:Check(42, '*}', 'LineComment')
  call s:Check(43, 'Stop', 'Statement')
  " A hidden raw-event flag must not scan every leading comment on
  " unrelated data rows, or exhaust the regex budget when present.
  let saved_budget = &maxmempattern
  set maxmempattern=256
  for [prefix, role] in [['V { bus {', 'Data'], ['V { a=' . repeat(' ', 60) . '\e', 'Event']]
    enew!
    call setline(1, [prefix, repeat('/*x*/ ', 10000), ' DU;', ' } Stop;'])
    setlocal synmaxcol=48 syntax=stil
    syntax sync fromstart
    call s:Check(2, '/*', 'BlockComment')
    call s:Check(3, 'DU', role)
  endfor
  let &maxmempattern = saved_budget
  for gap in [' } ' . repeat('/*x*/ ', 129) . 'pin=', ' } pin=' . repeat('/*x*/ ', 129)]
    enew!
    call setline(1, ['V { bus {'] + repeat([' LH; HL;'], 1200) + [gap . 'X; } Stop;'])
    setlocal synmaxcol=0 syntax=stil
    call s:Check(1201, 'LH', 'Data')
    call s:Check(1202, 'X', 'Data')
    call s:Check(1202, 'Stop', 'Statement')
  endfor
  for suffix in [[repeat(' ', 60) . '}', ' pin=X;'],
        \ [' } pin=X; q' . repeat(' ', 60) . '=', ' LH;']]
    enew!
    call setline(1, ['V { bus {'] + repeat([' LH; HL;'], 40) + suffix + [' q=1; } Stop;'])
    setlocal synmaxcol=48 syntax=stil
    call s:Check(41, 'HL', 'Data')
    call s:Check(44, 'q', 'Name')
    call s:Check(44, '1', 'Data')
    call s:Check(44, 'Stop', 'Statement')
  endfor
  for [opener, closer, role] in [['Ann {*', '*}', 'Annotation'],
        \ ['ANN {* TESSENT_PRAGMA variable x', '*}', 'Annotation'],
        \ ['/*', '*/', 'BlockComment'], ['Signals { "', '" In; }', 'String']]
    enew!
    call setline(1, [opener] + repeat([' LH; HL;'], 40)
          \ + [' } pin=X; } Stop;', ' text', closer, 'V { out=L; }'])
    setlocal synmaxcol=48 syntax=stil
    call s:Check(41, 'LH', role)
    call s:Check(42, 'pin', role)
    call s:Check(45, 'out', 'Name')
    for sample in [[' } pin=X; q=Y; } Stop; ' . closer],
          \ [' } @20 { pin=DU; } } Stop; ' . closer],
          \ [' } pin=X; "q"=Y; } Stop; ' . closer],
          \ [' } pin=X; } Stop; // path/to * end ' . closer],
          \ [' } pin=X; // ' . closer, ' } Stop;'],
          \ [' } // ' . closer, ' pin=X;', ' } Stop;'],
          \ [' } pin // ' . closer, ' =X;', ' } Stop;'],
          \ [' } pin= // ' . closer, ' X;', ' } Stop;'],
          \ [' LH; HL; // ' . closer, ' } pin=X; } Stop;'],
          \ [' } pin=X; } Stop; /* embedded ' . closer],
          \ [' } pin=X;', ' q=Y; } Stop;', closer]]
      enew!
      call setline(1, [opener] + repeat([' LH; HL;'], 40) + sample)
      setlocal synmaxcol=48 syntax=stil
      call s:Check(41, 'HL', role)
    endfor
  endfor
  enew!
  call setline(1, ["SignalGroups { sg = 'a' {"] + repeat([' ScanIn; ScanOut;'], 40)
        \ + [" } group2 = 'clk'; }"])
  setlocal synmaxcol=48 syntax=stil
  call s:Check(41, 'ScanOut', 'Property')
  enew!
  call setline(1, ['PatternBurst b { PatList {'] + repeat([' LH; HL;'], 40) + [' } }'])
  setlocal synmaxcol=48 syntax=stil
  call s:Check(41, 'LH', 'Name')
endfor
let &l:synmaxcol = saved_limit

" Hidden cell pin fields still take a name when the type header is visible.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let rows = []
    for pad in [repeat(' ', limit+8), repeat('/*a*/', limit/5+3), repeat('CellIn X; ', limit/10+2)]
      for head in [['ScanCellType ff { ' . pad], ['ScanCellType ff {', pad]]
        for [field, rest] in [['CellIn', ''], ['CellOut !', ''], ['CellIn "MASTER" :', ''],
              \ ['CellOut /* pin', '*/ '], ['CellIn "SI', '}t" : '], ['CellOut "SI /*', 'end" : ']]
          let start = len(head) == 1 ? ['', head[0]] : copy(head)
          let start[1] .= field
          call extend(rows, start + [rest . 'CellOut X; CellOut Q;', '} IddqTestPoint; V { pin=LH; }'])
        endfor
      endfor
    endfor
    call setline(1, rows)
    for n in range(1, len(rows), 4)
      call s:Check(n+2, 'CellOut X', 'Name')
      call s:Check(n+2, 'CellOut Q', 'Property')
      call s:Check(n+3, 'IddqTestPoint', 'Statement')
      call s:Check(n+3, 'LH', 'Data')
    endfor

    " Keep the pending field across a hidden semicolon and a blank row.
    let gap = repeat(' ', limit+8)
    call append('$', [
          \ 'ScanCellType prev { CellIn SI; } ScanCellType ff {',
          \ 'CellOut Q' . gap . '; CellIn /* pin', '; } TODO', '', '*/ CellOut X; CellOut Q;',
          \ '/* pasted example', gap . 'CellIn "SI /*', 'CellOut X; */ CellIn A;',
          \ gap . '// CellIn', 'CellOut B;', gap . 'Ann {* CellOut *}', 'CellIn C;',
          \ '} IddqTestPoint; V { pin=LH; }',
          \ 'ScanIn ' . gap . 'CellIn /* sample', 'CellOut X; */ ;'])
    let n = len(rows)
    call s:Check(n+3, 'TODO', 'Todo')
    call s:Check(n+5, '*/', 'BlockComment')
    call s:Check(n+5, 'CellOut X', 'Name')
    call s:Check(n+5, 'CellOut Q', 'Property')
    call s:Check(n+8, 'CellOut X', 'BlockComment')
    call s:Check(n+8, 'CellIn A', 'Property')
    call s:Check(n+10, 'CellOut B', 'Property')
    call s:Check(n+12, 'CellIn C', 'Property')
    call s:Check(n+13, 'IddqTestPoint', 'Statement')
    call s:Check(n+13, 'LH', 'Data')
    call s:Check(n+15, 'CellOut X', 'BlockComment')

    " Visiting the column limit can discard even a visible header.
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    call setline(1, ['ScanCellType ff { ' . gap . 'CellIn "SI /*',
          \ '}n" : CellOut X; CellOut Q;', '} IddqTestPoint; V { pin=LH; }'])
    for column in range(1, strlen(getline(1)))
      call synID(1, column, 1)
    endfor
    call s:Check(2, '}n', 'String')
    call s:Check(2, 'CellOut X', 'Name')
    call s:Check(2, 'CellOut Q', 'Property')
    call s:Check(3, 'IddqTestPoint', 'Statement')
    call s:Check(3, 'LH', 'Data')

    " A comment after IfNeed belongs to the nested Include.
    call append('$', ['ScanCellType ff { ' . gap . 'Include "file" IfNeed',
          \ '/* kind */ Spec;', 'CellIn SI; CellOut Q; }'])
    call s:Check(5, 'Spec', 'Block')
    call s:Check(6, 'CellOut Q', 'Property')

    " Drawing the field can discard the cell header on the line above.
    for [field, rest] in [['CellIn', ''], ['CellOut "SI /*', '}n" : ']]
      enew!
      let &l:synmaxcol = limit
      setlocal syntax=stil
      syntax sync fromstart
      call setline(1, ['ScanCellType ff {', gap . field, rest . 'CellOut X; CellOut Q;',
            \ '} IddqTestPoint; V { pin=LH; }'])
      for column in range(1, strlen(getline(2)))
        call synID(2, column, 1)
      endfor
      call s:Check(3, 'CellOut X', 'Name')
      call s:Check(3, 'CellOut Q', 'Property')
      call s:Check(4, 'IddqTestPoint', 'Statement')
      call s:Check(4, 'LH', 'Data')
    endfor

    " A vector after the closer belongs outside the pasted example.
    for [head, close, role] in [['/* sample', '*/', 'BlockComment'], ['Ann {* sample', '*}', 'Annotation']]
      for field in ['CellIn "Q', 'CellIn "Q /*', 'CellIn /* test']
        for visit in [0, 1]
          enew!
          let &l:synmaxcol = limit
          setlocal syntax=stil
          syntax sync fromstart
          call setline(1, [head, 'ScanCellType ff { ' . gap . field,
                \ close . ' IddqTestPoint; V { pin=LH; }'])
          if visit
            for column in range(1, strlen(getline(2)))
              call synID(2, column, 1)
            endfor
          endif
          call s:Check(3, close, role)
          call s:Check(3, 'IddqTestPoint', 'Statement')
          call s:Check(3, 'LH', 'Data')
        endfor
      endfor
    endfor
  endfor
endfor
let &l:synmaxcol = saved_limit

" Hidden cell type definitions retain pin names and release later statements.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let rows = []
    let gap = repeat(' ', limit + 8)
    for prefix in [gap, repeat('/*x*/', limit / 5 + 3), 'ScanStructures s { ' . gap,
          \ 'ScanCellType prev { CellIn X; CellOut Y; } ' . gap]
      for [head, rest] in [[' ff {', ''], [' ff { CellIn SI;', ''], [' ff { Ann {* sample *}', ''],
            \ [' ff { /* pins', '*/ '], [' ff { ANN {* TESSENT_PRAGMA variable', '*} '],
            \ [' ff', '{ '], ['', 'ff { '], [' ff { Include "ports";', ''], [' ff { /* CellIn */', ''],
            \ [' ff { CellOut "first /*', 'last"; '], [' "first', 'last" { '], [' ff { CellIn "SI', '}t"; ']]
        call extend(rows, [prefix . 'ScanCellType' . head, rest . 'CellIn "MASTER" : IddqTestPoint;',
              \ 'CellOut ! IddqTestPoint;', '} IddqTestPoint; V { pin=LH; }'])
      endfor
    endfor
    call setline(1, rows)
    for n in range(1, len(rows), 4)
      call s:Check(n+1, 'CellIn', 'Property')
      call s:Check(n+1, 'MASTER', 'String')
      call s:Check(n+1, 'IddqTestPoint', 'Name')
      call s:Check(n+2, 'CellOut', 'Property')
      call s:Check(n+2, '!', 'Operator')
      call s:Check(n+2, 'IddqTestPoint', 'Name')
      call s:Check(n+3, 'IddqTestPoint', 'Statement')
      call s:Check(n+3, 'LH', 'Data')
    endfor
    for [field, rest] in [['CellIn', ''], ['CellOut !', ''], ['CellIn /* pin', '*/ ']]
      let n = line('$') + 1
      call append('$', [gap . 'ScanCellType ff { ' . field, rest . 'CellOut X; CellOut Q;', '} IddqTestPoint;'])
      call s:Check(n+1, 'CellOut X', 'Name')
      call s:Check(n+1, 'CellOut Q', 'Property')
      call s:Check(n+2, 'IddqTestPoint', 'Statement')
    endfor
    for [first, last, role] in [['/* start', '*/', 'BlockComment'], ['Ann {* start', '*}', 'Annotation'],
          \ ['Header { Title "start', '"; }', 'String']]
      let n = line('$') + 1
      call append('$', [first, gap . 'ScanCellType ff {', 'CellOut Q;', last . ' IddqTestPoint; V { x=LH; }'])
      " Visit the column limit as Vim does when displaying the line.
      for col in range(1, strlen(getline(n+1)))
        call synID(n+1, col, 1)
      endfor
      call s:Check(n+2, 'CellOut', role)
      call s:Check(n+3, 'IddqTestPoint', 'Statement')
      call s:Check(n+3, 'LH', 'Data')
    endfor
    for text in ['// ScanCellType ff {', 'Pattern ScanCellType {', 'xScanCellType ff {',
          \ 'ScanCellType ff { CellIn: V { x=L; }', 'ScanCellType ff { }']
      let n = line('$') + 1
      call append('$', [gap . text, 'CellOut: V { pin=LH; }', 'IddqTestPoint;'])
      call s:Check(n+1, 'CellOut', 'Label')
      call s:Check(n+1, 'LH', 'Data')
      call s:Check(n+2, 'IddqTestPoint', 'Statement')
    endfor
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let rows = repeat(['V { pin=LH; }', 'C { bus=', '111; }'], 33)
    call setline(1, rows + ['IddqTestPoint;'])
    for n in [1, 16, 17, 32, 33]
      call s:Check(3*n-2, 'LH', 'Data')
      call s:Check(3*n, '111', 'Data')
    endfor
    call s:Check(len(rows)+1, 'IddqTestPoint', 'Statement')
    " Replay full batches of wrapped rows within a small regex budget.
    let saved_budget = &maxmempattern
    set maxmempattern=256
    try
      let lines = ['V {'] + repeat([' "abc"=0; // pins'], 15) + [' bus=LH; }']
      call setline(1, repeat(lines, 64) + ['IddqTestPoint;'])
      call s:Check(line('$'), 'IddqTestPoint', 'Statement')
      call s:Check(32*len(lines), 'LH', 'Data')
    finally
      let &maxmempattern = saved_budget
    endtry
  endfor
endfor
let &l:synmaxcol = saved_limit

" Scan annotations past the column limit keep the braced cell list active.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let rows = []
    for prefix in [repeat(' ', limit + 8), repeat('/*a*/', limit / 5 + 3),
          \ repeat('ScanLength 1; ', limit / 14 + 2)]
      for word in ['Ann', 'ANN']
        for [tail, brace] in [[' ', '{'], [' Ann {* note *} ', '{'],
              \ [' { ', ''], [' { "x" CT1; ', '']]
          call extend(rows, [prefix . 'ScanCells' . tail . word . ' {* TESSENT_PRAGMA variable',
                \ ' -pin "foo"', 'IddqTestPoint;', 'end *} ' . brace,
                \ '"w" IddqTestPoint;', '"z" IddqTestPoint;', '} ScanOut IddqTestPoint;',
                \ 'IddqTestPoint; V { x=LH; }'])
        endfor
      endfor
    endfor
    let prefix = repeat('ScanLength 1; ', limit / 14 + 2)
    call extend(rows, [prefix . 'ScanCells Ann {* first', 'TODO', 'text', '*} ANN {* second *} /* ok */',
          \ '{ "w" IddqTestPoint;', '"z" IddqTestPoint;', '} ScanOut IddqTestPoint;',
          \ 'IddqTestPoint; V { x=LH; }'])
    let example = len(rows) + 1
    call extend(rows, ['Ann {* example', prefix . 'ScanCells { ANN {* sample', 'text *}', 'IddqTestPoint;'])
    call setline(1, rows)
    for n in range(1, example - 1, 8)
      if n == example - 8
        call s:Check(n+1, 'TODO', 'Todo')
        call s:Check(n+2, 'text', 'Annotation')
      else
        call s:Check(n+1, '-pin', 'PragmaOption')
        call s:Check(n+2, 'IddqTestPoint', 'Annotation')
      endif
      call s:Check(n+4, 'IddqTestPoint', 'Name')
      call s:Check(n+5, 'IddqTestPoint', 'Name')
      call s:Check(n+6, 'ScanOut', 'Property')
      call s:Check(n+6, 'IddqTestPoint', 'Name')
      call s:Check(n+7, 'IddqTestPoint', 'Statement')
      call s:Check(n+7, 'LH', 'Data')
    endfor
    call s:Check(example+2, 'text', 'Annotation')
    call s:Check(example+3, 'IddqTestPoint', 'Statement')
  endfor
endfor
let &l:synmaxcol = saved_limit

" Clause 18 table inheritance, Design 2005 scan inheritance and clause 20 lists.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    let gap = repeat(' ', limit + 8)
    for word in ['InheritWaveformTable', 'InheritScanStructures', 'ScanIn', 'ScanOut',
          \ 'ScanMasterClock', 'ScanSlaveClock', 'ScanCells']
      enew!
      let &l:synmaxcol = limit
      setlocal syntax=stil
      syntax sync fromstart
      let lines = []
      let checks = []
      for prefix in [gap, 'ANN {* TESSENT_PRAGMA procedure *} ' . gap,
            \ repeat('/*a*/', limit / 5 + 3)]
        let head = prefix . word . ' lib.'
        call extend(lines, [head, 'IddqTestPoint;', 'IddqTestPoint; V { x=LH; }'])
        call extend(checks, [[len(lines)-1, 'IddqTestPoint', 'Name'],
              \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'LH', 'Data']])
        call extend(lines, [head . ' /* open', 'IddqTestPoint;', '', 'end */ IddqTestPoint;',
              \ 'IddqTestPoint; V { x=LH; }'])
        call extend(checks, [[len(lines)-3, 'IddqTestPoint', 'BlockComment'],
              \ [len(lines)-1, 'IddqTestPoint', 'Name'],
              \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'LH', 'Data']])
        if word =~# 'Clock$\|Cells$'
          call extend(lines, [prefix . word . ' clock_a clock_b /* list', 'TODO', '*/',
                \ 'clock_c IddqTestPoint;', 'IddqTestPoint; V { x=LH; }'])
          call extend(checks, [[len(lines)-3, 'TODO', 'Todo'],
                \ [len(lines)-1, 'IddqTestPoint', 'Name'],
                \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'LH', 'Data']])
        endif
      endfor
      if word ==# 'ScanCells'
        let prefix = repeat('ScanLength 1; ', limit / 14 + 2)
        for [tail, opening] in [[' /* open', ['end */ {']],
              \ [' /* open', ['end */ ANN {* note *} {']],
              \ [' /* open', ['end */ /* extra */ {']],
              \ [' /* open', ['end */ // extra', '{']],
              \ [' { /* open', ['end */']], [' { "one" CT1; /* open', ['end */']]]
          let todo = len(lines) + 2
          call extend(lines, [prefix . word . tail, 'TODO', ''] + opening
                \ + ['"two" IddqTestPoint;', '"three" IddqTestPoint;', '} ScanOut IddqTestPoint;',
                \ 'IddqTestPoint; V { x=LH; }'])
          call extend(checks, [[todo, 'TODO', 'Todo'],
                \ [len(lines)-3, 'IddqTestPoint', 'Name'], [len(lines)-2, 'IddqTestPoint', 'Name'],
                \ [len(lines)-1, 'ScanOut', 'Property'], [len(lines)-1, 'IddqTestPoint', 'Name'],
                \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'LH', 'Data']])
        endfor
      endif
      for opening in [gap . word . ' "first', gap . word . ' "first /*', word . gap . '"first /*']
        call extend(lines, [opening, 'IddqTestPoint;', '',
              \ 'last".Fixed;', 'IddqTestPoint; V { x=LH; }'])
        call extend(checks, [[len(lines)-3, 'IddqTestPoint', 'String'],
              \ [len(lines)-1, 'last', 'String'], [len(lines)-1, 'Fixed', 'Name'],
              \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'LH', 'Data']])
      endfor
      if word ==# 'ScanCells' && limit == 48
        let saved_budget = &maxmempattern
        set maxmempattern=256
        call setline(1, [gap . 'ScanCells /* open', 'end */ ANN {* ' . repeat('a', 10000) . ' *} {',
              \ '"one" IddqTestPoint;', '"two" IddqTestPoint;', '} ScanOut IddqTestPoint;'])
        call s:Check(2, 'ANN', 'Statement')
        call s:Check(3, 'IddqTestPoint', 'Name')
        call s:Check(4, 'IddqTestPoint', 'Name')
        call s:Check(5, 'ScanOut', 'Property')
        let &maxmempattern = saved_budget
        enew!
        let &l:synmaxcol = limit
        setlocal syntax=stil
        syntax sync fromstart
      endif
      if word ==# 'ScanOut'
        for pin in ['xyz', '"pin"', 'chip.xyz']
          call extend(lines, [gap . 'ScanOut ' . pin . ' /* open', '*/ Pseudo;',
                \ gap . 'ScanOut ' . pin . ' /* open', '*/', 'Pseudo;', 'IddqTestPoint;'])
          call extend(checks, [[len(lines)-4, 'Pseudo', 'Type'],
                \ [len(lines)-1, 'Pseudo', 'Type'], [len(lines), 'IddqTestPoint', 'Statement']])
        endfor
      endif
      call setline(1, lines)
      for check in checks
        call call(function('s:Check'), check)
      endfor
    endfor
  endfor
endfor
let &l:synmaxcol = saved_limit

" Multiline reference gaps must preserve both quoted text and the next name.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let gap = repeat(' ', limit + 8)
    let lines = []
    let checks = []
    for word in ['Selector', 'SignalGroups', 'Procedures', 'MacroDefs', 'PatternBurst',
          \ 'Timing', 'ScanStructures', 'Category', 'W', 'Call', 'ScanChain']
      for head in [gap . word, word . gap, gap . word . ' lib.',
            \ 'ANN {* TESSENT_PRAGMA procedure *} ' . gap . word . ' lib.']
        call extend(lines, [head . ' /* open', 'IddqTestPoint;', '', 'end */ IddqTestPoint;',
              \ 'IddqTestPoint; V { pin=HL; }'])
        call extend(checks, [[len(lines)-3, 'IddqTestPoint', 'BlockComment'],
              \ [len(lines)-1, 'IddqTestPoint', 'Name'],
              \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
      endfor
    endfor
    for word in ['Selector', 'SignalGroups', 'MacroDefs', 'Timing', 'Call', 'W']
      call extend(lines, [gap . word . ' "first', 'IddqTestPoint;', '',
            \ 'last".Fixed;', 'IddqTestPoint; V { pin=HL; }'])
      call extend(checks, [[len(lines)-3, 'IddqTestPoint', 'String'],
            \ [len(lines)-1, 'last', 'String'], [len(lines)-1, 'Fixed', 'Name'],
            \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
    endfor
    call extend(lines, [repeat('/*a*/', limit / 5 + 3) . 'Call lib. /* open',
          \ '', 'TODO', '*/', 'Fixed { pin=LH; } IddqTestPoint;'])
    call extend(checks, [[len(lines)-2, 'TODO', 'Todo'], [len(lines)-1, '*/', 'BlockComment'],
          \ [len(lines), 'Fixed', 'Name'], [len(lines), 'LH', 'Data'],
          \ [len(lines), 'IddqTestPoint', 'Statement']])
    for word in ['W', 'Call', 'Selector', 'Procedures']
      for opener in ['/*', gap . '/*']
        call extend(lines, [opener, gap . word . ' /* example', 'TODO', 'x', 'y',
              \ '*/ IddqTestPoint;', 'V { pin=LH; }'])
        call extend(checks, [[len(lines)-4, 'TODO', 'Todo'], [len(lines)-2, 'y', 'BlockComment'],
              \ [len(lines)-1, 'IddqTestPoint', 'Statement'], [len(lines), 'LH', 'Data']])
      endfor
      call extend(lines, [gap . word . ' "open', 'TODO;', repeat(' ', min([limit + 8, 56])) . 'end".',
            \ 'IddqTestPoint;', 'IddqTestPoint; V { pin=LH; }'])
      call extend(checks, [[len(lines)-3, 'TODO', 'String'], [len(lines)-1, 'IddqTestPoint', 'Name'],
            \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'LH', 'Data']])
    endfor
    call extend(lines, [gap . 'W "open /*', 'TODO', 'x', 'y',
          \ 'last".IddqTestPoint;', 'V { pin=LH; }'])
    call extend(checks, [[len(lines)-4, 'TODO', 'String'], [len(lines)-2, 'y', 'String'],
          \ [len(lines)-1, 'IddqTestPoint', 'Name'], [len(lines), 'LH', 'Data']])
    call setline(1, lines)
    for check in checks
      call call(function('s:Check'), check)
    endfor
  endfor
endfor
let &l:synmaxcol = saved_limit

" Split domain references in PatternExec, PatternBurst and PatList entries.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let gap = repeat(' ', limit + 8)
    let lines = []
    let checks = []
    let domains = ['SignalGroups', 'MacroDefs', 'Procedures', 'ScanStructures']
    for [owner, words, tail] in [
          \ ['PatternExec main {', ['Category', 'Selector', 'Timing', 'PatternBurst'], '}'],
          \ ['PatternBurst b {', domains, 'PatList { run; } }'],
          \ ['PatternBurst b { PatList { run {', domains, '} } }']]
      for word in words
        for header in [gap . word . ' lib."start', word . gap . '"start']
          call extend(lines, [owner, header, 'IddqTestPoint;";', tail, 'IddqTestPoint; V { pin=HL; }'])
          call extend(checks, [[len(lines)-2, 'IddqTestPoint', 'String'],
                \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
        endfor
        call extend(lines, [owner, gap . word . ' "lib', 'end".IddqTestPoint;', tail])
        call extend(checks, [[len(lines)-1, 'end', 'String'], [len(lines)-1, 'IddqTestPoint', 'Name']])
        for header in [gap . word, gap . word . ' lib.', word . gap . 'lib.',
              \ gap . word . ' /* name', 'ANN {* TESSENT_PRAGMA variable *} ' . gap . word . ' lib.']
          let target = header =~# 'name$' ? '*/ IddqTestPoint;' : 'IddqTestPoint;'
          call extend(lines, [owner, header, target, tail, 'IddqTestPoint; V { pin=HL; }'])
          call extend(checks, [[len(lines)-2, 'IddqTestPoint', 'Name'],
                \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
        endfor
      endfor
    endfor
    for head in [gap . 'Selector', gap . 'Selector lib.', gap . 'Selector /* name']
      let name = head =~# 'name$' ? '*/ IddqTestPoint' : 'IddqTestPoint'
      call extend(lines, [head, name . ' {', 'ScanEnable Typ;', '} IddqTestPoint;'])
      call extend(checks, [[len(lines)-2, 'IddqTestPoint', 'Name'],
            \ [len(lines)-1, 'ScanEnable', 'Name'], [len(lines)-1, 'Typ', 'Property'],
            \ [len(lines), 'IddqTestPoint', 'Statement']])
    endfor
    for [word, body, token] in [['SignalGroups', "ScanEnable = 'pin';", 'ScanEnable'],
          \ ['Procedures', 'IddqTestPoint { V { pin=LH; } }', 'IddqTestPoint'],
          \ ['MacroDefs', 'IddqTestPoint { V { pin=LH; } }', 'IddqTestPoint'],
          \ ['Spec', "Category slow { ScanEnable = '1ns'; }", 'ScanEnable']]
      call extend(lines, [gap . word . ' lib.', 'Fixed {', body, '} IddqTestPoint;'])
      call extend(checks, [[len(lines)-2, 'Fixed', 'Name'], [len(lines)-2, '{', 'Delimiter'],
            \ [len(lines)-1, token, 'Name'], [len(lines), 'IddqTestPoint', 'Statement']])
    endfor
    for word in ['Procedures', 'MacroDefs']
      for prefix in [gap . word, word . gap . 'lib.']
        call extend(lines, [prefix, 'IddqTestPoint { IddqTestPoint { V { pin=LH; } }' . gap . '}',
              \ 'IddqTestPoint; V { pin=HL; }'])
        call extend(checks, [[len(lines)-1, 'LH', 'Data'], [len(lines), 'IddqTestPoint', 'Statement'],
              \ [len(lines), 'HL', 'Data']])
      endfor
    endfor
    for word in ['Selector', 'SignalGroups', 'MacroDefs', 'Procedures']
      call extend(lines, [gap . word . ' lib', '; IddqTestPoint; V { pin=HL; }'])
      call extend(checks, [[len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
    endfor
    call extend(lines, [gap . 'Selector mode', '{ ScanEnable Typ; } IddqTestPoint;'])
    call extend(checks, [[len(lines), 'ScanEnable', 'Name'], [len(lines), 'Typ', 'Property'],
          \ [len(lines), 'IddqTestPoint', 'Statement']])
    for word in ['Selector', 'Spec', 'Procedures', 'MacroDefs', 'SignalGroups', 'PatternExec', 'Pattern']
      for head in [gap . word . ' "first', word . gap . '"first']
        let body = word ==# 'Selector' ? 'ScanEnable Typ;' : ''
        call extend(lines, [head, 'last" {', body, '} IddqTestPoint; V { pin=HL; }'])
        call extend(checks, [[len(lines)-2, 'last', 'String'],
              \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
        if word ==# 'Selector'
          call add(checks, [len(lines)-1, 'Typ', 'Property'])
        endif
        if word !~# '^Pattern'
          call add(checks, [len(lines)-2, '{', 'Delimiter'])
        endif
      endfor
    endfor
    call setline(1, lines)
    for check in checks
      call call(function('s:Check'), check)
    endfor
  endfor
endfor
let &l:synmaxcol = saved_limit

" Split pragma markers and kinds can cross synmaxcol before a quoted value.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let gap = repeat(' ', limit + 8)
    let lines = []
    for head in [['Ann {*', '', gap . 'TESSENT_PRAGMA variable -path "a'],
          \ ['ANN {*', ' TESSENT_PRAGMA', gap . 'variable -path "a" -pin "b'],
          \ [gap . 'ANN {*', ' ', gap . 'TESSENT_PRAGMA variable -path "a']]
      call extend(lines, head + [' -pin text" -type read *} Stop;'])
    endfor
    call setline(1, lines + ['Ann {*', gap . 'TESSENT_PRAGMA', '', ' variable -pin io *}',
          \ 'ANN {* TESSENT_PRAGMA variable "a', gap . 'TESSENT_PRAGMA text"',
          \ ' -pin io *}', 'Ann {* plain', gap . 'TESSENT_PRAGMA', ' variable -pin io *} V { x=HL; }'])
    let edge = repeat(' ', max([0, limit - 4]))
    call append(22, ['ANN {*', '', edge . 'TESSENT_PRAGMA variable -pin "a', ' -pin text" -type read *} Stop;',
          \ 'ANN {*', ' TESSENT_PRAGMA', edge . 'procedure -pin "a', ' -pin text" -type read *} Stop;',
          \ 'ANN {* TESSENT_PRAGMA variable', edge . '-path "a" -pin "b', ' -pin text" -type read *} Stop;',
          \ 'Ann {*' . gap . 'TESSENT_PRAGMA', ' procedure -type read *}'])
    for row in [4, 8, 12, 26, 30, 33]
      call s:Check(row, '-pin', 'Annotation')
      call s:Check(row, '-type', 'PragmaOption')
      call s:Check(row, 'Stop', 'Statement')
    endfor
    call s:Check(16, 'variable', 'PragmaKind')
    call s:Check(16, '-pin', 'PragmaOption')
    call s:Check(19, '-pin', 'PragmaOption')
    call s:Check(22, 'variable', 'Annotation')
    call s:Check(22, '-pin', 'Annotation')
    call s:Check(22, 'HL', 'Data')
    call s:Check(25, 'TESSENT_PRAGMA', 'Pragma')
    call s:Check(29, 'procedure', 'PragmaKind')
    call s:Check(32, '-path', 'PragmaOption')
    call s:Check(35, 'procedure', 'PragmaKind')
    call append(35, ['Ann' . gap . '{* TESSENT_PRAGMA variable -opt "foo',
          \ ' -pin text', ' -other text" -type read *} Stop;'])
    call s:Check(37, '-pin', 'Annotation')
    call s:Check(38, '-other', 'Annotation')
    call s:Check(38, '-type', 'PragmaOption')
    call s:Check(38, 'Stop', 'Statement')
    let prefix = 'Ann {* TESSENT_PRAGMA variable'
    let before = repeat(' ', max([1, limit - strlen(prefix) - 2]))
    let marker = 'Ann {* TESSENT_PRAGMA'
    let padding = repeat(' ', max([1, limit - strlen(marker) - 1]))
    call append(38, [prefix . before . '中 -pin "foo', ' -other text" -type read *} Stop;',
          \ marker . padding . '-pin "foo', ' -other text" -type read *} Stop;'])
    call s:Check(41, '-pin', 'PragmaOption')
    for row in [40, 42]
      call s:Check(row, '-other', 'Annotation')
      call s:Check(row, '-type', 'PragmaOption')
    endfor
    " Cross the 32-record batch boundary with alternating lengths.
    let rows = ['ANN {*', edge . 'TESSENT_PRAGMA variable "a', ' -pin text" -type read *}',
          \ 'Ann {*', ' TESSENT_PRAGMA', gap . 'variable "b', ' -pin text" -type read *}']
    call append(42, repeat(rows, 17) + ['Ann {* plain *} V { x=HL; }'])
    for row in [42 + 15 * 7, 42 + 16 * 7]
      call s:Check(row + 3, '-pin', 'Annotation')
      call s:Check(row + 3, '-type', 'PragmaOption')
      call s:Check(row + 7, '-pin', 'Annotation')
      call s:Check(row + 7, '-type', 'PragmaOption')
    endfor
    call s:Check(42 + 17 * 7 + 1, 'HL', 'Data')
  endfor
endfor
let &l:synmaxcol = saved_limit

" Split statement targets keep the reference role of extension names.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let gap = repeat(' ', limit + 8)
    let lines = []
    let checks = []
    let verbs = ['W', 'WaveformTable', 'ScanChain', 'Goto', 'Start', 'Stop', 'Call', 'Macro']
    if g:stil_version == 2023
      call extend(verbs, ['FreeRunningClockStart', 'FreeRunningClockStop'])
    endif
    for verb in verbs
      for head in [gap . verb, verb . gap . 'lib.', 'tag: ' . gap . verb . ' // target',
            \ 'tag /* label */ : /* next */ ' . gap . verb . ' "dom".',
            \ 'Pattern p { Loop 1 { ' . gap . verb . ' lib.',
            \ 'V { pin=LH; } ' . gap . verb . ' lib /* group */ .',
            \ 'ANN {* TESSENT_PRAGMA procedure *} ' . gap . verb . ' /* ref']
        let target = head =~# 'ref$' ? '*/ IddqTestPoint;' : 'IddqTestPoint;'
        call extend(lines, [head, target, 'IddqTestPoint; V { pin=HL; }' . (head =~# '^Pattern' ? ' } }' : '')])
        call extend(checks, [[len(lines)-1, 'IddqTestPoint', 'Name'],
              \ [len(lines), 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
      endfor
    endfor
    for verb in verbs
      call extend(lines, [gap . verb . ' "domain"', '. /* next */ IddqTestPoint;', 'IddqTestPoint;'])
      call extend(checks, [[len(lines)-1, '.', 'Delimiter'], [len(lines)-1, 'IddqTestPoint', 'Name'],
            \ [len(lines), 'IddqTestPoint', 'Statement']])
    endfor
    for verb in ['Goto', 'ScanChain', 'Call', 'Macro']
      for tail in [['end */', 'IddqTestPoint;'], ['note', 'end */ IddqTestPoint;'],
            \ ['note', 'end */', 'IddqTestPoint;']]
        call extend(lines, [gap . verb . ' lib. /* start'] + tail)
        call add(checks, [len(lines), 'IddqTestPoint', 'Name'])
      endfor
    endfor
    for verb in ['Call', 'Macro']
      for [last, first] in [['lib.', 'Fixed'], ['lib /* note', '*/ . Fixed'],
            \ ['lib.Fixed', '/* args */'], ['"lib".Fixed /* note', '*/']]
        call extend(lines, [gap . verb . ' ' . last, first . ' { pin=LH; } IddqTestPoint;'])
        if first =~# 'Fixed'
          call add(checks, [len(lines), 'Fixed', 'Name'])
        endif
        call extend(checks, [[len(lines), 'LH', 'Data'], [len(lines), 'IddqTestPoint', 'Statement']])
      endfor
    endfor
    for [start, finish] in [['ANN {*', 'TESSENT_PRAGMA procedure -x /foo *}'],
          \ ['Ann {*', 'TESSENT_PRAGMA procedure -msg "hello" *}'], ['/*', 'end ; */']]
      call extend(lines, [start, finish . gap . 'Goto lib.', 'IddqTestPoint;', 'IddqTestPoint;'])
      call extend(checks, [[len(lines)-1, 'IddqTestPoint', 'Name'], [len(lines), 'IddqTestPoint', 'Statement']])
    endfor
    for text in ['// Goto', '// fake */ Goto', 'Header { Title "*/ Goto"; }', '/* ScanChain */', 'Ann {* W *}', 'ANN {* Macro lib. *}',
          \ 'Header { Title "Call lib."; }', 'Stop;', 'W tbl; // Goto', 'V { pin=HL; }']
      call extend(lines, [gap . text, 'IddqTestPoint;'])
      call add(checks, [len(lines), 'IddqTestPoint', 'Statement'])
    endfor
    call setline(1, lines)
    for check in checks
      call call('s:Check', check)
    endfor
    let &l:synmaxcol = saved_limit
  endfor
endfor

" Termination overrides take signal expressions at burst and pattern scope.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let gap = repeat(' ', limit + 8)
    let lines = []
    let checks = []
    for prefix in ['PatternBurst pb { ', 'PatternBurst pb { PatList { run { ',
          \ 'PatternBurst pb { PatList { lib.run { SignalGroups dom; ',
          \ 'PatternBurst pb { PatList { run { /* a */ Ann {* preset *} ']
      let tail = prefix =~# 'PatList' ? '} } IddqTestPoint; } }' : '} PatList { IddqTestPoint; } }'
      for opening in [[prefix . 'Termination' . gap . '{'],
            \ [prefix . 'Termination /*' . gap . '*/ {'],
            \ [prefix . gap . 'Termination {'], [gap . prefix . 'Termination {'],
            \ [prefix . 'Termination', gap . '{'], [gap . prefix . 'Termination', gap . '{'],
            \ [prefix . 'Termination // pins', '/* note', '*/ ' . gap . '{'],
            \ [prefix . 'Termination' . gap . '{ a TerminateOff;']]
        call extend(lines, opening + ['ScanEnable TerminateHigh;', 'chip.Fixed TerminateLow;',
              \ "  'pin[3..0] + bus' TerminateUnknown;", tail,
              \ 'Pattern p { IddqTestPoint; V { a=HL; } }'])
        let first = len(lines) - 4
        call extend(checks, [[first, 'ScanEnable', 'Name'], [first, 'TerminateHigh', 'Constant'],
              \ [first+1, 'Fixed', 'Name'], [first+1, 'TerminateLow', 'Constant'],
              \ [first+2, '..', 'Operator'], [first+2, 'TerminateUnknown', 'Constant'],
              \ [first+3, '}', 'Delimiter'], [first+3, 'IddqTestPoint', 'Name'],
              \ [first+4, 'IddqTestPoint', 'Statement'], [first+4, 'HL', 'Data']])
      endfor
    endfor
    for header in ['Signals { pin In { ', 'SignalGroups { grp = pin { ']
      call extend(lines, [header . 'Termination' . gap, 'TerminateLow; DefaultState U; } }'])
      call extend(checks, [[len(lines), 'TerminateLow', 'Constant'], [len(lines), 'DefaultState', 'Property']])
    endfor
    for [left, right] in [['// ', ''], ['/* ', ' */'], ['Ann {* ', ' *}'], ['ANN {* ', ' *}'],
          \ ['Header { Title "', '"; }'], ['', ' pin TerminateHigh; }']]
      call extend(lines, [left . gap . 'Termination {' . right, 'IddqTestPoint;', 'V { pin=HL; }'])
      call extend(checks, [[len(lines)-1, 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
    endfor
    call setline(1, lines)
    for check in checks
      call call('s:Check', check)
    endfor
    let &l:synmaxcol = saved_limit
  endfor
endfor

" A jump beyond the sync window needs both the list and the entry exit.
for g:stil_version in [1999, 2023]
  for [prefix, tail] in [['', '} PatList { IddqTestPoint; } }'],
        \ ['PatList { run { ', '} } IddqTestPoint; } }']]
    for [row, token, group] in [['ScanEnable TerminateOff;', 'ScanEnable', 'Name'],
          \ ['  ScanEnable /* pin */ TerminateOff; // mode', 'ScanEnable', 'Name'],
          \ ['"chip".IO[2] TerminateUnknown;', 'TerminateUnknown', 'Constant'],
          \ ["'pin[3..0] + bus' TerminateHigh;", '..', 'Operator'],
          \ ['ANN {* TESSENT_PRAGMA procedure *} ScanEnable TerminateLow;', 'ScanEnable', 'Name']]
      enew!
      call setline(1, ['PatternBurst pb { ' . prefix . 'Termination {'] + repeat([row], 1200)
            \ + [tail, 'Pattern p { IddqTestPoint; V { pin=HL; } }'])
      setlocal synmaxcol=48 syntax=stil
      call s:Check(1201, token, group)
      call s:Check(1202, '}', 'Delimiter')
      call s:Check(1202, 'IddqTestPoint', 'Name')
      call s:Check(1203, 'IddqTestPoint', 'Statement')
      call s:Check(1203, 'HL', 'Data')
    endfor
  endfor
  for [head, tail, group] in [['/*', '} PatList { run; } } */', 'BlockComment'],
        \ ['ANN {*', '} } run; } *}', 'Annotation'],
        \ ['Header { Title "', '} PatList { run; } }"; }', 'String'],
        \ ['V { bus {', '} clk=P; }', 'Data']]
    enew!
    call setline(1, [head] + repeat(['pin TerminateOff;'], 40) + [tail, 'V { pin=HL; }'])
    setlocal synmaxcol=48 syntax=stil
    call s:Check(41, 'TerminateOff', group)
    call s:Check(43, 'HL', 'Data')
  endfor
  let &l:synmaxcol = saved_limit
endfor

" Earlier patterns, comments and hidden closing braces can share the header.
for g:stil_version in [1999, 2023]
  let gap = repeat(' ', 58)
  for head in ['PatList /*a*/ { run { ', 'PatList { /*b*/ run { ', 'PatList { run /*c*/ { ',
        \ 'PatList { first; run { ', 'PatList { ANN {* note *} run { ', 'PatList { run' . gap . '{ ']
    for close in ['} }', gap . '} }', '}' . gap . '}']
      enew!
      call setline(1, ['PatternBurst pb { ' . head . gap . 'Termination {',
            \ 'ScanEnable TerminateHigh;', close, 'IddqTestPoint; } }', 'V { pin=HL; }'])
      setlocal synmaxcol=48 syntax=stil
      syntax sync fromstart
      call s:Check(2, 'ScanEnable', 'Name')
      call s:Check(4, 'IddqTestPoint', 'Name')
      call s:Check(5, 'HL', 'Data')
    endfor
  endfor
  for opener in ['PatternBurst pb { Termination' . gap, gap . 'PatternBurst pb { PatList { run { Termination']
    for comment in ['comment */', 'comment */ pin TerminateOff;']
      enew!
      let tail = opener =~# 'PatList' ? '} } IddqTestPoint; } }' : '} PatList { IddqTestPoint; } }'
      call setline(1, [opener . ' { /* hi', comment, 'ScanEnable TerminateLow;', tail])
      setlocal synmaxcol=48 syntax=stil
      syntax sync fromstart
      call s:Check(2, 'comment', 'BlockComment')
      call s:Check(3, 'ScanEnable', 'Name')
      call s:Check(4, 'IddqTestPoint', 'Name')
    endfor
  endfor
  for [head, tail] in [['Pattern p {', '} } IddqTestPoint; }'],
        \ ['Procedures { proc {', '} } IddqTestPoint; } }'],
        \ ['Pattern p {', '} PatList { 01; } } }']]
    for offset in [0, 1200]
      enew!
      call setline(1, repeat(['//'], offset) + [head . ' V { bus {'] + repeat(['pin TerminateOff;'], 40) + [tail])
      setlocal synmaxcol=48 syntax=stil
      call s:Check(offset+41, 'TerminateOff', 'Data')
      if tail =~# 'Iddq'
        call s:Check(offset+42, 'IddqTestPoint', 'Statement')
      endif
    endfor
  endfor
  let &l:synmaxcol = saved_limit
endfor

" Split declaration headers retain a brace past the column limit.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let gap = repeat(' ', limit + 8)
    let lines = []
    let checks = []
    for [head, first, row, token, role, tail] in [
          \ ['Signals', ' a In;', 'io[3..0] InOut;', 'InOut', 'Type', '}'],
          \ ['SignalGroups', " old = 'a+b';", 'alias=IddqTestPoint;', 'IddqTestPoint', 'Name', '}'],
          \ ['SignalGroups lib."dom"', '', 'pins=bus[3..0];', '3', 'Number', '}'],
          \ ['PatternBurst pb { PatList', ' one;', 'IddqTestPoint;', 'IddqTestPoint', 'Name', '} }']]
      for opening in [[gap . '{'], ['/*' . gap . '*/ {'], ['// gap', '', gap . '{' . first],
            \ ['/* note', '*/ ' . gap . '{' . first], [' /* } */ ' . gap . '{' . first]]
        call extend(lines, [head] + opening + [row, tail, 'Pattern p { IddqTestPoint; V { a=HL; } }'])
        call extend(checks, [[len(lines)-2, token, role], [len(lines), 'IddqTestPoint', 'Statement'],
              \ [len(lines), 'HL', 'Data']])
        if head !~# '^SignalGroups'
          call add(checks, [len(lines)-1, '}', 'Delimiter'])
        endif
        if opening[0] =~# '^/\*'
          call add(checks, [len(lines)-len(opening)-2, '/*', 'BlockComment'])
        endif
      endfor
    endfor
    for prefix in [['SignalGroups', 'dom' . gap . ';'], ['Signals', gap . '{ a In; }'],
          \ ['SignalGroups', gap . '{ one = pin; }'], ['PatternBurst pb { PatList', gap . '{ one; } }']]
      call extend(lines, prefix + ['IddqTestPoint;', 'V { a=HL; }'])
      call extend(checks, [[len(lines)-1, 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
    endfor
    for [header, field] in [['Signals {', 'pin In'], ['SignalGroups {', "group = 'a+b'"],
          \ ['SignalGroups {', 'group = pin']]
      for opening in [gap . '{', '/*' . gap . '*/ {', '/* ok */' . gap . '{ ScanIn;']
        call extend(lines, [header, field, opening, 'DefaultState U;', '} }', 'V { a=HL; }'])
        call extend(checks, [[len(lines)-2, 'DefaultState', 'Property'], [len(lines), 'HL', 'Data']])
      endfor
    endfor
    call extend(lines, ['SignalGroups', 'lib."dom"' . gap . '{', 'alias=IddqTestPoint;', '}'])
    call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
    call extend(lines, ['SignalGroups {', 'alias = ', 'lib."pin"' . gap . '{', 'DefaultState U;', '} }'])
    call add(checks, [len(lines)-1, 'DefaultState', 'Property'])
    for before in ['  /* gap */ ', '  Ann {* note *} ', '  ANN {* TESSENT_PRAGMA procedure *} ']
      call extend(lines, ['PatternBurst pb { PatList', gap . '{', before . 'IddqTestPoint;', '} }'])
      call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
      call extend(lines, ['SignalGroups', 'dom /* gap */' . gap . '{', before . 'alias=IddqTestPoint;', '}'])
      call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
      call extend(lines, ['Signals {', 'pin In', gap . '{', before . 'DefaultState U;', '} }'])
      call add(checks, [len(lines)-1, 'DefaultState', 'Property'])
    endfor
    call extend(lines, ['PatternBurst pb { PatList', gap . '{', '  FreeRunning;', '} }',
          \ 'Signals', gap . '{', '  FreeRunning In;', '}',
          \ 'SignalGroups', gap . '{', '  FreeRunning = IddqTestPoint;', '}'])
    call extend(checks, [[len(lines)-9, 'FreeRunning', 'Name'], [len(lines)-5, 'FreeRunning', 'Name'],
          \ [len(lines)-1, 'IddqTestPoint', 'Name']])
    call extend(lines, ['Signals {', 'pin In', gap . '{', '  /* split', '  */ DefaultState U;', '} }'])
    call add(checks, [len(lines)-1, 'DefaultState', 'Property'])
    for text in [['  /* split', '  * note', '  */ '], ['  ANN {*', '  TESSENT_PRAGMA procedure', '  *} ']]
      for [head, row, role] in [['Signals', 'FreeRunning In;', 'Name'], ['Signals { pin In', 'DefaultState U;', 'Property']]
        call extend(lines, [head, gap . '{'] + text[:-2] + [text[-1] . row, head ==# 'Signals' ? '}' : '} }'])
        call add(checks, [len(lines)-1, matchstr(row, '^\w\+'), role])
      endfor
    endfor
    for suffix in ['', ' DefaultState U;']
      call extend(lines, ['Signals {', 'pin In', gap . '{' . suffix, '}', 'io Out;', '}'])
      call add(checks, [len(lines), '}', 'Delimiter'])
    endfor
    for suffix in ['', ' Start first;']
      call extend(lines, ['PatternBurst pb { PatList {', 'run', gap . '{' . suffix, '}', 'IddqTestPoint;', '} }'])
      call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
    endfor
    for [head, name, rest, tail] in [['Signals', 'FreeRunning', 'In;', '}'],
          \ ['SignalGroups', 'FreeRunning', '= IddqTestPoint;', '}'],
          \ ['PatternBurst pb { PatList', 'FreeRunning', ';', '} }']]
      for entry in [[name, rest], [name . ' /* pin */ ' . rest], [name . ' // pin', '  ' . rest]]
        call extend(lines, [head, gap . '{'] + entry + [tail, 'IddqTestPoint;', 'V { a=HL; }'])
        call extend(checks, [[len(lines)-len(entry)-2, name, 'Name'],
              \ [len(lines)-1, 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
        if head ==# 'Signals'
          call add(checks, [len(lines)-3, 'In;', 'Type'])
        endif
      endfor
    endfor
    call extend(lines, ['Signals {', 'clk In', gap . '{', 'FreeRunning /* clock */',
          \ "{ Period '1ns'; }", '} }'])
    call extend(checks, [[len(lines)-2, 'FreeRunning', 'Property'], [len(lines)-1, 'Period', 'Property']])
    for closer in [['  }'], ['  // note', '  }'], ['  /* end */', '}']]
      call extend(lines, ['SignalGroups {', 'group = pin', gap . '{ DefaultState U;']
            \ + closer + ['alias=IddqTestPoint;', '}'])
      call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
      call extend(lines, ['PatternBurst pb { PatList {', 'run', gap . '{ Start first;']
            \ + closer + ['IddqTestPoint;', '} }'])
      call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
    endfor
    call extend(lines, ['Signals', gap . '{', 'ScanClock', 'In;', '}', 'IddqTestPoint;', 'V { a=HL; }'])
    call extend(checks, [[len(lines)-1, 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
    call extend(lines, ['PatternBurst pb { PatList', gap . '{', 'FreeRunning', '{ Start first; }', '} }'])
    call add(checks, [len(lines)-2, 'FreeRunning', 'Name'])
    for trivia in ['// gap', '/* gap */', '']
      call extend(lines, ['PatternBurst pb { PatList', trivia, gap . '{', 'ScanClock', ';', '} }'])
      call add(checks, [len(lines)-2, 'ScanClock', 'Name'])
      if g:stil_version == 2023
        call extend(lines, ['Signals {', 'clk In', trivia, gap . '{', 'ScanClock', ';', '} }'])
        call add(checks, [len(lines)-2, 'ScanClock', 'Property'])
      endif
    endfor
    call extend(lines, ['Signals {', 'pin In // PatList', gap . '{', 'DefaultState U;', '} }'])
    call add(checks, [len(lines)-1, 'DefaultState', 'Property'])
    call setline(1, lines)
    for check in checks
      call call('s:Check', check)
    endfor
    let &l:synmaxcol = saved_limit
  endfor
endfor

" Hidden declaration braces must retain their signal and pattern lists.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let gap = repeat(' ', limit + 8)
    let lines = []
    let checks = []
    for [head, row, token, role] in [
          \ ['Signals', ' ScanCellType In; io[3..0] InOut;', 'InOut', 'Type'],
          \ ['PatList', 'IddqTestPoint;', 'IddqTestPoint', 'Name'],
          \ ['PatList', ' /* note */ IddqTestPoint;', 'IddqTestPoint', 'Name'],
          \ ['SignalGroups', 'grp=bus[7..0];', '7', 'Number'],
          \ ['SignalGroups dom', "pins = 'a+b' { DataBitCount 2; }", 'DataBitCount', 'Property'],
          \ ['SignalGroups lib."domain"', "pins = 'p[3..0]' { DefaultState D; }", 'D;', 'Event'],
          \ ['SignalGroups', 'alias = IddqTestPoint;', 'IddqTestPoint', 'Name']]
      for header in [head . gap . '{', head . ' /*' . gap . '*/ {',
            \ 'Ann {* note *}' . gap . head . ' {']
        call extend(lines, [header, row, '}', 'Pattern run { IddqTestPoint; V { a=H; } }'])
        call extend(checks, [[len(lines)-2, token, role], [len(lines), 'IddqTestPoint', 'Statement'],
              \ [len(lines), 'H;', 'Data']])
        if head !~# '^SignalGroups'
          call add(checks, [len(lines)-1, '}', 'Delimiter'])
        endif
      endfor
    endfor
    call extend(lines, ['PatternBurst pb { PatList' . gap . '{ old;', 'IddqTestPoint;', '} }'])
    call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
    call extend(lines, ['Include "pins"; Signals' . gap . '{ clk In;', 'data Out;', '}'])
    call add(checks, [len(lines), '}', 'Delimiter'])
    call extend(lines, ["SignalGroups" . gap . "{ old = 'a+b';", 'alias = IddqTestPoint;', '}'])
    call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
    call extend(lines, ['Signals' . gap . '{ pin In { DefaultState U; }', 'data Out;', '}'])
    call add(checks, [len(lines), '}', 'Delimiter'])
    call extend(lines, ['SignalGroups' . gap . "{ grp = 'a+b' { DefaultState U; }", 'alias = IddqTestPoint;', '}'])
    call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
    call extend(lines, ['PatternBurst pb { PatList' . gap . '{ old { SignalGroups dom; }', 'IddqTestPoint;', '} }'])
    call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
    for before in ['PatternBurst pb { SignalGroups dom; ', 'PatternBurst pb { PatList { one; } ']
      call extend(lines, [before . 'PatList' . gap . '{', 'IddqTestPoint;', '} }'])
      call add(checks, [len(lines)-1, 'IddqTestPoint', 'Name'])
    endfor
    call extend(lines, ['Signals {', 'pin In /* ; PatList */' . gap . '{', 'DefaultState U;', '} }'])
    call add(checks, [len(lines)-1, 'DefaultState', 'Property'])
    for prefix in ['// PatList {', '/* Signals { */', 'ANN {* SignalGroups { *}',
          \ 'SignalGroups "domain";', 'Include "defs" IfNeed SignalGroups;']
      call extend(lines, [gap . prefix, 'IddqTestPoint;', 'V { pin=HL; }'])
      call extend(checks, [[len(lines)-1, 'IddqTestPoint', 'Statement'], [len(lines), 'HL', 'Data']])
    endfor
    call setline(1, lines)
    for check in checks
      call call('s:Check', check)
    endfor
    let &l:synmaxcol = saved_limit
  endfor
endfor

" Direct jumps into signal lists need complete rows with directions.
for g:stil_version in [1999, 2023]
  for row in ['pin In;', ' vdd Supply; // power', 'aux Pseudo;', '"pad" Out;', 'io[3..0] InOut;',
        \ 'ScanCellType In; IddqTestPoint Out;', 'signal In { DefaultState U; }']
    enew!
    call setline(1, ['Signals {'] + repeat([row], 1200) + ['}', 'ANN {* TESSENT_PRAGMA procedure *}', 'V { pin=H; }'])
    setlocal syntax=stil
    call s:Check(1201, matchstr(row, '\<\%(InOut\|In\|Out\|Supply\|Pseudo\)\>'), 'Type')
    call s:Check(1202, '}', 'Delimiter')
    call s:Check(1203, 'procedure', 'PragmaKind')
    call s:Check(1204, 'H;', 'Data')
  endfor
  for [head, ending, role] in [['Ann {*', ['}', 'Signals {', '*}'], 'Annotation'],
        \ ['/*', ['}', 'SignalGroups {', '*/'], 'BlockComment'],
        \ ['Header { Title "', ['}', 'Pattern p {', '"; }'], 'String'],
        \ ['V { bus {', ['}', 'Include "file";', 'clk=P; }'], 'Data'],
        \ ['V { bus {', ['} Ann {* note *}', '}'], 'Data'],
        \ ['V { bus {', ['}', 'ANN {* TESSENT_PRAGMA procedure *}', '}'], 'Data'],
        \ ['V { bus {', ['} clk=P; }'], 'Data'], ['V { bus {', ['}', 'ANN = HL;', '}'], 'Data']]
    enew!
    call setline(1, [head] + repeat(['pin In;'], 40) + ending + ['V { a=HL; }'])
    setlocal syntax=stil
    call s:Check(41, 'In', role)
    call s:Check(line('$'), 'HL', 'Data')
  endfor
  for [head, tail, role] in [['/*', '*/', 'BlockComment'], ['Header { Title "', '"; }', 'String']]
    enew!
    call setline(1, [head] + repeat(['pin In;'], 40)
          \ + ['}', 'Pattern p {', 'Ann {*', 'demo', '*}', '}', tail, 'V { a=HL; }'])
    setlocal syntax=stil
    call s:Check(41, 'In', role)
    call s:Check(line('$'), 'HL', 'Data')
  endfor
endfor

" Hidden user declarations keep Tessent and other extension names local.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    syntax sync fromstart
    let gap = repeat(' ', limit + 8)
    let lines = []
    let checks = []
    for decl in ['UserKeywords', 'UserFunctions']
      for [prefix, first, rest] in [
            \ ['', ' tchn', 'IddqTestPoint;'],
            \ ['UserFunctions abs_min;', ' // names', '/* ; */ IddqTestPoint;'],
            \ ['UserKeywords first;', ' "a;b" // names', ' ClockRelations diepad;'],
            \ ['ANN {* TESSENT_PRAGMA procedure *}', ' /* ; */', 'Fixed IddqTestPoint;'],
            \ ['Include "path";', ' "part', 'two" IddqTestPoint;'],
            \ ['Header { }', ' lib /* split', '*/ ClockRelations tail;']]
        call extend(lines, [prefix . gap . decl . first, rest, 'Pattern p { IddqTestPoint; V { a=H; } }'])
        let name = rest =~# 'ClockRelations' ? 'ClockRelations' : 'IddqTestPoint'
        call extend(checks, [[len(lines)-1, name, 'Name'], [len(lines), 'IddqTestPoint', 'Statement'],
              \ [len(lines), 'H;', 'Data']])
      endfor
      for prefix in ['', gap]
        call extend(lines, [prefix . decl . ' "wrapped', repeat('a', limit + 8) . '";', 'IddqTestPoint;'])
        call extend(checks, [[len(lines)-1, 'aaa', 'String'], [len(lines), 'IddqTestPoint', 'Statement']])
      endfor
      call extend(lines, [decl . ' tchn // comment' . gap . '";', 'IddqTestPoint;'])
      call add(checks, [len(lines), 'IddqTestPoint', 'Name'])
      call extend(lines, [decl, ' "' . repeat('x', limit + 8) . '; // tail"', 'IddqTestPoint;'])
      call add(checks, [len(lines), 'IddqTestPoint', 'Name'])
      for prefix in [[decl . ' "foo"'], [decl, ' "foo"'], ['Header { } ' . decl . ' "foo"']]
        let prefix[-1] .= ' // comment' . gap . '";'
        call extend(lines, prefix + ['IddqTestPoint;'])
        call add(checks, [len(lines), 'IddqTestPoint', 'Name'])
      endfor
      call extend(lines, [gap . decl . ' tchn /* start', 'note', '*/ IddqTestPoint;'])
      call extend(checks, [[len(lines)-1, 'note', 'BlockComment'], [len(lines), 'IddqTestPoint', 'Name']])
      for suffix in ['// ' . decl, '/* ' . decl . ' */', 'Ann {* ' . decl . ' *}', decl . ' tchn;']
        call extend(lines, [gap . suffix, 'IddqTestPoint;'])
        call add(checks, [len(lines), 'IddqTestPoint', 'Statement'])
      endfor
    endfor
    call setline(1, lines)
    for check in checks
      call call('s:Check', check)
    endfor
    let &l:synmaxcol = saved_limit
  endfor
endfor

" Hidden Include starts must retain the same IfNeed roles as visible ones.
for g:stil_version in [1999, 2023]
  enew!
  let lines = []
  let checks = []
  let gap = repeat(' ', 56)
  for kind in split('STIL Header Signals SignalGroups ScanStructures Spec Selector Timing PatternBurst PatternExec Procedures MacroDefs Pattern Include UserKeywords UserFunctions Ann')
    let role = kind ==# 'Ann' ? 'Statement'
          \ : index(['Include', 'UserKeywords', 'UserFunctions'], kind) >= 0 ? 'Include' : 'Block'
    call extend(lines, ['V { pin=H;' . gap . 'Include "path" IfNeed', kind . '; clk=P; }'])
    call extend(checks, [[len(lines), kind, role], [len(lines), 'P;', 'Data']])
  endfor
  for [head, first, rest, tail, token, role] in [
        \ ['Signals {', 'Include', '"pins" IfNeed Signals;', 'pin In; }', 'In;', 'Type'],
        \ ['Signals {', 'Include "fi', 'le" IfNeed Spec;', 'pin In; }', 'In;', 'Type'],
        \ ['V {', 'Include "a" /* note', '*/ IfNeed Pattern;', 'clk=P; }', 'P;', 'Data'],
        \ ['ScanCells {', 'Include "a".', '"b" IfNeed Spec;', '"ff" CT1; }', 'CT1', 'Name'],
        \ ['Selector sel {', 'Include "a" // file', 'IfNeed Timing;', 't1 Max; }', 'Max', 'Property'],
        \ ['V { a=' . repeat('0', 64) . ';', 'Include /* c */ "a"', 'IfNeed Pattern;', 'clk=P; }', 'P;', 'Data']]
    call extend(lines, [head . gap . first, rest, tail])
    call extend(checks, [[len(lines)-1, 'IfNeed', 'Include'], [len(lines), token, role]])
  endfor
  call extend(lines, ['Selector sel {' . gap . 'Include "a" IfNeed // kind', 'UserKeywords;', 't Max; }'])
  call add(checks, [len(lines), '}', 'Delimiter'])
  call extend(lines, ['Selector sel {' . gap . 'Include "a" IfNeed /* kind', '*/ Spec;', 't Max; }'])
  call add(checks, [len(lines), '}', 'Delimiter'])
  call extend(lines, ['V { a=' . repeat('0', 64) . '; Include "a" IfNeed /* kind', '*/ Spec; clk=P; }'])
  call extend(checks, [[len(lines), 'Spec', 'Block'], [len(lines), 'P;', 'Data']])
  call extend(lines, ['Selector sel {' . gap . '} // Include "pins" IfNeed', 'UserKeywords CUSTOM;'])
  call add(checks, [len(lines), 'UserKeywords', 'Include'])
  call extend(lines, ['Selector sel { t Max;' . gap . '} // Include "x" IfNeed',
        \ 'CUSTOM; Pattern run { V { x=H; } }'])
  call extend(checks, [[len(lines), 'Pattern', 'Block'], [len(lines), 'H;', 'Data']])
  for [opener, closer] in [['V { ANN {* a', '*}'], ['V { /* note', 'end */'], ['V { Include "first', 'part";']]
    call extend(lines, [opener, closer . gap . 'Include "one"', 'IfNeed Pattern; pin=H; }'])
    call extend(checks, [[len(lines), 'IfNeed', 'Include'], [len(lines), 'Pattern', 'Block']])
  endfor
  for suffix in ['// Include "x"', '/* Include "x" */', 'ANN {* Include "x" *}', 'a=Include']
    call extend(lines, ['V {' . gap . suffix, 'IfNeed Signals; }'])
    call add(checks, [len(lines), 'IfNeed', 'Data'])
  endfor
  call setline(1, lines)
  setlocal synmaxcol=48 syntax=stil
  syntax sync fromstart
  for check in checks
    call call('s:Check', check)
  endfor
  " Widely spaced comments must not trigger Include recovery per pair.
  enew!
  let row = repeat('x=LH; /*' . repeat('x', 32) . '*/', 65)
  call setline(1, ['V {', row, row, 'pin=P; }'])
  setlocal synmaxcol=3000 syntax=stil
  syntax sync fromstart
  call s:Check(4, 'P;', 'Data')
  let &l:synmaxcol = saved_limit
endfor

" Direct jumps into timing tables beyond the normal synchronization window.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    for [head, row, token, role, tail] in [
          \ ['Waveforms {', " pin { 01 { '2ns' D/U; } }", '01', 'WaveformChar', ['}']],
          \ ['Waveforms {', " chip.bus[-2] data { LH { '2ns' L/H; } } // data", 'LH', 'WaveformChar', ['}']],
          \ ['Waveforms {', " 'a+b' { H { '2ns' H; } L { '3ns' L; } }", 'L {', 'WaveformChar', ['}']],
          \ ['Waveforms {', " pin { 01 { '2ns' ForceDown/ForceUp; } }", '01', 'WaveformChar', ['}']],
          \ ['Waveforms {', " pin { D { '2ns' pulse; } } /* pin */", 'D {', 'WaveformChar', ['}']],
          \ ['Waveforms { pin {', " W { '2ns' ForceDown; } /* edge */", 'W', 'WaveformChar', ['}', '}']],
          \ ['SubWaveforms {', " reset: Duration '4ns' { '2ns' V; } /* note */", 'Duration', 'Property', ['}']],
          \ ['Waveforms { pin {', " LH { '2ns' L/H; }", 'LH', 'WaveformChar',
          \  ['}', " next { 01 { '1ns' D/U; } }", '}']],
          \ ['Waveforms { pin { 01 {', " '2ns' S[0];", 'S[', 'Name',
          \  ['}', " LH { '3ns' L/H; }", '}', " next { 01 { '1ns' D/U; } }", '}']],
          \ ['SubWaveforms { pulse: Duration ''9ns'' {', " '2ns' S[0];", 'S[', 'Event',
          \  ['}', " tap: Duration '8ns' { '1ns' H; }", '}']],
          \ ['Waveforms { pin { 01 {', " '1ns' \\r4 pulse[#]; '2ns' D/U;", '\r4', 'Flag',
          \  ['}', " LH { '3ns' L/H; }", '}', " next { 01 { '1ns' D/U; } }", '}']],
          \ ['SubWaveforms {', " pulse: Duration '4ns' { '2ns' S[0]; }", 'S[', 'Event', ['}']]]
      enew!
      call setline(1, [head] + repeat([row], 1200) + tail
            \ + ['ANN {* TESSENT_PRAGMA variable x *}', 'V { pin=LH; } Stop;'])
      let &l:synmaxcol = limit
      setlocal syntax=stil
      call s:Check(1201, token, role)
      call s:Check(1201, '2ns', 'Unit')
      if role ==# 'Flag'
        call s:Check(1201, '#', 'Substitution')
        call s:Check(1203, 'LH', 'WaveformChar')
      endif
      if head =~# '^SubWaveforms' && len(tail) > 1
        call s:Check(1203, 'tap', 'Label')
      elseif len(tail) > 2
        call s:Check(line('$') - 3, '01', 'WaveformChar')
      endif
      call s:Check(line('$') - 2, '}', 'Delimiter')
      call s:Check(line('$') - 1, 'variable', 'PragmaKind')
      call s:Check(line('$'), 'LH', 'Data')
      call s:Check(line('$'), 'Stop', 'Statement')
    endfor
    for [head, row, token, role] in [['Pattern p {', " V { 'a+b'=LH; }", 'V', 'Statement'],
          \ ['Pattern p {', " C { 'a+b' = LH; }", 'LH', 'Data'],
          \ ['PatternBurst p {', " Termination { 'a+b' TerminateHigh; }", 'Termination', 'Property'],
          \ ['SubWaveforms { pulse: Duration ''9ns'' {', " '1ns' S[0];", 'S[', 'Event']]
      enew!
      call setline(1, [head] + repeat([row], 40) + ['}'])
      let &l:synmaxcol = limit
      setlocal syntax=stil
      call s:Check(41, token, role)
    endfor
  endfor
  " Text around an embedded table can include stray quotes. Comments
  " can also separate a closing quote from the next direction.
  for [head, tail, role] in [['Ann {*', [' text "', '*}'], 'Annotation'],
        \ ['/*', [' text "', '*/'], 'BlockComment'],
        \ ['Signals { "', ['" /* gap */ In; }'], 'String'],
        \ ['Signals { "', ['" // gap', ' In; }'], 'String']]
    enew!
    call setline(1, [head] + repeat([" pin { 01 { '2ns' D/U; } }"], 20) + tail)
    setlocal synmaxcol=48 syntax=stil
    call s:Check(21, '01', role)
  endfor
  for [head, close, role] in [['Ann {*', '*}', 'Annotation'], ['ANN {* TESSENT_PRAGMA variable x', '*}', 'Annotation'],
        \ ['/*', '*/', 'BlockComment'], ['Signals { "', '" In; }', 'String'],
        \ ['Header { Title "', '"; }', 'String'], ['ScanCells "', '";', 'String']]
    for row in [" pin { 01 { '2ns' D/U; } }", " pulse: Duration '4ns' { '2ns' V; }",
          \ " LH { '2ns' L/H; }", " '2ns' \\r4 pulse[#];"]
      enew!
      call setline(1, [head] + repeat([row], 20) + [close, 'V { a=H; }'])
      setlocal synmaxcol=48 syntax=stil
      call s:Check(21, '2ns', role)
      call s:Check(23, 'H;', 'Data')
    endfor
  endfor
endfor
let &l:synmaxcol = saved_limit

" Cold jumps into serial scan data and inverted Tessent cell records.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    for [head, row, tail, token, role] in [
          \ ['Call shift_one', ' 01', ' LH; clk=P; } Stop;', '01', 'Data'],
          \ ['Macro load', ' 10 LH', ' ; chip.clk[0]=P; } Stop;', 'LH', 'Data'],
          \ ['Call shift_one', ' \r4 01', ' 01; @20 clk=DU; } Stop;', '\r4', 'Flag'],
          \ ['Macro load', ' \hLHX 5821940559', ' ; } Stop;', 'LHX', 'WaveformChar'],
          \ ['Call load', ' 01 // bits', ' ; "clk"=P; } Stop;', '01', 'Data'],
          \ ['Call load', ' 01', ' 01 /* end */ ; clk=P; } Stop;', '01', 'Data'],
          \ ['V', ' 01 /* data */ LH', ' HL; clk=P; } Stop;', 'LH', 'Data']]
      enew!
      call setline(1, ['Pattern p {', head . ' { si='] + repeat([row], 1200) + [tail, '}'])
      let &l:synmaxcol = limit
      setlocal syntax=stil
      call s:Check(1202, token, role)
      call s:Check(1203, ';', 'Operator')
      if tail =~# 'clk'
        call s:Check(1203, 'clk', tail =~# '"' ? 'String' : 'Name')
        if tail =~# '@'
          call s:Check(1203, 'DU', 'Event')
        else
          call s:Check(1203, 'P;', 'Data')
        endif
      endif
      call s:Check(1203, 'Stop', 'Statement')
    endfor
    for [head, role] in [['Call load { si=', 'Data'], ['Call load { @10 si=', 'Event']]
      enew!
      call setline(1, [head] + repeat([' LH'], 40) + [' DU; clk=P; } Stop;'])
      let &l:synmaxcol = limit
      setlocal syntax=stil
      call s:Check(41, 'LH', role)
      call s:Check(42, 'DU', role)
      call s:Check(42, 'P;', 'Data')
    endfor
    for following in [[' V { data=H; } Stop;'], [' ScanChain active;'],
          \ [' ANN {* TESSENT_PRAGMA variable x *}', ' V { data=H; } Stop;']]
      enew!
      call setline(1, ['Pattern p {', 'Call shift_one { si='] + repeat([' 0101'], 1200)
            \ + [' ;', ' }'] + following)
      let &l:synmaxcol = limit
      setlocal syntax=stil
      call s:Check(1202, '0101', 'Data')
      call s:Check(1203, ';', 'Operator')
      if following[-1] =~# 'Stop'
        call s:Check(line('$'), 'H;', 'Data')
      endif
    endfor
    " Two braces alone cannot distinguish a final assignment from a
    " wrapped multi-bit value. Replay the opener when it is in range.
    for [head, tail, role] in [['Call shift_one { si=', '}', 'stilOperator'],
          \ ['V { bus {', '} Stop;', ''], ['V { bus {', 'clk=P; } Stop;', ''],
          \ ['V { bus {', '@20 clk=DU; } Stop;', '']]
      enew!
      let nrows = tail =~# 'clk' ? 1200 : 40
      call setline(1, ['Pattern p {', head] + repeat([' 01'], nrows) + [' HL; }', tail])
      let &l:synmaxcol = limit
      setlocal syntax=stil
      call s:Check(nrows + 2, '01', 'Data')
      call assert_equal(role, synIDattr(synID(nrows + 3, 4, 1), 'name'))
      if head =~# '^V'
        call s:Check(nrows + 4, '}', 'Delimiter')
        call s:Check(nrows + 4, 'Stop', 'Statement')
      endif
      if tail =~# 'clk'
        call s:Check(nrows + 4, 'clk', 'Name')
        if tail =~# '@'
          call s:Check(nrows + 4, 'DU', 'Event')
        else
          call s:Check(nrows + 4, 'P;', 'Data')
        endif
      endif
    endfor
    for prefix in [' ! ', ' ']
      enew!
      call setline(1, ['ScanCells {'] + repeat([prefix . '"ff" IddqTestPoint;'], 1200)
            \ + [' } ScanIn si;', 'IddqTestPoint;'])
      let &l:synmaxcol = limit
      setlocal syntax=stil
      call s:Check(1201, 'Iddq', 'Name')
      if prefix =~# '!'
        call s:Check(1201, '!', 'Operator')
      endif
      call s:Check(1202, 'ScanIn', 'Property')
      call s:Check(1203, 'Iddq', 'Statement')
    endfor
  endfor
  for [head, endmark, role] in [['Ann {*', '*}', 'Annotation'],
        \ ['ANN {* TESSENT_PRAGMA variable x', '*}', 'Annotation'],
        \ ['/*', '*/', 'BlockComment'], ['Signals { "', '" In; }', 'String']]
    if role !=# 'Annotation'
      enew!
      call setline(1, [head] + repeat([' 01'], 40) + [' ; } V { p=H; } Ann {* note *}', endmark])
      setlocal synmaxcol=48 syntax=stil
      call s:Check(41, '01', role)
    endif
    for sample in [[' 01', ' 01; clk=P; } Stop;'], [' \r4 01', ' ; } Stop;'],
          \ [' 01', ' ; } V { pin=H; }'], [' 01', ' ; pin=H; } V { q=X; }'],
          \ [' 01', ' ; } V { p=H; } V { q=X; }'], [' 01', ' ; } pin=X; } V { p=H; }'],
          \ [' 01', ' ; clk=P; }', 'V { p=H; }'], [' 01', ' ; } Stop;', 'V { q=X; }'],
          \ [' ! "ff" IddqTestPoint;', ' } ScanIn si;', ' } ScanChain c2 { ScanLength 1; }'],
          \ [' "ff" IddqTestPoint;', ' } ScanIn si;', ' V { pin=H; }'],
          \ [' "ff" CT1;', ' } ScanIn si;']]
      if role ==# 'String' && sample[0] =~# '"' | continue | endif
      enew!
      call setline(1, [head] + repeat([sample[0]], 40) + sample[1:] + [endmark])
      setlocal synmaxcol=48 syntax=stil
      call s:Check(41, sample[0][1:2], role)
      if sample[0] =~# '"'
        enew!
        call setline(1, [head] + repeat([sample[0]], 40) + [sample[0] . ' // ' . endmark])
        setlocal synmaxcol=48 syntax=stil
        call s:Check(41, sample[0][1:2], role)
      endif
    endfor
  endfor
  enew!
  call setline(1, ['ScanCells'] + repeat([' LH'], 40) + [' HL; ScanIn si;'])
  setlocal synmaxcol=48 syntax=stil
  call s:Check(41, 'LH', 'Name')
  call s:Check(42, 'ScanIn', 'Property')
endfor
let &l:synmaxcol = saved_limit

" Pattern data and targets can start beyond the column limit.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    let gap = repeat(' ', 60)
    for head in ['V', 'Vector', 'Condition', 'C', 'Call load', 'Macro load']
      call s:Example([head . ' { bus' . gap . '{', ' LH; \h01 F;', ' \r3 HL; #; %;',
            \ ' } pin=01; } Stop;'], [[1, 'LH', 'Data'], [1, '\h', 'Flag'],
            \ [1, '01', 'WaveformChar'], [1, 'F', 'Data'], [2, '\r3', 'Flag'],
            \ [2, '#', 'Substitution'], [2, '%', 'Substitution'],
            \ [3, '01', 'Data'], [3, 'Stop', 'Statement']])
      call s:Example([head . ' { a=H;' . gap . 'bus { 01;', ' ANN {* TESSENT_PRAGMA vector_set sample *}',
            \ ' V; Ann; LH; } @20 { pin=DU; } } Stop;'],
            \ [[1, 'vector_set', 'PragmaKind'], [2, 'V', 'Data'], [2, 'Ann', 'Data'],
            \ [2, 'LH', 'Data'], [2, 'DU', 'Event'], [2, 'Stop', 'Statement']])
      call s:Example([head . gap . '{', ' pin=X; } Stop;'],
            \ [[1, 'pin', 'Name'], [1, 'X', 'Data'], [1, 'Stop', 'Statement']])
      call s:Example([head . gap . '{ /* note', ' */', ' pin=X; } Stop;'],
            \ [[1, '*/', 'BlockComment'], [2, 'pin', 'Name'], [2, 'X', 'Data'], [2, 'Stop', 'Statement']])
      call s:Example(['V { a' . gap . '=01; } ' . head . ' {', ' pin=X; } Stop;'],
            \ [[1, 'X', 'Data'], [1, 'Stop', 'Statement']])
      call s:Example(['V { a=H; }' . gap . head . ' { b=L;', ' pin=X; } Stop;'],
            \ [[1, 'X', 'Data'], [1, 'Stop', 'Statement']])
      call s:Example(['V { a=H; }' . gap . head . ' {', ' @20 pin=DU; } Stop;',
            \ 'V { a=H; }' . gap . head . ' {', 'ANN {* TESSENT_PRAGMA vector_set v *}',
            \ ' pin=X; } Stop;'], [[1, 'DU', 'Event'], [1, 'Stop', 'Statement'],
            \ [3, 'vector_set', 'PragmaKind'], [4, 'X', 'Data'], [4, 'Stop', 'Statement']])
      call s:Example([head . ' { Fixed' . gap . '{', ' LH; \h01 FF; } pin=X; } Stop;'],
            \ [[1, 'FF', 'Data'], [1, 'X', 'Data'], [1, 'Stop', 'Statement']])
      call s:Example([head . ' { bus' . gap . '{ /* words', ' end */',
            \ ' LH; \d01 3; } pin=X; } Stop;'], [[1, 'end', 'BlockComment'],
            \ [2, '3', 'Data'], [2, 'X', 'Data'], [2, 'Stop', 'Statement']])
    endfor
    for cmd in ['Call', 'Macro']
      call s:Example([cmd . gap . 'lib.', ' IddqTestPoint { pin=X; } Stop;'],
            \ [[1, 'Iddq', 'Name'], [1, 'X', 'Data'], [1, 'Stop', 'Statement']])
    endfor
    for cmd in ['ScanChain', 'Goto', 'W', 'WaveformTable']
      call s:Example([cmd . gap . 'lib.', ' IddqTestPoint; Stop;'],
            \ [[0, cmd, 'Statement'], [1, 'Iddq', 'Name'], [1, 'Stop', 'Statement']])
    endfor
    for prefix in ['"label one": V { a', 'V { a=H; } V { a', 'lib.loop1: Call load { a']
      call s:Example([prefix . gap . '{', 'HL; LH; } pin=X; } Stop;'],
            \ [[1, 'LH', 'Data'], [1, 'X', 'Data'], [1, 'Stop', 'Statement']])
    endfor
    call s:Example(['label: V { a=' . gap . '\e', 'DU; pin=X; } Stop;'],
          \ [[1, 'DU', 'Event'], [1, 'X', 'Data'], [1, 'Stop', 'Statement']])
    call s:Example(['W ' . gap . '"lib', ' table"; Stop;',
          \ 'Macro ' . gap . '"lib', ' name".load { pin=X; } Stop;'],
          \ [[1, 'table', 'String'], [1, 'Stop', 'Statement'], [3, 'name', 'String'],
          \ [3, 'load', 'Name'], [3, 'X', 'Data'], [3, 'Stop', 'Statement']])
    call s:Example(['V { bus=' . repeat('LH', 40) . ';bus2 {', ' LX; HL; } endPin=X; } Stop;',
          \ 'Call' . gap . '/* note */ lib.', ' IddqTestPoint { pin=X; } Stop;'],
          \ [[1, 'HL', 'Data'], [1, 'X', 'Data'], [1, 'Stop', 'Statement'],
          \ [3, 'Iddq', 'Name'], [3, 'X', 'Data'], [3, 'Stop', 'Statement']])
    let saved_budget = &maxmempattern
    set maxmempattern=256
    call s:Example(['W ' . gap . repeat('lib.', 1024), ' IddqTestPoint; Stop;'],
          \ [[1, 'IddqTestPoint', 'Name'], [1, 'Stop', 'Statement']])
    call s:Example(['V { a=' . gap . '\W' . repeat('q.', 10000), ' pin[0] LH; } Stop;'],
          \ [[1, 'pin', 'Name'], [1, 'LH', 'Data'], [1, 'Stop', 'Statement']])
    let &maxmempattern = saved_budget
    call s:Example(['V { a' . gap . '= \Wchip.', ' IddqTestPoint HL; pin=X; } Stop;',
          \ 'V { a' . gap . '= \e', ' UDZ; pin=X; } Stop;'],
          \ [[1, 'Iddq', 'Name'], [1, 'HL', 'Data'], [1, 'X', 'Data'],
          \ [3, 'UDZ', 'Event'], [3, 'X', 'Data']])
    call s:Example(['V { a' . gap . ':= (', ' count + 1); pin=X; } Stop;'],
          \ [[1, 'count', 'Name'], [1, '1', 'Number'], [1, 'X', 'Data']])
    call s:Example(['V { a=' . gap . '\W', 'IddqTestPoint[-1..0] HL; pin=X; } Stop;',
          \ 'V { a' . gap . '= \Wlib. /* read', ' */', 'bus[0] LH; pin=X; } Stop;'],
          \ [[1, 'Iddq', 'Name'], [1, '..', 'Operator'], [1, 'HL', 'Data'],
          \ [3, '*/', 'BlockComment'], [4, 'bus', 'Name'], [4, 'LH', 'Data']])
    call s:Example(['V { a' . repeat(' ', 42) . '= \m\Wlib.', 'bus[0] LH; pin=X; } Stop;',
          \ 'V { ' . repeat(' ', 34) . '@20 { io=U; } bus {', ' HL; \h01 FF; } pin=X; } Stop;'],
          \ [[0, '=', 'Operator'], [1, 'bus', 'Name'], [1, 'LH', 'Data'],
          \ [3, 'HL', 'Data'], [3, 'FF', 'Data'], [3, 'Stop', 'Statement']])
    call s:Example(['V { bus {'] + repeat([' LH; \h01 FF; \r2 HL;'], 33)
          \ + [' Ann', ' {* TESSENT_PRAGMA vector_set sample *}', ' LH; } pin=X; } Stop;'],
          \ [[32, 'FF', 'Data'], [33, '\r2', 'Flag'], [34, 'Ann', 'Statement'],
          \ [35, 'vector_set', 'PragmaKind'], [36, 'X', 'Data'], [36, 'Stop', 'Statement']])
  endfor
endfor
let &l:synmaxcol = saved_limit

" Scan fields after long statements must retain their operand context.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    let gap = repeat(' ', 60)
    for field in ['ScanCells', 'ScanMasterClock', 'ScanSlaveClock']
      call s:Example(['ScanLength 2;' . gap . field, ' ScanEnable IddqTestPoint;',
            \ ' ScanInversion 1;', 'IddqTestPoint;'],
            \ [[1, 'ScanEnable', 'Name'], [1, 'IddqTestPoint', 'Name'],
            \  [2, 'ScanInversion', 'Property'], [3, 'IddqTestPoint', 'Statement']])
      call s:Example(['ScanLength 2;' . gap . field . ' chip.a /* name */',
            \ ' IddqTestPoint;', ' ScanIn si;'], [[1, 'IddqTestPoint', 'Name'], [2, 'ScanIn', 'Property']])
    endfor
    call s:Example(['ScanLength 2;' . gap . 'ScanCells {', ' "a" IddqTestPoint;',
          \ ' ! chip.ff[-1]', ' CT1;', ' ANN {* TESSENT_PRAGMA bit_variable x *}',
          \ ' } ScanOut so;', 'IddqTestPoint;'],
          \ [[1, 'IddqTestPoint', 'Name'], [2, '!', 'Operator'], [2, '-', 'Operator'],
          \ [3, 'CT1', 'Name'], [4, 'bit_variable', 'PragmaKind'],
          \ [5, 'ScanOut', 'Property'], [6, 'IddqTestPoint', 'Statement']])
    for field in ['ScanIn', 'ScanOut']
      call s:Example([field . gap . 'chip.', ' IddqTestPoint;',
            \ 'ScanLength 2;' . gap . field . ' chip.', ' Fixed;', 'IddqTestPoint;'],
            \ [[0, field, 'Property'], [1, 'IddqTestPoint', 'Name'],
            \  [3, 'Fixed', 'Name'], [4, 'IddqTestPoint', 'Statement']])
    endfor
    call s:Example(['ScanCells {', ' "a" CT1;' . gap . '} ScanMasterClock',
          \ ' ScanEnable clk;', ' ScanInversion 1;'], [[2, 'ScanEnable', 'Name'],
          \ [3, 'ScanInversion', 'Property']])
    call s:Example(['ScanCells a' . gap . '; ScanIn si; ScanMasterClock',
          \ 'IddqTestPoint;', 'ScanLength 2;' . gap . 'ScanCells', ' ANN {* note *} {',
          \ ' "ff" IddqTestPoint;', ' } ScanOut so;'], [[1, 'IddqTestPoint', 'Name'],
          \ [3, 'note', 'Annotation'], [4, 'IddqTestPoint', 'Name'], [5, 'ScanOut', 'Property']])
    call s:Example(['ScanLength 2; //' . gap . 'ScanCells', 'IddqTestPoint;',
          \ 'ScanIn "pin' . gap . 'ScanMasterClock";', 'IddqTestPoint;'],
          \ [[1, 'IddqTestPoint', 'Statement'], [3, 'IddqTestPoint', 'Statement']])
    call s:Example(['ScanLength 2;' . gap . 'ScanCells { "a" CT1; ANN {* note *}',
          \ '"b" IddqTestPoint;', ' } ScanOut so;',
          \ 'ScanLength 1;' . gap . 'ScanCells { "a" CT1; } ScanMasterClock',
          \ 'IddqTestPoint;', ' ScanInversion 0;'], [[1, 'IddqTestPoint', 'Name'],
          \ [2, 'ScanOut', 'Property'], [4, 'IddqTestPoint', 'Name'], [5, 'ScanInversion', 'Property']])
    for note in ['// hello', '/* hello */', 'ANN {* hello *}', 'Ann {* hello *}']
      call s:Example(['ScanLength 2;' . gap . 'ScanCells {', note,
            \ '"a" CT1;', '"b" IddqTestPoint;', '} ScanOut so;'],
            \ [[3, 'IddqTestPoint', 'Name'], [4, 'ScanOut', 'Property']])
    endfor
    call s:Example(['ScanOut' . gap . 'chip.', ' IddqTestPoint Pseudo;',
          \ 'ScanOut' . gap . 'chip.', ' IddqTestPoint', ' Pseudo;'],
          \ [[1, 'Iddq', 'Name'], [1, 'Pseudo', 'Type'], [3, 'Iddq', 'Name'], [4, 'Pseudo', 'Type']])
    call s:Example(['ScanLength 2;' . gap . 'ScanIn chip.', '/* pin */ IddqTestPoint;',
          \ 'ScanLength 2;' . repeat(' ', 34) . 'ScanCells /* split', ' */ IddqTestPoint;'],
          \ [[1, 'Iddq', 'Name'], [2, 'ScanCells', 'Property'], [3, 'Iddq', 'Name']])
    call s:Example(['ScanOut' . gap . 'chip.', '/* pin */ IddqTestPoint Pseudo;',
          \ 'ScanLength 2;' . gap . 'ScanMasterClock "start', ' end" IddqTestPoint;',
          \ ' ScanInversion 1;'], [[1, 'pin', 'BlockComment'], [1, 'Iddq', 'Name'],
          \ [1, 'Pseudo', 'Type'], [3, 'end', 'String'], [3, 'Iddq', 'Name'],
          \ [4, 'ScanInversion', 'Property']])
    call s:Example(['ScanLength 2;' . gap . 'ScanCells /* split', ' */ {',
          \ ' "a" IddqTestPoint;', ' } ScanIn si;'], [[1, '*/', 'BlockComment'],
          \ [2, 'Iddq', 'Name'], [3, 'ScanIn', 'Property']])
    call s:Example(['ScanLength 2;' . gap . 'ScanCells { ANN {* start', ' end *}',
          \ ' "a" IddqTestPoint;', ' } ScanOut so;', 'ScanLength 2;' . gap . 'ScanSlaveClock /* pins',
          \ ' */ IddqTestPoint;'], [[1, 'end', 'Annotation'], [2, 'Iddq', 'Name'],
          \ [3, 'ScanOut', 'Property'], [5, 'Iddq', 'Name']])
    if limit
      let saved_budget = &maxmempattern
      set maxmempattern=256
      call s:Example(['ScanLength 2;' . gap . 'ScanCells { /* ' . repeat('x', 10000),
            \ ' */', ' "ff" IddqTestPoint;', ' } ScanOut so;'],
            \ [[2, 'Iddq', 'Name'], [3, 'ScanOut', 'Property']])
      let &maxmempattern = saved_budget
    endif
  endfor
  " A cold jump can land more than 1024 lines from the opening brace.
  for row in [[' "a"', ' CT1;'], [' ! "a" /* cell */', ' CT1; // type'], [' "a" CT1; "b"', ' CT2;']]
    enew!
    call setline(1, ['ScanCells {'] + repeat(row, 600)
          \ + [' "last" IddqTestPoint;', '} ScanOut so;', 'IddqTestPoint;'])
    setlocal syntax=stil
    call s:Check(line('$') - 2, 'Iddq', 'Name')
    call s:Check(line('$') - 1, 'ScanOut', 'Property')
    call s:Check(line('$'), 'Iddq', 'Statement')
  endfor
endfor
let &l:synmaxcol = saved_limit

" Spec boundaries can fall beyond synmaxcol at all three nesting levels.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    let gap = repeat(' ', 60)
    call s:Example(['Selector mode' . gap . '{ ANN {* note *}', ' Fixed Max;', ' ScanEnable Typ;', '}',
          \ 'PatternExec main { Selector mode; Category slow;', ' Timing t; }'],
          \ [[0, 'mode', 'Name'], [1, 'Max', 'Property'], [2, 'ScanEnable', 'Name'],
          \  [2, 'Typ', 'Property'], [3, '}', 'Delimiter'], [4, 'mode', 'Name'],
          \  [4, 'slow', 'Name'], [5, 'Timing', 'Block']])
    call s:Example(['Spec m' . gap . '{', ' Variable Fixed {', " slow = '1ns';", ' }', '}'],
          \ [[1, 'Variable', 'Property'], [1, 'Fixed', 'Name'], [2, '1ns', 'Unit'],
          \  [3, '}', 'Delimiter'], [4, '}', 'Delimiter']])
    call s:Example(['Spec {', ' Category "a}b" /* { */' . gap . '{', ' Fixed' . gap . '{',
          \ " Min '1ns';", " Typ '2ns';", " Max '3ns';", ' }', ' }', ' Category fast {',
          \ " ScanEnable = '2ns';", ' }', '}'],
          \ [[1, 'a}b', 'String'], [1, '/*', 'BlockComment'], [2, 'Fixed', 'Name'],
          \  [3, 'Min', 'Property'], [4, 'Typ', 'Property'], [5, '3ns', 'Unit'],
          \  [6, '}', 'Delimiter'], [7, '}', 'Delimiter'], [8, '{', 'Delimiter'],
          \  [9, 'ScanEnable', 'Name'], [11, '}', 'Delimiter']])
    call s:Example(['Selector mode {', ' chip.Fixed Meas; /* } */' . gap . '}',
          \ 'ANN {* TESSENT_PRAGMA variable x *}', 'UserKeywords aux;'],
          \ [[1, 'Meas', 'Property'], [2, 'variable', 'PragmaKind'], [3, 'UserKeywords', 'Include']])
    call s:Example(['Spec m { Category slow {', " Fixed { Min '1ns';" . gap . '}',
          \ " ScanEnable = '2ns';" . gap . '} }', 'UserKeywords aux;'],
          \ [[1, 'Min', 'Property'], [2, 'ScanEnable', 'Name'], [3, 'UserKeywords', 'Include']])
    call s:Example(['Selector "long' . gap . 'name" {', ' Fixed Min;', ' ScanEnable Meas;', '}',
          \ 'IddqTestPoint;'], [[0, 'long', 'String'], [1, 'Min', 'Property'],
          \ [2, 'ScanEnable', 'Name'], [3, '}', 'Delimiter'], [4, 'IddqTestPoint', 'Statement']])
    call s:Example(['Selector "long' . gap . 'name" { ANN {* note *}', ' ScanEnable', ' Max;',
          \ ' Fixed Meas;' . gap . '}', ' // after', 'IddqTestPoint;'],
          \ [[1, 'ScanEnable', 'Name'], [2, 'Max', 'Property'], [3, 'Meas', 'Property'],
          \ [4, 'after', 'LineComment'], [5, 'IddqTestPoint', 'Statement']])
    call s:Example(['Selector s /* a */' . gap . '{ /* split', ' comment */ ScanEnable Typ;',
          \ ' Fixed Max;' . gap . '}', 'IddqTestPoint;'], [[0, '/*', 'BlockComment'],
          \ [1, 'comment', 'BlockComment'], [1, 'ScanEnable', 'Name'], [2, 'Max', 'Property'],
          \ [3, 'IddqTestPoint', 'Statement']])
    call s:Example(['Spec { Variable v {', " slow = '1ns';" . gap . '}',
          \ ' Variable w {', " fast = '2ns';" . gap . '} }', 'Environment context { }'],
          \ [[2, 'Variable', 'Property'], [2, '{', 'Delimiter'], [3, '2ns', 'Unit'],
          \ [4, 'Environment', 'Block']])
    for section in ['Category slow', 'Variable v']
      call s:Example(['Spec "long' . gap . 'name" { ' . section . ' {',
            \ " ScanEnable = '1ns';", '}', '}', 'UserKeywords aux;'],
            \ [[1, 'ScanEnable', 'Name'], [1, '=', 'Operator'], [1, '1ns', 'Unit'],
            \ [2, '}', 'Delimiter'], [3, '}', 'Delimiter'], [4, 'UserKeywords', 'Include']])
    endfor
    call s:Example(['Selector "long' . gap . 'name" { Fixed Min; ScanEnable Max;',
          \ ' delay Typ;', '}', 'Selector mode {', ' delay Meas;' . gap . '}',
          \ 'Ann {*note*} Environment context { }'], [[1, 'Typ', 'Property'],
          \ [2, '}', 'Delimiter'], [5, 'note', 'Annotation'], [5, 'Environment', 'Block']])
    call s:Example(['Spec { Category slow {', " Fixed = '1ns';" . gap . '} }',
          \ '/*x*/ PatternExec main {', ' Selector mode; Category slow;', ' Timing t; }'],
          \ [[2, '/*', 'BlockComment'], [2, 'PatternExec', 'Block'],
          \ [3, 'Selector', 'Block'], [4, 'Timing', 'Block']])
  endfor
endfor
let &l:synmaxcol = saved_limit

" Waveform inheritance has distinct operands at pin and character level.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    let gap = repeat(' ', 60)
    call s:Example(['Waveforms { pin {', ' 01' . gap . '{', " edge: '1ns' D/U;",
          \ ' }', ' LH /* comment */' . gap . "{ '2ns' L/H;", " '3ns' H/L; } } }", 'Stop;'],
          \ [[1, '01', 'WaveformChar'], [2, 'edge', 'Label'], [2, '1ns', 'Unit'],
          \  [2, 'U', 'Event'], [4, 'comment', 'BlockComment'], [5, 'H', 'Event'], [6, 'Stop', 'Statement']])
    call s:Example(['Waveforms { pin {', ' InheritWaveform "a;b".LH' . gap . ';',
          \ ' 01 { InheritWaveform t.pin.' . gap . 'LH;', ' InheritWaveform "a;b".01' . gap . ';',
          \ ' ANN {* TESSENT_PRAGMA variable x *}', " edge: '1ns' D/U; } } }", 'Stop;'],
          \ [[1, 'LH', 'Name'], [2, '01', 'WaveformChar'], [3, 'InheritWaveform', 'Property'],
          \  [3, 'a;b', 'String'], [3, '01', 'WaveformChar'], [4, 'ANN', 'Statement'],
          \  [4, 'variable', 'PragmaKind'], [5, 'edge', 'Label'], [5, 'D', 'Event'], [6, 'Stop', 'Statement']])
    call s:Example(['Waveforms { pin {' . gap . 'InheritWaveform', ' t.pin.LH;',
          \ ' 01 { ' . gap . 'InheritWaveform', ' t.pin.LH;', " '1ns' D/U; } } }"],
          \ [[1, 't.pin', 'Name'], [1, 'LH', 'Name'], [3, 't.pin', 'Name'],
          \  [3, 'LH', 'WaveformChar'], [4, 'D', 'Event']])
    call s:Example(['Waveforms { pin {', ' InheritWaveform /* name */' . gap . '{',
          \ " '0ns' D/U; } } }", 'Stop;'], [[1, 'InheritWaveform', 'WaveformChar'],
          \ [1, 'name', 'BlockComment'], [2, 'D', 'Event'], [3, 'Stop', 'Statement']])
    for intro in ['Ann', 'ANN']
      call s:Example(['Waveforms { pin {', ' InheritWaveform t.pin.LH' . repeat(' ', 19)
            \ . '; ' . intro . ' {* desc *} InheritWaveform', ' t.pin.X;',
            \ ' 01 { InheritWaveform t.pin.Ann; } } }'],
            \ [[1, intro, 'Statement'], [2, 'X', 'Name'], [3, 'Ann;', 'WaveformChar']])
      call s:Example(['Waveforms { pin {', ' InheritWaveform t.pin.LH;' . gap
            \ . '/* c */ ' . intro . ' {* desc *} InheritWaveform', ' t.pin.X;',
            \ ' 01 /* a */' . gap . '{ ' . intro . ' {* a *} InheritWaveform',
            \ ' t.pin.HL;' . gap . '/* b */ InheritWaveform', ' wft.shape.LH; } } }'],
            \ [[2, 'X', 'Name'], [4, 'HL', 'WaveformChar'], [5, 'LH', 'WaveformChar']])
    endfor
    call s:Example(['Waveforms { pin {', ' 01' . gap . "{ '1ns' D/U; } HL {",
          \ " '2ns' H/L; } } }", 'Stop;'], [[2, '2ns', 'Unit'], [2, 'L', 'Event'], [3, 'Stop', 'Statement']])
    call s:Example(['Waveforms { pin {', ' 01' . repeat(' ', 31) . "{ '1ns' D/U; } LH {",
          \ " '2ns' H/L; }", gap . '01 {', " '3ns' D/U; } } }", 'Stop;'],
          \ [[2, 'H', 'Event'], [4, 'U', 'Event'], [5, 'Stop', 'Statement']])
    call s:Example(['Waveforms { pin {', ' 01', gap . '{ InheritWaveform t.pin.', ' LH;',
          \ ' InheritWaveform t.pin.01;' . gap . 'Ann {* a *} Ann {* b *} InheritWaveform t.pin.',
          \ ' HL; } } }'], [[3, 'LH', 'WaveformChar'], [5, 'HL', 'WaveformChar']])
    call s:Example(['Waveforms { pin { 01 {', ' InheritWaveform "abc', 'def".' . gap . '"xyz',
          \ 'zzz".LH;', "edge: '1ns' D/U; } } }", 'Stop;'],
          \ [[2, 'def', 'String'], [3, 'zzz', 'String'], [3, 'LH', 'WaveformChar'],
          \  [4, 'edge', 'Label'], [4, 'U', 'Event'], [5, 'Stop', 'Statement']])
    call s:Example(['Waveforms { pin { 01 {', ' InheritWaveform ".foo' . gap . '".',
          \ ' LH;', " '1ns' D/U; } } }", 'Stop;', 'Signals { "a" In; }'],
          \ [[2, 'LH', 'WaveformChar'], [4, 'Stop', 'Statement'], [5, 'Signals', 'Block']])
    call s:Example(['Waveforms { pin {', ' 01' . gap . '{ InheritWaveform t.pin.',
          \ ' LH;' . gap . 'InheritWaveform "first', ' part".01; /* split',
          \ ' */ InheritWaveform wft.shape.X;', " '1ns' L/H; } } }"],
          \ [[2, 'LH', 'WaveformChar'], [3, 'part', 'String'], [3, '01', 'WaveformChar'],
          \  [4, 'InheritWaveform', 'Property'], [4, 'X', 'WaveformChar'], [5, 'H', 'Event']])
    " The first operand after a batch can depend on a hidden keyword.
    call s:Example(['Waveforms { pin { 01 {'] + repeat([' InheritWaveform wft.shape.LH;'], 32)
          \ + [gap . 'InheritWaveform', ' t.shape.01;']
          \ + repeat([" '1ns' D" . gap . '/', ' s[0];'], 33)
          \ + repeat([" '2ns' " . gap . '\r2', ' E[#]; // }'], 33) + [' } } }', 'Stop;'],
          \ [[34, '01', 'WaveformChar'], [98, 's', 'Event'], [100, 's', 'Event'],
          \  [164, 'E', 'Name'], [166, 'E', 'Name'], [166, '#', 'Substitution'],
          \  [166, '}', 'LineComment'], [168, 'Stop', 'Statement']])
  endfor
endfor
let &l:synmaxcol = saved_limit

" Timing event lists and repeated subwaveform names can wrap past synmaxcol.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    let gap = repeat(' ', 60)
    for [head, tail] in [['Waveforms { pin { 01 {', '} } }'],
          \ ["SubWaveforms { pulse: Duration '5ns' {", '} }']]
      call s:Example([head, " '1ns' " . gap . 'D', ' /s[0];',
            \ " '2ns' D" . gap . '/ // next', ' /* index */ CompareSubstitute[1];',
            \ " '3ns/2' D/U; // } /*", " '4ns' L/H;", tail, 'Stop;'],
            \ [[2, '/', 'EventSlash'], [2, 's[', 'Event'], [4, 'index', 'BlockComment'],
            \  [4, 'CompareSubstitute', 'Event'], [5, '/', 'Operator'],
            \  [5, 'U', 'Event'], [5, '/*', 'LineComment'], [6, 'H', 'Event'], [8, 'Stop', 'Statement']])
    endfor
    call s:Example(['Waveforms { pin { 01 {', " '1ns' D" . gap . '/', ' /* split', ' */ E[0];',
          \ " '2ns' " . gap . '\r2', ' /* split', ' */ E; } } }'],
          \ [[3, '*/', 'BlockComment'], [3, 'E', 'Event'], [6, 'E', 'Name']])
    call s:Example(["Waveforms { pin { 01 { '1ns' D" . gap . '/ /* split', ' */ s[0];',
          \ " '2ns' " . gap . '\r2 /* split', ' next', ' */ E; } } }'],
          \ [[1, 's', 'Event'], [3, 'next', 'BlockComment'], [4, 'E', 'Name']])
    call s:Example(['Waveforms { pin { 01 {', " '1ns +", " 2ns' D" . gap . '/', ' S[0];',
          \ " '2ns +", " 2ns' " . gap . '\r2', ' E;', ' edge: ' . gap . "'5ns' D/", ' s[0];',
          \ " '6ns' U;" . gap . "'7ns' " . '\r2', ' S;', ' /* split', ' */' . gap . "'8ns' D/",
          \ ' E[0];', "'9ns'D" . gap . '/', ' s[1]; } } }'],
          \ [[2, '2ns', 'Unit'], [3, 'S', 'Event'], [6, 'E', 'Name'], [7, 'edge', 'Label'],
          \  [8, 's', 'Event'], [10, 'S', 'Name'], [13, 'E', 'Event'], [15, 's', 'Event']])
    call s:Example(['Waveforms { pin { 01 {', " '1ns' " . gap . '\r3 /* count */',
          \ ' S;', " '2ns' " . gap . '\r2 // name', ' CompareSubstitute;',
          \ " '3ns' D" . gap . '/', ' s[0];', " '4ns' " . gap . '// \r3',
          \ ' S;', " '5ns' " . gap . '/* / */', ' s[0];',
          \ " '6ns' " . gap . '\r2', ' D; } } }'],
          \ [[2, 'S', 'Name'], [4, 'CompareSubstitute', 'Name'], [6, 's', 'Event'],
          \  [8, 'S', 'Event'], [10, 's', 'Name'], [12, 'D', g:stil_version == 1999 ? 'Name' : 'Event']])
    " Replay past a quoted comment opener before displaying the event.
    enew!
    let &l:synmaxcol = limit
    call setline(1, ['Waveforms { pin { 01 {', ' ''"x/*y"'' D' . gap . '/', ' s[0];', '} } }']
          \ + repeat([''], 120) + ['Stop;'])
    setlocal syntax=stil
    syntax sync fromstart
    call s:Check(line('$'), 'Stop', 'Statement')
    call s:Check(2, 'x/*', 'String')
    call s:Check(3, 's[', 'Event')
  endfor
endfor
let &l:synmaxcol = saved_limit

" A Base mapping can cross the column limit before its radix or semicolon.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    let gap = repeat(' ', 60)
    for head in ['Signals { pin In { ', 'SignalGroups { group=pin { ']
      for radix in ['Hex', 'Dec']
        call s:Example([head . 'Base ' . radix . ' LH' . gap . '; /* split',
              \ ' note */ Alignment MSB; } }'],
              \ [[1, 'note', 'BlockComment'], [1, 'Alignment', 'Property'], [1, 'MSB', 'Constant']])
        call s:Example([head . 'Base ' . gap . radix, ' Dec Hex; Alignment LSB; } }'],
              \ [[1, 'Dec', 'WaveformChar'], [1, 'Hex', 'WaveformChar'], [1, 'LSB', 'Constant']])
        call s:Example([head . 'Base ' . radix . '/* a */L/* b */', ' H; ScanIn; } }'],
              \ [[0, '/* a', 'BlockComment'], [0, '/* b', 'BlockComment'], [1, 'H', 'WaveformChar']])
        call s:Example([head . 'Base /* split', ' */' . gap . radix, ' L H; ScanIn; } }'],
              \ [[1, '*/', 'BlockComment'], [2, 'L', 'WaveformChar'], [2, 'ScanIn', 'Property']])
        call s:Example([head . gap . 'Base ' . radix, ' L H; ScanIn; } }'],
              \ [[1, 'L', 'WaveformChar'], [1, 'ScanIn', 'Property']])
        call s:Example([head[:-2] . '/*' . gap . '; */Base ' . radix, ' L H; ScanIn; } }'],
              \ [[0, '/*', 'BlockComment'], [1, 'H', 'WaveformChar'], [1, 'ScanIn', 'Property']])
        call s:Example([head . '/* split', ' */' . gap . 'Base ' . radix, ' LH; ScanOut; } }'],
              \ [[1, '*/', 'BlockComment'], [2, 'LH', 'WaveformChar'], [2, 'ScanOut', 'Property']])
        call s:Example([head . 'ScanIn' . gap . '; Base ' . radix, ' LH; ScanOut; } }'],
              \ [[0, 'ScanIn', 'Property'], [1, 'LH', 'WaveformChar'], [1, 'ScanOut', 'Property']])
        for prefix in ['Ann {* desc *}', 'ANN {* Pattern:0 *}', 'DefaultState U' . gap . ';']
          call s:Example([head . prefix . gap . 'Base ' . radix, ' LH; ScanOut; } }'],
                \ [[1, 'LH', 'WaveformChar'], [1, 'ScanOut', 'Property']])
        endfor
        call s:Example([head . 'ScanIn; //' . gap . '; Base ' . radix, ' ScanOut; } }'],
              \ [[1, 'ScanOut', 'Property']])
        call s:Example([head . repeat(' ', 46 - len(head)) . 'Base ' . radix, ' L H; ScanIn; } }'],
              \ [[0, 'Base', 'Property'], [1, 'H', 'WaveformChar'], [1, 'ScanIn', 'Property']])
        call s:Example([head . 'Base ' . radix . ' L' . gap . '// ;', ' X; Alignment LSB; } }'],
              \ [[1, 'X', 'WaveformChar'], [1, 'Alignment', 'Property']])
        call s:Example([head . 'Base ' . radix . ' L' . gap . '/* ;', ' note */ H; ScanIn; } }'],
              \ [[1, 'note', 'BlockComment'], [1, 'H', 'WaveformChar'], [1, 'ScanIn', 'Property']])
        call s:Example([head . 'Base ' . radix . ' L' . gap . '/* ; */ /* split',
              \ ' note */ H; Alignment MSB; } }'],
              \ [[1, 'note', 'BlockComment'], [1, 'H', 'WaveformChar'], [1, 'Alignment', 'Property']])
        for pad in [gap, ' /*' . gap . '; } */ ', ' /* gap */ ' . gap]
          call s:Example([head . 'Base' . pad . radix . ' L', ' H X; Alignment MSB; } }'],
                \ [[0, 'Base', 'Property'], [1, 'H', 'WaveformChar'], [1, 'X', 'WaveformChar'],
                \  [1, 'Alignment', 'Property'], [1, 'MSB', 'Constant']])
        endfor
        for [before, after, role] in [['/* trailing', 'note */', 'BlockComment'],
              \ ['ANN {* TESSENT_PRAGMA variable', 'note *}', 'Annotation']]
          call s:Example([head . 'Base ' . radix . ' L /* ; */ H' . gap . '; ' . before,
                \ ' ' . after . ' Alignment LSB; ScanIn; } }', 'Pattern p { Stop; }'],
                \ [[0, radix, 'Constant'], [0, 'L ', 'WaveformChar'], [0, 'H' . gap, 'WaveformChar'],
                \  [1, 'note', role], [1, 'Alignment', 'Property'], [1, 'LSB', 'Constant'],
                \  [1, 'ScanIn', 'Property'], [2, 'Stop', 'Statement']])
        endfor
        call s:Example([head . 'Base ' . radix . ' L // ' . gap . ';',
              \ ' H; ANN {* TESSENT_PRAGMA variable *}', ' Alignment MSB; } }'],
              \ [[1, 'H;', 'WaveformChar'], [1, 'ANN', 'Statement'],
              \  [1, 'variable', 'PragmaKind'], [2, 'MSB', 'Constant']])
      endfor
    endfor
    call s:Example(['Signals { p In { Base Hex Ann; } }', 'V { p=\hLH F; q=\d01 9; }'],
          \ [[0, 'Ann', 'WaveformChar'], [1, 'LH', 'WaveformChar'], [1, 'F;', 'Data'],
          \  [1, '01', 'WaveformChar'], [1, '9;', 'Data']])
    for [header, entry] in [['Signals {', ' p In '], ['SignalGroups {', ' g=p ']]
      let row = entry . '{ Base Hex L /* ; } */ H; Alignment MSB; }'
      call s:Example([header] + repeat([row], 33) + ['}', 'Pattern p { Stop; }'],
            \ [[1, 'Hex', 'Constant'], [31, '/*', 'BlockComment'], [32, 'H;', 'WaveformChar'],
            \  [33, 'Alignment', 'Property'], [35, 'Stop', 'Statement']])
    endfor
  endfor
endfor
let &l:synmaxcol = saved_limit

" Clock fields end at their own brace, even before the next visible statement.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    let gap = repeat(' ', 60)
    for before in [gap, '/*' . gap . '*/', ' /* {} */' . gap]
      call s:Example(['SignalGroups { rc=clk { FreeRunning ' . before . '{',
            \ " Period '10ns'; OffState ForceDown; }", ' DefaultState D; } }'],
            \ [[1, 'OffState', 'Property'], [1, 'ForceDown', 'Event'], [2, 'DefaultState', 'Property']])
      if g:stil_version == 2023
        for note in [' Ann {* } *}', ' ANN {* TESSENT_PRAGMA variable *}']
          call s:Example(['Timing { FreeRunningClock { pin ' . before . '{', note,
                \ " Period '2ns'; OffState U; }", " Gated { Period '10ns'; OffState D; }",
                \ ' } WaveformTable fast { } }'],
                \ [[2, '}', 'Delimiter'], [3, 'Gated', 'Name'], [4, 'WaveformTable', 'Block']])
          call s:Example(['Signals { clk In { FreeRunningClock ' . before . '{', note,
                \ " Period '2ns'; OffState U; }", ' DefaultState D; } }'],
                \ [[2, '}', 'Delimiter'], [3, 'DefaultState', 'Property'], [3, 'D;', 'Event']])
        endfor
        call s:Example(['Timing { FreeRunningClock ' . before . '{',
              \ " Gated { Period '2ns'; OffState D; }", ' } WaveformTable fast { } }'],
              \ [[1, 'Gated', 'Name'], [1, '{', 'Delimiter'], [1, 'D;', 'Event'],
              \  [2, 'WaveformTable', 'Block']])
        call s:Example(['Signals { clk In { FreeRunningClock ' . before . '{',
              \ " Period '10ns'; OffState ForceDown; }", ' DefaultState D; } }',
              \ 'Timing { FreeRunningClock ' . before . '{ pin {',
              \ " Period '10ns'; OffState D; } }", ' WaveformTable fast { } }'],
              \ [[1, '}', 'Delimiter'], [2, 'D;', 'Event'], [4, '} }', 'Delimiter'],
              \  [5, 'WaveformTable', 'Block']])
      endif
    endfor
    call s:Example(['SignalGroups {'] + repeat([" rc=clk { FreeRunning { Period '10ns';OffState D; } }"], 33)
          \ + [' FreeRunning = clk; }', 'Pattern p { Stop; }'],
          \ [[1, 'FreeRunning', 'Property'], [32, '10ns', 'Unit'], [33, 'D;', 'Event'],
          \  [34, 'FreeRunning', 'Name'], [35, 'Stop', 'Statement']])
    call s:Example(['Signals {'] + repeat([" pin In { FreeRunningClock { Period '10ns'; OffState D; } }"], 33)
          \ + [' Gated In; }', 'Pattern p { Stop; }'],
          \ [[1, 'FreeRunningClock', g:stil_version == 2023 ? 'Property' : 'Name'],
          \  [32, '10ns', 'Unit'], [33, 'In ', 'Type'], [34, 'Gated', 'Name'], [35, 'Stop', 'Statement']])
    for [before, after, role] in [['/* trailing', 'comment */', 'BlockComment'],
          \ ['ANN {* Pattern:0', 'comment *}', 'Annotation']]
      for field in [" Period /* } */ '10ns'; OffState D;", " Period '10ns'; // }\n OffState U;",
            \ " Period '5ns'; LeadingEdge '1ns'; TrailingEdge '3ns'; OffState D;"]
        let body = split(field . gap . '} ' . before, "\n")
        let last = len(body) + 1
        call s:Example(['SignalGroups { rc=clk { FreeRunning { // field'] + body
              \ + [' ' . after . ' DefaultState D; } }'],
              \ [[last, 'comment', role], [last, 'DefaultState', 'Property'], [last, 'D;', 'Event']])
        if g:stil_version == 2023
          call s:Example(['Timing { FreeRunningClock { pin ' . gap . '{'] + body
                \ + [' ' . after, " Gated { Period '5ns'; OffState U; }", ' } WaveformTable fast { } }'],
                \ [[last, 'comment', role], [last+1, 'Gated', 'Name'], [last+1, '{', 'Delimiter'],
                \  [last+1, 'U;', 'Event'], [last+2, 'WaveformTable', 'Block']])
        endif
      endfor
      for fields in [" Period '10ns'; OffState D;" . gap, " Period '10ns'; /*" . gap . "*/ OffState U; "]
        call s:Example(['SignalGroups { rc=clk { FreeRunning {', fields . '} ' . before,
              \ ' ' . after . ' DefaultState D; }', ' Fixed = clk; }'],
              \ [[2, 'comment', role], [2, 'DefaultState', 'Property'], [2, 'D;', 'Event'],
              \  [3, 'Fixed', 'Name']])
      endfor
    endfor
    if g:stil_version == 2023
      for count_rows in [31, 32, 33]
        let clocks = [" Gated { Period '5ns'; OffState U; }",
              \ " LeadingEdge[2] { Period '2ns'; OffState D; Gated; }"]
        call s:Example(['Timing { FreeRunningClock {'] + repeat(clocks, count_rows)
              \ + [' ANN {* TESSENT_PRAGMA variable *}', ' } WaveformTable fast { } }'],
              \ [[1, 'Gated', 'Name'], [1, 'U;', 'Event'], [32, 'LeadingEdge', 'Name'],
              \  [32, '2]', 'Number'], [33, 'Period', 'Property'],
              \  [2 * count_rows, 'D;', 'Event'], [2 * count_rows + 1, 'variable', 'PragmaKind'],
              \  [2 * count_rows + 2, 'WaveformTable', 'Block']])
      endfor
      call s:Example(['Timing { FreeRunningClock { pin {', " Period '10ns'; OffState D;" . gap . '} /* trailing',
            \ ' comment */ Gated { Period ''5ns''; OffState U; }',
            \ ' } WaveformTable fast { Period ''20ns''; } }'],
            \ [[2, 'comment', 'BlockComment'], [2, 'Gated', 'Name'], [2, 'U;', 'Event'],
            \  [3, 'WaveformTable', 'Block']])
    endif
    for tail in ['}', '} /* } */', '} // {', '} ANN {* Pattern:0 *}']
      call s:Example(['SignalGroups { rc=clk { FreeRunning {',
            \ " Period '10ns'; OffState D;" . gap . tail,
            \ ' DefaultState D; ScanIn; }', ' Fixed = clk; }', 'Pattern p { V { clk=L; } }'],
            \ [[0, 'FreeRunning', 'Property'], [1, 'D;', 'Event'],
            \  [2, 'DefaultState', 'Property'], [2, 'D;', 'Event'], [2, 'ScanIn', 'Property'],
            \  [3, 'Fixed', 'Name'], [4, 'L;', 'Data']])
      if g:stil_version == 2023
        call s:Example(['Timing { FreeRunningClock { pin {',
              \ " Period '10ns'; OffState D;" . gap . tail,
              \ " Gated { Period '5ns'; OffState U; }",
              \ " } WaveformTable fast { Period '20ns'; } }", 'Pattern p { Stop; }'],
              \ [[1, 'D;', 'Event'], [2, 'Gated', 'Name'], [2, 'U;', 'Event'],
              \  [3, 'WaveformTable', 'Block'], [3, '20ns', 'Unit'], [4, 'Stop', 'Statement']])
      endif
    endfor
    call s:Example(['SignalGroups { rc=clk { FreeRunning {',
          \ " Period '10ns'; // " . gap . '}', ' ANN {* brace } *}',
          \ " TrailingEdge '5ns'; OffState ForceDown; }", ' ScanIn; } FreeRunning = clk; }'],
          \ [[2, 'ANN', 'Statement'], [3, 'TrailingEdge', 'Property'],
          \  [3, 'ForceDown', 'Event'], [4, 'ScanIn', 'Property'], [4, 'FreeRunning', 'Name']])
  endfor
endfor

" Clauses 11 and 12. A declaration can repeat and a quoted name can span lines.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    for count_rows in [15, 16, 17]
      let rows = repeat([' UserKeywords tchn diepad; // /* comment'], count_rows - 1)
      call s:Example(rows + ['UserFunctions lib /* ; */ . "a;b" ANN;',
            \ 'Pattern p { "mylabel+2": IddqTestPoint; }'],
            \ [[0, 'UserKeywords', 'Include'], [0, 'comment', 'LineComment'],
            \  [count_rows - 1, 'UserFunctions', 'Include'], [count_rows - 1, '/*', 'BlockComment'],
            \  [count_rows - 1, 'a;b', 'String'], [count_rows - 1, 'ANN', 'Name'],
            \  [count_rows, 'mylabel', 'Label'], [count_rows, 'Iddq', 'Statement']])
    endfor
    for decl in ['UserKeywords', 'UserFunctions']
      call s:Example([decl . ' "part', repeat('x', 56) . '";',
            \ ' /* next */ UserKeywords tchn diepad;', decl . ' lib /* note',
            \ repeat('a', 56) . ' ; " */ . tail;', ' UserFunctions', ' abs_min abs_max;',
            \ "Timing t { WaveformTable w { Period 'abs_min(1ns, 2ns)'; } }"],
            \ [[0, decl, 'Include'], [1, 'xxx', 'String'], [2, 'next', 'BlockComment'],
            \  [2, 'UserKeywords', 'Include'], [2, 'diepad', 'Name'], [4, 'aaa', 'BlockComment'],
            \  [5, 'UserFunctions', 'Include'], [6, 'abs_min', 'Name'], [7, 'abs_min', 'Function']])
      for header in ['Signals', 'SignalGroups', 'Timing', 'Spec', 'Selector', 'PatternExec',
            \ 'PatternBurst', 'ScanStructures', 'Procedures', 'MacroDefs', 'Pattern']
        call s:Example([decl . ' "part', repeat('a', 56) . '";', ' ' . header, ' { }'],
              \ [[2, header, 'Block']])
      endfor
      call s:Example([decl . ' "part', ' Timing" /* Pattern */ "UserKeywords" ANN',
            \ ' UserKeyWords Pattern_suffix IddqTestPoint;', 'ANN {* Pattern:0 Vector:6 *}',
            \ 'Pattern p { IddqTestPoint; }'],
            \ [[1, 'Timing', 'String'], [1, 'Pattern', 'BlockComment'], [1, 'UserKeywords', 'String'],
            \  [1, 'ANN', 'Name'], [2, 'UserKeyWords', 'Name'], [2, 'Pattern_suffix', 'Name'],
            \  [2, 'Iddq', 'Name'], [3, 'ANN', 'Statement'], [3, 'Vector', 'Annotation'],
            \  [4, 'Iddq', 'Statement']])
    endfor
    call s:Example(['UserFunctions ' . repeat('"foo;" ', 512) . 'Fixed;',
          \ 'Pattern p { lib."label": V { pin=H; } }'],
          \ [[0, 'foo', 'String'], [1, 'lib', 'Label'], [1, 'label', 'Label'], [1, 'H;', 'Data']])
    " A quoted segment must end with the label or call even when its quote is hidden.
    call s:Example(['Pattern p {' . repeat(' ', 35) . '"a".lib: IddqTestPoint; }',
          \ 'Pattern after { IddqTestPoint; }'],
          \ [[0, 'a"', 'Label'], [1, 'Pattern', 'Block'], [1, 'Iddq', 'Statement']])
    call s:Example(['UserFunctions "a".lib;', "Period '" . repeat(' ', 38) . '"a".lib(1ns)',
          \ " + 1ns';", 'Pattern after { IddqTestPoint; }'],
          \ [[1, 'a"', 'Function'], [2, '1ns', 'Unit'], [3, 'Pattern', 'Block']])
    call s:Example(["Period '" . repeat(' ', 50) . '"part', ' two"(5ns)'';',
          \ 'Waveforms { pin { 01 { ''2ns'' D/U; } } }'],
          \ [[1, 'two', 'Function'], [1, '5ns', 'Unit'], [2, 'Waveforms', 'Block']])
    for next in ['InheritWaveformTable base;', 'SubWaveforms { }', 'Waveforms { }',
          \ 'Ann {* note *}', 'ANN /* gap */ {* Pattern:0 *}', 'Include "w.stil";']
      let kw = split(next)[0]
      let role = kw ==# 'InheritWaveformTable' ? 'Property' : kw ==# 'Include' ? 'Include'
            \ : kw ==# 'Ann' || kw ==# 'ANN' ? 'Statement' : 'Block'
      call s:Example(['WaveformTable t {', ' Period ''lib."' . repeat('x', 56) . '"(5ns)'';',
            \ ' /* next */ ' . next, ' Waveforms { pin { 01 { ''2ns'' D/U; } } }', ' }'],
            \ [[1, 'xxx', 'Function'], [2, kw, role], [3, 'Waveforms', 'Block'], [3, 'D/U', 'Event']])
    endfor
    call s:Example(['WaveformTable t {', ' Waveforms { pin { 01 { ''2ns'' D/U;' . repeat(' ', 50) . '} } }',
          \ '}'], [[1, 'D/U', 'Event']])
    call assert_equal('', synIDattr(synID(line('$'), 1, 1), 'name'))
    call s:Example(['WaveformTable t {', ' Period ''lib."' . repeat('x', 56) . '"(5ns)'';',
          \ ' /* more', ' text */ Waveforms { pin { 01 { ''2ns'' D/U; } } }', ' }',
          \ 'Pattern p { IddqTestPoint; V { @5 bus=ANN; } }'],
          \ [[3, 'text', 'BlockComment'], [3, 'Waveforms', 'Block'], [3, 'D/U', 'Event'],
          \  [5, 'Pattern', 'Block'], [5, 'Iddq', 'Statement'], [5, 'ANN', 'Event']])
  endfor
endfor
let &l:synmaxcol = saved_limit

" Clause 16. A hidden selector terminator must release the next binding.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    call s:Example(['PatternExec run {', ' Selector "part', repeat('x', 56) . '";',
          \ ' /* next */ Selector Fixed;', ' Selector lib /* gap', repeat('q', 56) . ' " */ . slow;',
          \ ' Timing MyTime;', ' PatternBurst IddqTestPoint;', '}'],
          \ [[2, 'xxx', 'String'], [3, 'next', 'BlockComment'], [3, 'Selector', 'Block'],
          \  [3, 'Fixed', 'Name'], [5, 'qqq', 'BlockComment'], [6, 'Timing', 'Block'],
          \  [6, 'MyTime', 'Name'], [7, 'PatternBurst', 'Block'], [7, 'Iddq', 'Name']])
  endfor
endfor
let &l:synmaxcol = saved_limit

" Clause 17 allows the same references and overrides in a burst and
" on an individual PatList entry.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    for domain in ['SignalGroups', 'MacroDefs', 'Procedures']
      call s:Example(['PatternBurst b {', ' ' . domain . ' "part', repeat('x', 56) . '";',
            \ ' /* next */ Start first;', ' ' . domain . ' "domain', repeat('y', 56) . '";',
            \ ' ANN /* gap */ {* Pattern:0 Vector:6 *}', ' PatList { IddqTestPoint; }', '}'],
            \ [[3, 'next', 'BlockComment'], [3, 'Start', 'Statement'], [3, 'first', 'Name'],
            \  [6, 'ANN', 'Statement'], [6, 'Vector', 'Annotation'], [7, 'Iddq', 'Name']])
      call s:Example(['PatternBurst b {', ' ' . domain . ' "' . repeat('x', 60) . '";',
            \ ' ScanStructures scan;', ' PatList { run {', '  ' . domain . ' ' . repeat('y', 60) . ';',
            \ '  ScanStructures other;', '  Start where;', ' } }', '}'],
            \ [[1, domain, 'Block'], [1, 'xxx', 'String'], [2, 'ScanStructures', 'Block'],
            \  [3, 'PatList', 'Block'], [4, 'yyy', 'Name'], [5, 'ScanStructures', 'Block'],
            \  [6, 'Start', 'Statement']])
      call s:Example(['PatternBurst b {', ' ' . domain . ' "' . repeat('x', 60) . ';"',
            \ '  . ScanEnable;', ' ScanStructures scan;', ' PatList { p; }', '}'],
            \ [[2, 'ScanEnable', 'Name'], [3, 'ScanStructures', 'Block']])
      call s:Example(['PatternBurst b {', ' ' . domain . ' "part', repeat('x', 60) . '";',
            \ ' ScanStructures scan;', ' PatList { p {', '  ' . domain . ' lib /* note',
            \ repeat('y', 60) . ' ; */ ;', '  ScanStructures other;', ' } } }'],
            \ [[2, 'xxx', 'String'], [3, 'ScanStructures', 'Block'], [5, 'lib', 'Name'],
            \  [6, 'yyy', 'BlockComment'], [7, 'ScanStructures', 'Block']])
    endfor
    call s:Example(['PatternBurst b {', ' /* choose */ PatList { IddqTestPoint;' . repeat(' ', 52) . '}',
          \ '}'], [[1, 'choose', 'BlockComment'], [1, 'Iddq', 'Name']])
    " The last brace belongs to PatternBurst, outside the PatList region.
    call assert_equal('', synIDattr(synID(line('$'), 1, 1), 'name'))
    " The first entry can start beside PatList (1999 p. 83, 2023 p. 91).
    call s:Example(['PatternBurst one_functional {',
          \ ' PatList { write_vecs { Start xbegin;' . repeat(' ', 52) . '}',
          \ ' IddqTestPoint;', ' read_vecs { Start xend;' . repeat(' ', 52) . '} }', '}'],
          \ [[1, 'Start', 'Statement'], [1, 'xbegin', 'Name'], [2, 'Iddq', 'Name'],
          \  [3, 'read_vecs', 'Name'], [3, 'xend', 'Name']])
    call assert_equal('', synIDattr(synID(line('$'), 1, 1), 'name'))
    call s:Example(['PatternBurst suite {', ' PatList /* list */ { first; run /* gap */ {'
          \ . ' Termination { pin TerminateOff; }' . repeat(' ', 54) . '}',
          \ ' IddqTestPoint;', ' }', '}'], [[1, 'list', 'BlockComment'], [2, 'Iddq', 'Name']])
    call s:Example(['PatternBurst suite {', ' PatList { run { Start first;'
          \ . repeat(' ', 54) . '} /* } */ }', '}'], [[1, 'first', 'Name']])
    call assert_equal('', synIDattr(synID(line('$'), 1, 1), 'name'))
    call s:Example(['PatternBurst suite {', ' PatList {',
          \ ' run { ANN {* note } *} Start first;' . repeat(' ', 54) . '} /* } */',
          \ ' IddqTestPoint;', ' }', '}'], [[2, 'note', 'Annotation'], [3, 'Iddq', 'Name']])
    for name in ['ANN', 'ANN.name']
      call s:Example(['PatternBurst suite {', ' PatList {',
            \ ' ' . name . ' { Start first;' . repeat(' ', 54) . '} }', '}'],
            \ [[2, 'ANN', 'Name'], [2, 'Start', 'Statement']])
      call assert_equal('', synIDattr(synID(line('$'), 1, 1), 'name'))
    endfor
    for prefix in ['ANN {* note *}', 'first { Start a; }']
      call s:Example(['PatternBurst suite {', ' PatList { ' . prefix . ' run { Start first;'
            \ . repeat(' ', 54) . '} }', '}'], [[1, 'run', 'Name']])
      call assert_equal('', synIDattr(synID(line('$'), 1, 1), 'name'))
    endfor
    " A nested Termination brace and a hidden entry brace leave the list open.
    call s:Example(['PatternBurst b {', ' PatList { p {',
          \ '  Termination { pin TerminateOff; }' . repeat(' ', 52) . '}',
          \ ' IddqTestPoint;', ' }', '}'], [[2, 'TerminateOff', 'Constant'], [3, 'Iddq', 'Name']])
    let override = ' ANN /* gap */ {* note *} Termination /* pin */ { pin TerminateOff;'
    call s:Example(['PatternBurst b {', ' PatList { p {', override . ' }' . repeat(' ', 54) . '}',
          \ ' IddqTestPoint;', ' }', '}'], [[2, 'note', 'Annotation'], [3, 'Iddq', 'Name']])
    call s:Example(['PatternBurst b {', ' PatList { p {', override . repeat(' ', 54) . '}',
          \ ' Stop last;', ' }', ' IddqTestPoint;', ' }', '}'],
          \ [[3, 'Stop', 'Statement'], [5, 'Iddq', 'Name']])
    for body in ['Start "first; }"; Stop lib.last;', 'Procedures lib.proc; Start /* } */ first;',
          \ 'SignalGroups pins; MacroDefs m; Procedures p; ScanStructures c; Start a; Stop b;',
          \ 'Ann {* note } *} Start first;', 'Termination { "clk}" TerminateOff; }',
          \ 'Termination { ''pin + "clk}"'' TerminateOff; }']
      for head in [[' run { '], [' run {', ' ']]
        call s:Example(['PatternBurst b {', ' PatList {'] + head[:-2]
              \ + [head[-1] . body . repeat(' ', 52) . '} // end', ' IddqTestPoint;', ' }', '}',
              \    'Pattern p { IddqTestPoint; }'],
              \ [[2 + len(head), 'Iddq', 'Name'], [5 + len(head), 'Iddq', 'Statement']])
      endfor
    endfor
    call s:Example(['PatternBurst b {',
          \ ' Termination { ScanEnable TerminateHigh; chip.other TerminateOff; }',
          \ ' PatList { run {', '  Termination {', '   "pin' . repeat('x', 48) . '}" TerminateOff;',
          \ '   Fixed TerminateLow; /* ' . repeat(' ', 48) . '} */',
          \ '   ctl TerminateHigh;' . repeat(' ', 48) . '} ANN {* note *}',
          \ ' }', ' IddqTestPoint;', ' } }', 'Pattern p { IddqTestPoint; V { a=L; } }'],
          \ [[1, 'ScanEnable', 'Name'], [1, 'TerminateHigh', 'Constant'], [2, 'PatList', 'Block'],
          \  [4, 'pin', 'String'], [5, 'Fixed', 'Name'], [5, 'TerminateLow', 'Constant'],
          \  [6, 'TerminateHigh', 'Constant'], [8, 'IddqTestPoint', 'Name'],
          \  [10, 'IddqTestPoint', 'Statement'], [10, 'L;', 'Data']])
    call s:Example(['PatternBurst b {', ' Termination {']
          \ + repeat(['  pin[-2..4] TerminateLow; chip.ctl TerminateHigh;'], 31)
          \ + ['  ''pin[0..3] + "x}' . repeat('a', 48) . '"'' TerminateOff;',
          \    '  ScanEnable /* pin */ TerminateUnknown; // done',
          \    "  'pin + // open", "    ctrl' TerminateOff;", ' }', ' PatList { p; }', '}'],
          \ [[2, '-', 'Operator'], [32, '..', 'Operator'], [32, 'TerminateLow', 'Constant'],
          \  [33, 'x}', 'String'], [34, 'ScanEnable', 'Name'], [34, 'pin', 'BlockComment'],
          \  [34, 'TerminateUnknown', 'Constant'], [34, 'done', 'LineComment'],
          \  [35, 'open', 'LineComment'], [36, 'TerminateOff', 'Constant'], [38, 'PatList', 'Block']])
    for indent in ['', '  ']
      let expr = indent . "'pin + \"" . repeat('x', 60) . "\"' TerminateHigh;"
      for ending in [[expr, '}'], [expr . ' }']]
        call s:Example(['PatternBurst b {', 'Termination {'] + ending
              \ + ['PatList { p; }', '}', 'Pattern p { V { a=1; } }'],
              \ [[2, 'pin', 'Name'], [2, 'xxx', 'String'], [2 + len(ending), 'PatList', 'Block'],
              \  [4 + len(ending), 'Pattern', 'Block'], [4 + len(ending), '1;', 'Data']])
      endfor
    endfor
    call s:Example(['PatternBurst b {', ' Termination {', repeat('''a + "b"'' TerminateOff; ', 33),
          \ ' }', ' PatList { p; }', '}'], [[2, 'b"', 'String'], [4, 'PatList', 'Block']])
  endfor
endfor
let &l:synmaxcol = saved_limit

" Clause 19 permits either ordering. A hidden brace must not turn the
" following block or its Tessent statements into specification names.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    let &l:synmaxcol = limit
    setlocal syntax=stil
    for header in ['Category slow', 'Variable delay']
      call s:Example(['Spec spec {', ' ' . header . ' {',
            \ "  Fixed { Min '200ns'; Typ '300ns'; Max '400ns'; }", ' }', '}',
            \ 'Selector worst { ScanEnable Max; }',
            \ 'PatternExec main { Selector worst; }'],
            \ [[2, 'Fixed', 'Name'], [2, 'Typ', 'Property'], [2, '400ns', 'Unit'],
            \  [5, 'Selector', 'Block'], [5, 'ScanEnable', 'Name'], [5, 'Max', 'Property'],
            \  [6, 'PatternExec', 'Block'], [6, 'Selector', 'Block']])
      " An apostrophe in a quoted name or comment cannot close a time
      " expression. The real end can be past the column limit.
      for value in ["min(\"clk'fast\", " . repeat('t', 64) . ")",
            \ "delay /* ' */ / 2 /* scale */ + " . repeat('t', 64) . " /* ' */",
            \ repeat('t', 64) . " + \"clk'fast\""]
        call s:Example(['Spec spec {', ' ' . header . ' {',
              \ "  slow { Min '" . value . "';", " Typ '5ns'; Max '6ns'; }",
              \ "  fast = '" . value . "'; } }", 'Selector worst { slow Max; }',
              \ 'Pattern p { ANN {* TESSENT_PRAGMA variable count *}', ' Stop; }'],
              \ [[3, 'Typ', 'Property'], [3, '5ns', 'Unit'], [3, '6ns', 'Unit'],
              \  [5, 'Selector', 'Block'], [5, 'Max', 'Property'],
              \  [6, 'TESSENT_PRAGMA', 'Pragma'], [7, 'Stop', 'Statement']])
        call s:Example(['Spec spec {', ' ' . header . ' {', "  slow { Min 'clk +",
              \ '  ' . value . "';", " Typ '5ns'; Max '6ns'; }", ' } }', 'Stop;'],
              \ [[4, '5ns', 'Unit'], [4, '6ns', 'Unit'], [6, 'Stop', 'Statement']])
      endfor
    endfor
    call s:Example(['Waveforms { pin { L {', " 'min(\"a'b\", " . repeat('t', 64) . ")' D;",
          \ " '4ns' U; } } }", 'Stop;'],
          \ [[1, 'min', 'Function'], [1, "a'b", 'String'], [2, '4ns', 'Unit'],
          \  [2, 'U;', 'Event'], [3, 'Stop', 'Statement']])
    call s:Example(['Waveforms { pin { LH {', " 'clk + // '", " min(\"a'b\", " . repeat('t', 64) . ")' D/U;",
          \ " '4ns' U; } } }", 'Stop;'],
          \ [[2, 'min', 'Function'], [2, "a'b", 'String'], [3, '4ns', 'Unit'],
          \  [3, 'U;', 'Event'], [4, 'Stop', 'Statement']])
    call s:Example(['Spec { Category slow {', " x = 'delay /* ' */ + \"a'b\" // '",
          \ " + 3ns';", ' } }', 'Stop;'],
          \ [[1, '/*', 'BlockComment'], [1, "a'b", 'String'], [1, '//', 'LineComment'],
          \  [2, '3ns', 'Unit'], [4, 'Stop', 'Statement']])
    for value in ['"' . repeat('t', 64) . "' // x\"",
          \ 'clk /* "' . repeat('t', 64) . "' // x */"]
      call s:Example(['Spec { Category slow {', " x = 'delay +", value,
            \ " + 3ns';", " y = '4ns';", ' } }', 'Stop;'],
            \ [[3, '3ns', 'Unit'], [4, '4ns', 'Unit'], [6, 'Stop', 'Statement']])
    endfor
    for [opening, closing] in [['/*', '*/'], ['"', '"']]
      let operand = opening ==# '/*' ? ' clk' : ''
      call s:Example(['Spec { Category slow {', " x = 'delay + " . opening,
            \ repeat('t', 64) . " ' " . closing . operand, " + 3ns';", ' } }', 'Stop;'],
            \ [[3, '3ns', 'Unit'], [5, 'Stop', 'Statement']])
      call s:Example(['Spec { Category slow {', " x = 'delay + " . opening,
            \ "clk'fast/pin" . closing . operand . repeat(' ', 64) . " + 3ns';", " y = '4ns';", ' } }', 'Stop;'],
            \ [[3, '4ns', 'Unit'], [5, 'Stop', 'Statement']])
    endfor
    for selector in ['Selector "' . repeat('x', 60) . '" { v Typ; }',
          \ 'Selector values { chip.long.delay Min; clk Typ; pin Meas; }']
      call s:Example([selector, 'PatternExec main { Selector values; }',
            \ 'Pattern p { ANN {* Pattern:0 *} IddqTestPoint;', ' V { a=H; } }'],
            \ [[1, 'PatternExec', 'Block'], [1, 'Selector', 'Block'],
            \  [2, 'Pattern p', 'Block'], [2, 'Pattern:0', 'Annotation'],
            \  [2, 'IddqTestPoint', 'Statement'], [3, 'H;', 'Data']])
    endfor
    call s:Example(['PatternExec main {', ' Selector "' . repeat('x', 60) . '";',
          \ ' Selector ' . repeat('y', 60) . ';', ' Timing fast;', '}'],
          \ [[1, 'xxx', 'String'], [2, 'Selector', 'Block'], [2, 'yyy', 'Name'],
          \  [3, 'Timing', 'Block'], [3, 'fast', 'Name']])
    call s:Example(['Spec s { Category slow {'] + repeat(["  delay = '2ns';"], 31)
          \ + ["  Fixed { Min '200ns'; Typ '300ns'; Max '400ns'; }",
          \    '  chip."x}" = ''delay.Typ + 1ns''; // note', '  /*', 'Pattern p {', '  */',
          \    "  IddqTestPoint = 'a +", " 2ns';", '} }', 'UserKeywords custom;'],
          \ [[31, '2ns', 'Unit'], [32, 'Fixed', 'Name'], [32, 'Min', 'Property'],
          \  [32, 'Max', 'Property'], [33, 'x}', 'String'], [33, 'Typ', 'Property'],
          \  [33, 'note', 'LineComment'], [35, 'Pattern', 'BlockComment'],
          \  [37, 'IddqTestPoint', 'Name'], [38, '2ns', 'Unit'], [40, 'UserKeywords', 'Include']])
    call s:Example(['Selector values {'] + repeat(['  Fixed Min; clk Typ; pin Meas;'], 33)
          \ + ['  ScanEnable /* corner */ Max;', '}', 'Stop;'],
          \ [[1, 'Fixed', 'Name'], [31, 'Min', 'Property'], [32, 'Typ', 'Property'],
          \  [33, 'Meas', 'Property'], [34, 'ScanEnable', 'Name'], [34, 'Max', 'Property'],
          \  [36, 'Stop', 'Statement']])
    call s:Example(['Spec { Variable delay {', ' "abc', 'Pattern foo {', '}" = ''10ns'';',
          \ "  Fixed { Min '200ns'; Typ 'clk/2'; Max '400ns'; } /* comment */",
          \ "  slow = 'clk /* comment */" . repeat(' ', 48) . "/ 2';", '} }', 'UserKeywords custom;'],
          \ [[2, 'Pattern', 'String'], [3, '10ns', 'Unit'], [4, '/', 'Operator'],
          \  [5, 'comment', 'BlockComment'], [7, 'UserKeywords', 'Include']])
    " A match per division exhausts maxmempattern on generated expressions.
    call s:Example(['Spec { Category fast {', " delay = 'a" . repeat('/b', 10000) . "';",
          \ '} }', 'Stop;'], [[1, '/', 'Operator'], [3, 'Stop', 'Statement']])
    call s:Example(['Spec { Category fast {', " delay = 'a +", " b" . repeat('/c', 10000) . "';",
          \ " next = '3ns';", '} }', 'Stop;'],
          \ [[2, '/', 'Operator'], [3, '3ns', 'Unit'], [5, 'Stop', 'Statement']])
    call s:Example(['Spec { Category fast {', " delay = 'clk / 2 /* divided clock */" . repeat(' ', 48) . "';",
          \ " offset = 'clk // not closed';", " + 2ns';", '} }', 'Pattern p { V { a=H; } }'],
          \ [[1, 'divided', 'BlockComment'], [2, 'not closed', 'LineComment'],
          \  [3, '2ns', 'Unit'], [5, 'Pattern', 'Block'], [5, 'H;', 'Data']])
  endfor
endfor
let &l:synmaxcol = saved_limit

" Complete waveform definitions must release the next pin even when both
" closing braces are beyond the column limit.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    let &l:synmaxcol = limit
    setlocal syntax=stil
    " Long pin names must fall back without trying every split as a waveform name.
    call s:Example(['Waveforms {', repeat('a', 4000), " { HL { '0ns' H/L; } }",
          \ repeat('b', 128) . " { 01 { '0ns' D/U; /*event*/ '5ns' U/D; } }", '}', 'Stop;'],
          \ [[2, 'HL', 'WaveformChar'], [3, 'bbb', 'Name'], [5, 'Stop', 'Statement']])
    " Both editions inherit all characters at pin level and lh inside ab.
    call s:Example(['Waveforms {', ' some_pins { InheritWaveform wft1.lh; }',
          \ ' some_more_pins {', '  ab { InheritWaveform wft1.bbus_aliases.lh; }',
          \ '  xy { InheritWaveform t.base.edge.01 /* pair */; }',
          \ '  Z { InheritWaveform "table"."shape".Z; }',
          \ ' }', '}', 'Pattern run { IddqTestPoint; }'],
          \ [[1, 'lh;', 'Name'], [3, 'bbus_aliases', 'Name'], [3, 'lh;', 'WaveformChar'],
          \  [4, '01', 'WaveformChar'], [4, 'pair', 'BlockComment'], [5, 'shape', 'String'],
          \  [5, 'Z;', 'WaveformChar'], [8, 'Iddq', 'Statement']])
    " The outer delimiter alone can fall beyond synmaxcol.
    call s:Example(['Waveforms {', " pin { lh { 'TMARK' Z; '@+tic5' L/H; }          }",
          \ " second { 01 { '0ns' D/U; } }", '}', 'Pattern run { Stop; }'],
          \ [[1, 'TMARK', 'Name'], [1, '@', 'Operator'], [1, 'L/H', 'Event'],
          \  [2, 'second', 'Name'], [2, '01', 'WaveformChar'], [4, 'Stop', 'Statement']])
    call s:Example(['Waveforms {', ' pin {',
          \ " lh { IddqTestPoint: 't_anchor' Z; '@1+tic9+50ns' L/H; }",
          \ ' }', " IddqTestPoint { 01 { '0ns' D/U; } }", '}',
          \ 'Pattern run { IddqTestPoint; }'],
          \ [[2, 'Iddq', 'Label'], [2, 't_anchor', 'Name'], [2, 'tic9', 'Name'],
          \  [4, 'Iddq', 'Name'], [4, '01', 'WaveformChar'], [6, 'Iddq', 'Statement']])
    call s:Example(['Waveforms {', ' pin {',
          \ " 01 { ANN {* Pattern:0 Vector:6 TesterCycle:952 *} '2ns' D/U; }",
          \ ' }', " next { LH { '0ns' L/H; } }", '}'],
          \ [[2, 'ANN', 'Statement'], [2, 'TesterCycle', 'Annotation'],
          \  [4, 'next', 'Name'], [4, 'LH', 'WaveformChar']])
    call s:Example(['Waveforms {', ' pin {',
          \ " 01 { Ann {* TESSENT_PRAGMA variable x -pin SI *} '0ns' D/U; }",
          \ ' }', " next { LH { '0ns' L/H; } }", '}'],
          \ [[2, 'variable', 'PragmaKind'], [2, '-pin', 'PragmaOption'],
          \  [4, 'next', 'Name'], [4, 'LH', 'WaveformChar']])
    call s:Example(['Waveforms {'] + repeat([" pin { 01 { '0ns' D/U; '40ns' Z/Z; '60ns' D/U; } }"], 32)
          \ + [' "other}" { HL { ''10ns'' H/L; } }', ' split { 01 {', " '0ns' D/U;",
          \    ' } }', '}', 'Pattern pat { V { pin=H; } }'],
          \ [[1, '01', 'WaveformChar'], [32, 'D/U', 'Event'], [33, 'other}', 'String'],
          \  [33, 'HL', 'WaveformChar'], [33, 'H/L', 'Event'], [34, '01', 'WaveformChar'],
          \  [35, '0ns', 'Unit'], [38, 'Pattern', 'Block'], [38, 'H;', 'Data']])
    call s:Example(['Waveforms {',
          \ " pin shape { 01 { '0ns' D/U; } Z { '12ns' ForceOff; } } // done",
          \ " next { HL { '5ns' H/L; } }",
          \ " split { 01 { '1ns' D/U; // '2ns' D/U; } }", " '4ns' U/D; } }", '}'],
          \ [[1, 'shape', 'Name'], [1, 'Z', 'WaveformChar'], [2, 'HL', 'WaveformChar'],
          \  [3, '2ns', 'LineComment'], [4, 'U/D', 'Event']])
    call s:Example(['Waveforms { pin { 01 {'] + repeat([" '0ns' D/U; '5ns' L/H;"], 33)
          \ + [" '6ns' D/ // gap", ' U;', '} } }', 'Stop;'],
          \ [[1, 'D/U', 'Event'], [32, '5ns', 'Unit'], [33, 'H;', 'Event'],
          \  [34, 'gap', 'LineComment'], [35, 'U;', 'Event'], [37, 'Stop', 'Statement']])
    for block in ['Procedures', 'MacroDefs']
      for header in [[block . repeat(' ', 60) . '{'], [block, 'lib.' . repeat('d', 60) . ' {']]
        setlocal syntax=stil
        call s:Example(header + [' LoopData { V { si=#; } }', '}', 'Pattern p { Stop; }'],
              \ [[len(header), 'LoopData', 'Name'], [len(header), '#', 'Substitution'],
              \  [len(header) + 2, 'Pattern', 'Block']])
      endfor
      setlocal syntax=stil
      call s:Example([block . ' {', ' load {', ' W tp1;', ' Shift {',
            \ ' V { si=' . repeat('#', 64) . '; } } }', ' LoopData { V { p=L; } }',
            \ '}', 'Pattern p { Stop; }'],
            \ [[4, '#', 'Substitution'], [5, 'LoopData', 'Name'], [5, 'L;', 'Data'],
            \  [7, 'Pattern', 'Block']])
      call s:Example([block . ' {', ' load {', ' Loop 10 {', ' Loop 5 {',
            \ ' V { x=' . repeat('1', 64) . '; } } }', ' V { p=LH; }', ' }',
            \ ' LoopData { V { x=H; } }', '}', 'Pattern p { Stop; }'],
            \ [[5, 'V', 'Statement'], [5, 'LH', 'Data'], [7, 'LoopData', 'Name'],
            \  [9, 'Pattern', 'Block']])
      call s:Example([block . ' {', ' load {', ' Loop 10 {', ' Loop 5 {',
            \ ' V { x=' . repeat('1', 64) . '; } } }', ' Fixed { p=H; }',
            \ ' LoopData { V { x=LH; } }', ' }', ' other { LoopData { V { x=H; } } }', '}'],
            \ [[5, 'Fixed', 'Statement'], [6, 'LoopData', 'Block'], [8, 'LoopData', 'Block']])
      call s:Example([block . ' {', ' /* scan */ load' . repeat(' ', 64) . '{',
            \ ' W tp;', ' Shift { V { x=#; } }', ' }', ' lib', ' .' . repeat('d', 64) . ' {',
            \ ' W tp;', ' V { x=#; }', ' }', '}'],
            \ [[1, 'scan', 'BlockComment'], [2, 'W', 'Statement'], [3, 'Shift', 'Statement'],
            \  [6, '.', 'Delimiter'], [7, 'W', 'Statement'], [8, '#', 'Substitution']])
      call s:Example([block . ' {', ' load {', ' V { x=' . repeat('1', 64) . '; } }',
            \ ' LoopData /* scan */ { V { x=LH; } }', '}', 'Pattern p { Stop; }'],
            \ [[3, 'LoopData', 'Name'], [3, 'LH', 'Data'], [5, 'Pattern', 'Block']])
      for table in [' W tp1;', ' WaveformTable lib."tp"; // setup']
        setlocal syntax=stil
        call s:Example([block . ' {', ' load {', table,
              \ ' V { x=' . repeat('1', 64) . '; } }',
              \ ' LoopData { V { p=LH; } }', '}', 'Pattern p { Stop; }'],
              \ [[2, 'W', 'Statement'], [3, 'V', 'Statement'], [3, '11', 'Data'],
              \  [4, 'LoopData', 'Name'], [4, 'LH', 'Data'], [6, 'Pattern', 'Block']])
      endfor
      for vectors in [32, 33, 129]
        call s:Example([block . ' {', ' load { W tab; ' . repeat('V { p=HL; } ', vectors) . '}',
              \ ' LoopData { V { p=HH; } }', '}', 'Pattern p { Stop; }'],
              \ [[1, 'W', 'Statement'], [1, 'HL', 'Data'], [2, 'LoopData', 'Name'],
              \  [2, 'HH', 'Data'], [4, 'Pattern', 'Block']])
      endfor
      call s:Example([block . ' {',
            \ ' load { W tp1; /* } */ V { si=' . repeat('H', 64) . '; } }',
            \ ' LoopData { V { p=LH; } }', '}', 'Pattern p { Stop; }'],
            \ [[1, '/*', 'BlockComment'], [1, 'HH', 'Data'], [2, 'LoopData', 'Name'],
            \  [2, 'LH', 'Data'], [4, 'Stop', 'Statement']])
      call s:Example([block . ' {', ' load { // setup', ' W tp1; // table',
            \ ' Shift {', ' V { si=#; } // data', ' }', ' }', '}', 'Pattern p { Stop; }'],
            \ [[1, '{', 'Delimiter'], [1, 'setup', 'LineComment'], [2, 'table', 'LineComment'],
            \  [3, '{', 'Delimiter'], [4, '#', 'Substitution'], [4, 'data', 'LineComment'],
            \  [5, '}', 'Delimiter'], [6, '}', 'Delimiter'], [8, 'Pattern', 'Block']])
      call s:Example([block . ' {', ' load {', ' Ann {* } *}',
            \ ' ANN {* TESSENT_PRAGMA procedure -type "foo" *}', ' W tp1;',
            \ ' V { si=' . repeat('H', 64) . '; } }', ' LoopData { V { p=%; } }',
            \ '}', 'Pattern p { Stop; }'],
            \ [[2, 'Ann', 'Statement'], [2, '}', 'Annotation'], [3, 'ANN', 'Statement'],
            \  [3, 'procedure', 'PragmaKind'], [3, '-type', 'PragmaOption'],
            \  [4, 'W', 'Statement'], [5, 'HH', 'Data'], [6, 'LoopData', 'Name'],
            \  [6, '%', 'Substitution'], [8, 'Pattern', 'Block']])
      call s:Example([block . ' {', ' load { W tp1; /* }', ' V { dummy=1; } } */',
            \ ' LoopData { V { p=HL; } }', ' }', '}', 'Pattern p { Stop; }'],
            \ [[2, 'dummy', 'BlockComment'], [3, 'LoopData', 'Block'], [3, 'HL', 'Data'],
            \  [6, 'Pattern', 'Block']])
      for verb in ['Call', 'Macro']
        call s:Example([block . ' {', ' load {', ' W tp1;', ' ' . verb . ' lib.more."setup";',
              \ ' V { p=' . repeat('H', 64) . '; } }', ' LoopData { V { p=LH; } }', '}'],
              \ [[3, verb, 'Statement'], [3, 'setup', 'String'], [4, 'HH', 'Data'],
              \  [5, 'LoopData', 'Name'], [5, 'LH', 'Data']])
      endfor
      setlocal syntax=stil
      call s:Example([block . ' lib."' . repeat('d', 64) . '" {',
            \ ' Fixed { W tp1; V { si=#; } }', ' LoopData { V { so=%; } }',
            \ '}', "Pattern Fixed { TimeUnit '1ns'; V { x=H; } }"],
            \ [[0, 'lib', 'Name'], [0, 'ddd', 'String'], [1, 'Fixed', 'Name'],
            \  [1, 'W', 'Statement'], [1, '#', 'Substitution'], [2, 'LoopData', 'Name'],
            \  [2, '%', 'Substitution'], [4, 'Pattern', 'Block'], [4, '1ns', 'Unit']])
      setlocal syntax=stil
      call s:Example([block . ' {', ' lib.' . repeat('x', 64) . ' /* scan */ {',
            \ ' W tp1;', ' Shift { v1: V { si=#; so=###; } }',
            \ ' }', ' Fixed { W tp1; V { si=LH; } }', '}', 'Pattern Fixed { Stop; }'],
            \ [[1, 'lib', 'Name'], [1, '.', 'Delimiter'], [2, 'W', 'Statement'],
            \  [3, 'Shift', 'Statement'], [3, 'v1', 'Label'], [3, '###', 'Substitution'],
            \  [5, 'Fixed', 'Name'], [5, 'LH', 'Data'], [7, 'Stop', 'Statement']])
      setlocal syntax=stil
      call s:Example([block . ' {', ' load { W tp1; V { si=' . repeat('#', 64) . '; } }',
            \ ' LoopData { V { p=H; } }', '}', 'Pattern LoopData { ANN {* Pattern:0 *}',
            \ ' IddqTestPoint;', ' V { x=H; } }', 'Stop;'],
            \ [[1, '#', 'Substitution'], [2, 'LoopData', 'Name'], [4, 'Pattern', 'Block'],
            \  [4, 'ANN', 'Statement'], [5, 'Iddq', 'Statement'], [7, 'Stop', 'Statement']])
      setlocal syntax=stil
      call s:Example([block . ' {', ' load { Shift { V { si=#; } } }' . repeat(' ', 64) . '}',
            \ 'Pattern pat { V { x=H; } }', 'Stop;'],
            \ [[1, 'Shift', 'Statement'], [2, 'Pattern', 'Block'], [3, 'Stop', 'Statement']])
      for shift in g:stil_version == 2023 ? ['Shift', 'ShiftMultiple'] : ['Shift']
        call s:Example([block . ' {', ' load {', ' W tp;', ' ' . shift . ' {',
              \ ' V { "si"=#; }', ' V { "so}"=' . repeat('H', 64) . '; } } }',
              \ ' LoopData { V { p=LH; } }', '}'],
              \ [[4, 'si', 'String'], [4, '#', 'Substitution'], [5, 'so}', 'String'],
              \  [5, 'HH', 'Data'], [6, 'LoopData', 'Name'], [6, 'LH', 'Data']])
        call s:Example([block . ' {', ' load { W tp1; ' . shift . ' { '
              \ . repeat('V { p=HL; } ', 129) . '} }', ' LoopData { V { p=HH; } }', '}'],
              \ [[1, shift, 'Statement'], [1, 'HL', 'Data'], [2, 'LoopData', 'Name']])
        setlocal syntax=stil
        call s:Example([block . ' {', ' load {', ' W tp1;', ' ' . shift . ' {',
              \ ' v1: V { clk=P; }', ' V { si=' . repeat('#', 64) . '; } } }',
              \ ' LoopData { V { p=LH; } }', '}', 'Pattern p { Stop; }'],
              \ [[2, 'W', 'Statement'], [3, shift, 'Statement'], [4, 'v1', 'Label'],
              \  [4, 'P;', 'Data'], [5, '#', 'Substitution'], [6, 'LoopData', 'Name'],
              \  [6, 'LH', 'Data'], [8, 'Pattern', 'Block']])
        call s:Example([block . ' {', ' load {', shift . ' { V { x=' . repeat('L', 64) . '; } }',
              \ ' Fixed { p=H; }', ' }', ' LoopData { V { p=LH; } }', '}', 'Pattern p { Stop; }'],
              \ [[2, shift, 'Statement'], [2, 'LL', 'Data'], [3, 'Fixed', 'Statement'],
              \  [5, 'LoopData', 'Name'], [7, 'Pattern', 'Block']])
        let scan = ' load { W lib."tp"; C { en=1; } ' . shift
              \ . ' { v1: V { si=#; so=###; } V { clk=P; } } V { en=%; } }'
        setlocal syntax=stil
        call s:Example([block . ' {'] + repeat([scan], 33) +
              \ [' LoopData { V { p=1; } }', '}', 'Pattern p { Stop; }'],
              \ [[1, 'tp', 'String'], [1, 'en=', 'Name'], [32, 'W', 'Statement'],
              \  [33, shift, 'Statement'], [34, 'LoopData', 'Name'],
              \  [36, 'Pattern', 'Block']])
        call s:Example([block . ' {', ' load {', ' W lib."tp";',
              \ ' ' . shift . ' { v1: V { si=#; so=###; } } // scan',
              \ ' ANN {* TESSENT_PRAGMA procedure -type "foo" *}',
              \ ' V { p=%; }', ' }', '}', 'Pattern p { Stop; }'],
              \ [[2, 'W', 'Statement'], [2, 'tp', 'String'], [3, shift, 'Statement'],
              \  [3, 'v1', 'Label'], [3, '###', 'Substitution'], [3, 'scan', 'LineComment'],
              \  [4, 'procedure', 'PragmaKind'], [4, '-type', 'PragmaOption'],
              \  [5, '%', 'Substitution'], [8, 'Pattern', 'Block']])
      endfor
      call s:Example([block . ' {', ' Fixed { V { si=H; } // }', ' V { io=L; }', ' }',
            \ ' IddqTestPoint { V { pin=1; } }', '}', 'Pattern pat { V { pin=0; } }'],
            \ [[1, '//', 'LineComment'], [2, 'L;', 'Data'], [4, 'Iddq', 'Name'],
            \  [6, 'Pattern', 'Block']])
      call s:Example([block . ' {', ' Fixed { V { si=#; }' . repeat(' ', 56) . '}',
            \ '}', 'Pattern pat { ANN {* Pattern:0 *} IddqTestPoint;',
            \ ' V { pin=H; } }', 'Stop;'],
            \ [[1, 'Fixed', 'Name'], [1, 'V', 'Statement'], [1, '#', 'Substitution'],
            \  [3, 'Pattern', 'Block'], [3, 'ANN', 'Statement'], [3, 'Iddq', 'Statement'],
            \  [4, 'H;', 'Data'], [5, 'Stop', 'Statement']])
    endfor
  endfor
endfor
let &l:synmaxcol = saved_limit

" A scan or clock list can extend past the syntax column limit.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    let &l:synmaxcol = limit
    setlocal syntax=stil
    " A dense batch must fit a reduced regex budget without changing it.
    let saved_memory = &maxmempattern
    set maxmempattern=256
    try
      if g:stil_version == 2023
        call s:Example(['Timing { FreeRunningClock { pin ' . repeat(' ', 60) . '{',
              \ ' ANN {* ' . repeat('x', 10000) . ' *}', " Period '2ns'; OffState U; }",
              \ " Gated { Period '10ns'; OffState D; }", ' } WaveformTable fast { } }'],
              \ [[3, 'Gated', 'Name'], [4, 'WaveformTable', 'Block']])
      endif
      call s:Example(['SignalGroups {', ' pair = ''' . repeat('"io_west"[3] + ', 1024) . 'clk'' {',
            \ ' ScanOut 289; Base Hex LHX; }', ' last = pin;', '}', 'Pattern p { Stop; }'],
            \ [[1, 'io_west', 'String'], [2, 'ScanOut', 'Property'], [2, 'LHX', 'WaveformChar'],
            \  [3, 'last', 'Name'], [5, 'Pattern', 'Block']])
      call s:Example(['Waveforms {', ' pin { '
            \ . repeat('01 { ' . repeat("'0ns' D/U; ", 32) . '} ', 32) . '}',
            \ " next { 01 { '0ns' D/U; } }", '}', 'Pattern p { Stop; }'],
            \ [[2, 'next', 'Name'], [2, '01', 'WaveformChar'], [2, 'D/U', 'Event'],
            \  [4, 'Pattern', 'Block']])
      call s:Example(['Procedures {', ' load { '
            \ . repeat('Shift { ' . repeat('V { si=#; } ', 32) . '} ', 32) . '}',
            \ '}', 'Pattern p { Stop; }'], [[1, '#', 'Substitution'], [3, 'Pattern', 'Block']])
      call s:Example(['ScanCells {'] + repeat([repeat(' ! "a" CT1;', 32)], 33)
            \ + [' "end}" IddqTestPoint; /* note */', '} ScanOut so;'],
            \ [[1, '!', 'Operator'], [32, 'CT1', 'Name'], [33, 'a"', 'String'],
            \  [34, 'Iddq', 'Name'], [35, 'ScanOut', 'Property']])
    finally
      let &maxmempattern = saved_memory
    endtry
    call s:Example(['ScanCells'] + repeat([' chip.ff[-1] ! chip.q[7..0] // note'], 33)
          \ + [' "a;}" ! ScanEnable;', 'ScanOut so;'],
          \ [[1, '-', 'Operator'], [31, '!', 'Operator'], [32, '..', 'Operator'],
          \  [33, 'note', 'LineComment'], [34, 'ScanEnable', 'Name'], [35, 'ScanOut', 'Property']])
    call s:Example(['ScanCells /* records */' . repeat(' ', 48) . '{',
          \ ' "a" CT1;', ' "b" IddqTestPoint;', ' } ScanOut so;',
          \ 'ScanCells /* names */ "a" "b";', 'ScanIn si;'],
          \ [[0, 'ScanCells', 'Property'], [0, 'records', 'BlockComment'],
          \  [2, 'IddqTestPoint', 'Name'], [3, 'ScanOut', 'Property'],
          \  [4, 'names', 'BlockComment'], [5, 'ScanIn', 'Property']])
    call s:Example(['ScanCells ANN {* note *} // list', ' Ann {* two *} {',
          \ ' "a" CT1;', ' "b" IddqTestPoint;', ' } ScanOut so;'],
          \ [[0, 'ANN', 'Statement'], [0, 'note', 'Annotation'], [1, 'Ann', 'Statement'],
          \  [3, 'IddqTestPoint', 'Name'], [4, 'ScanOut', 'Property']])
    " Tessent cell fields must stop at the closing brace, even off screen.
    call s:Example(['ScanCellType ff {', ' CellIn "split', repeat('x', 65) . '";',
          \ ' CellOut ! q;', '}', 'ScanCellType other { CellIn "a;b" :', ' CellOut; }'],
          \ [[1, 'split', 'String'], [2, 'xxx', 'String'], [3, 'CellOut', 'Property'],
          \  [3, '!', 'Operator'], [5, 'a;b', 'String'], [6, 'CellOut', 'Name']])
    let cell = ' ScanCellType ff { CellIn SI;' . repeat(' ', 56)
    call s:Example(['ScanStructures {', cell . ' CellOut Q; } ANN {* Pattern:0 *}',
          \ ' ScanChain c { ScanLength 2; }', '}'], [[2, 'ScanChain', 'Block']])
    call s:Example(['ScanStructures {', cell . ' CellOut ! Q; }',
          \ ' ScanCellType latch { CellIn "a' . repeat('x', 56) . '}"; /* } */',
          \ ' CellOut ! Q; ' . repeat(' ', 56) . '} // end',
          \ ' ScanChain chain { ScanLength 2; }', '}', 'Signals { ScanCellType In; }'],
          \ [[1, 'CellIn', 'Property'], [2, 'ScanCellType', 'Block'], [2, 'axxx', 'String'],
          \  [3, 'CellOut', 'Property'], [3, '!', 'Operator'], [4, 'ScanChain', 'Block'],
          \  [4, 'ScanLength', 'Property'], [6, 'ScanCellType', 'Name']])
    for keyword in ['ScanCells', 'ScanMasterClock', 'ScanSlaveClock']
      " A continued name can end on the same long line as the list.
      call s:Example([keyword . ' "start', repeat('x', 56) . '; }" . "end" /* ; */;',
            \ 'ScanInversion 1;', keyword . ' /* header', ' ; " } ' . repeat(' ', 56) . '*/ clk;',
            \ 'ScanOut IddqTestPoint;'],
            \ [[1, 'xxx', 'String'], [2, 'ScanInversion', 'Property'], [4, ';', 'BlockComment'],
            \  [5, 'ScanOut', 'Property'], [5, 'Iddq', 'Name']])
      call s:Example([keyword . ' "start', ' end"' . repeat(' ', 56) . ';',
            \ 'Ann {* TESSENT_PRAGMA variable x -pin SI *}', 'ScanIn si;'],
            \ [[1, 'end', 'String'], [2, 'Ann', 'Statement'], [2, 'variable', 'PragmaKind'],
            \  [3, 'ScanIn', 'Property']])
      call s:Example([keyword . ' "start', ' end"' . repeat(' ', 56) . ';',
            \ 'ANN /* gap */', ' {* Pattern:0 Vector:6 *}', 'ScanIn si;',
            \ keyword, ' ANN /* clock or cell */', ' IddqTestPoint;'],
            \ [[2, 'ANN', 'Statement'], [2, 'gap', 'BlockComment'], [3, 'Vector', 'Annotation'],
            \  [4, 'ScanIn', 'Property'], [6, 'ANN', 'Name'], [7, 'Iddq', 'Name']])
      call s:Example([keyword . ' "start', ' end" // ' . repeat(' ', 56) . ';',
            \ ' IddqTestPoint;', 'ScanIn si;'],
            \ [[1, 'end', 'String'], [2, 'Iddq', 'Name'], [3, 'ScanIn', 'Property']])
      call s:Example([keyword, ' "' . repeat('x', 56) . '; // tail"',
            \ ' IddqTestPoint;', 'ScanIn si;'],
            \ [[1, 'xxx', 'String'], [2, 'Iddq', 'Name'], [3, 'ScanIn', 'Property']])
      call s:Example([keyword . ' "start', ' end"' . repeat(' ', 56) . ';',
            \ ' /* boundary */', ' /* port */ ScanIn', ' IddqTestPoint;', 'ScanOut so;'],
            \ [[2, 'boundary', 'BlockComment'], [3, 'port', 'BlockComment'],
            \  [3, 'ScanIn', 'Property'], [4, 'Iddq', 'Name'], [5, 'ScanOut', 'Property']])
      call s:Example([keyword, ' "ScanIn" /* ScanOut so; */ "clk"[2..0]',
            \ ' "first', 'ScanMasterClock" IddqTestPoint;', 'ScanInversion 1;'],
            \ [[1, 'ScanIn', 'String'], [1, 'ScanOut', 'BlockComment'], [1, '..', 'Operator'],
            \  [3, 'ScanMasterClock', 'String'], [3, 'Iddq', 'Name'], [4, 'ScanInversion', 'Property']])
      call s:Example([keyword . ' ' . repeat('"p;q" ', 12) . 'last; // done', 'ScanIn si;',
            \ keyword, '  ' . repeat('clk ', 20) . '; /* ; */', 'ScanOut so;'],
            \ [[0, 'p;q', 'String'], [1, 'ScanIn', 'Property'], [3, 'clk', 'Name'],
            \  [4, 'ScanOut', 'Property']])
      call s:Example([keyword . ' ' . repeat('clk ', 18) . '"p;" /* ; */ // ;',
            \ 'IddqTestPoint;', 'ScanInversion 1;'],
            \ [[1, 'IddqTestPoint', 'Name'], [2, 'ScanInversion', 'Property']])
    endfor
    call s:Example(['ScanCells {', ' "first', ' last" CT1;' . repeat(' ', 56) . '} /* } */',
          \ 'ScanMasterClock clk;', 'ScanInversion 1;'],
          \ [[2, 'last', 'String'], [2, 'CT1', 'Name'], [3, 'ScanMasterClock', 'Property'],
          \  [4, 'ScanInversion', 'Property']])
    call s:Example(['ScanCells {', ' ! ff[1] CT1; chip.q[7] CT2;', ' "a" /* ; } */ "FD1";',
          \ ' /* part */ Include "cells";', ' ANN {* marker *}', ' "ff" IddqTestPoint;',
          \ '}', 'ScanOut so;'],
          \ [[1, '!', 'Operator'], [1, 'CT1', 'Name'], [1, '7', 'Number'], [1, 'CT2', 'Name'],
          \  [2, '/*', 'BlockComment'], [2, 'FD1', 'String'], [3, 'Include', 'Include'],
          \  [4, 'ANN', 'Statement'], [5, 'Iddq', 'Name'], [7, 'ScanOut', 'Property']])
    call s:Example(['ScanLength 20; ScanCells ! ' . repeat('ff ', 20) . ';',
          \ 'ScanIn si;'], [[0, '!', 'Operator'], [1, 'ScanIn', 'Property']])
    for head in [['ScanCells { '], ['ScanCells {', ' "first" CT1;', ' ']]
      setlocal syntax=stil
      let records = repeat('"a;}" CTSIQ; ', 8)
      call s:Example(head[:-2] + [head[-1] . records . '} // end', 'ScanOut so;', '}'],
            \ [[len(head) - 1, 'a;}', 'String'], [len(head), 'ScanOut', 'Property']])
      call s:Example(head[:-2] + [head[-1] . records . '/* } */ // }',
            \ ' "last" IddqTestPoint;', '} ScanOut so;'],
            \ [[len(head), 'IddqTestPoint', 'Name'], [len(head) + 1, 'ScanOut', 'Property']])
    endfor
    call s:Example(['ScanCells {', ' "a" CT1; ANN {* ' . repeat('x', 70) . ' *}',
          \ ' "last" IddqTestPoint;', '} ScanOut so;'],
          \ [[1, 'ANN', 'Statement'], [2, 'IddqTestPoint', 'Name'], [3, 'ScanOut', 'Property']])
    call s:Example(['ScanCells {', ' ANN {* note', repeat('x', 70) . ' *}',
          \ ' "last" IddqTestPoint;', '} ScanOut so;'],
          \ [[2, 'xx', 'Annotation'], [3, 'IddqTestPoint', 'Name'], [4, 'ScanOut', 'Property']])
    for [start, finish, role] in [['/* note', '*/', 'BlockComment'], ['ANN {* note', '*}', 'Annotation']]
      call s:Example(['ScanCells {', start, repeat('x', 70) . ' } ' . finish,
            \ ' "last" IddqTestPoint;', '} ScanOut so;'],
            \ [[2, 'xx', role], [3, 'IddqTestPoint', 'Name'], [4, 'ScanOut', 'Property']])
    endfor
    call s:Example(['ScanCells /* note', repeat('x', 70) . ' ; */', 'IddqTestPoint;', 'ScanOut so;'],
          \ [[1, 'xx', 'BlockComment'], [2, 'IddqTestPoint', 'Name'], [3, 'ScanOut', 'Property']])
    call s:Example(['ScanCells {', repeat('"ff" CT1; ', 8) . '} ScanOut so;',
          \ 'ScanIn si;', 'ScanInversion 0;', '}'],
          \ [[2, 'ScanIn', 'Property'], [3, 'ScanInversion', 'Property']])
    call s:Example(['ScanCells {', repeat('"ff" CT1; ', 8) . '} ScanOut "a*/b";',
          \ 'ScanIn si;', '}'], [[2, 'ScanIn', 'Property']])
    call s:Example(['ScanCells {', ' "first', repeat('x', 70) . '}" CT1;',
          \ ' "last" IddqTestPoint;', '} ScanOut so;'],
          \ [[2, 'xx', 'String'], [3, 'IddqTestPoint', 'Name'], [4, 'ScanOut', 'Property']])
    call s:Example(['ScanCells {'] + repeat([' ! "a//}" CT1; "b" "FD1"; // TODO'], 33)
          \ + [' ANN {* marker *}', ' Include "cells";', ' "chip', ' part" CT2;', '} ScanOut so;'],
          \ [[1, '!', 'Operator'], [2, '//}', 'String'], [31, 'CT1', 'Name'],
          \  [32, 'FD1', 'String'], [33, 'TODO', 'Todo'], [34, 'ANN', 'Statement'],
          \  [35, 'Include', 'Include'], [37, 'part', 'String'], [38, 'ScanOut', 'Property']])
    call s:Example(['ScanCells'] + repeat([' a ! "b;" c'], 33) + [' ! last;', 'ScanOut so;'],
          \ [[1, '!', 'Operator'], [32, 'b;', 'String'], [33, 'c', 'Name'],
          \  [34, 'last', 'Name'], [35, 'ScanOut', 'Property']])
  endfor
endfor
let &l:synmaxcol = saved_limit

" A hidden Header quote must not hide History or the following pattern.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    let gap = repeat(' ', limit + 8)
    for [head, tail] in [
          \ ['Header { Title ' . gap . '"first', 'last";'],
          \ [gap . 'Header { Source "/* literal', '*/ last";'],
          \ ['Header { Title "part" . ' . gap . '"// literal', 'last" . "suffix";'],
          \ ['Header { Title /*' . gap . '*/ "a', 'last";'],
          \ ['Header { Source ' . gap . '"sample', 'V { pin=LH; } last";'],
          \ ['Header { Title ' . gap . '"first', 'Title last" /* note */ ;'],
          \ ['Header { Title "first" . ' . gap . '/* c */ "hi', 'last";'],
          \ ['Header { Source "first" /*' . gap . '*/ . "hi', 'V { pin=LH; } last";'],
          \ ['Header { Title "first" . /*' . gap . '*/ "hi', '/* last";'],
          \ ['Header { Source ' . gap . '/* c */ "hi', 'Title last";'],
          \ ['Header { Title "short"; Source ' . gap . '"ANN {* text *}', 'last";']]
      for visit in [0, 1]
        enew!
        let &l:synmaxcol = limit
        setlocal syntax=stil
        syntax sync fromstart
        call setline(1, [head, tail . ' History { Ann {* rev *} } }',
              \ 'Pattern p { ANN {* TESSENT_PRAGMA variable *}', 'IddqTestPoint; V { pin=LH; } }'])
        if visit
          call synID(1, limit + 1, 1)
        endif
        call s:Check(2, tail[:0], 'String')
        call s:Check(2, 'last', 'String')
        call s:Check(2, 'History', 'Block')
        call s:Check(2, 'rev', 'Annotation')
        call s:Check(3, 'Pattern', 'Block')
        call s:Check(3, 'variable', 'PragmaKind')
        call s:Check(4, 'IddqTestPoint', 'Statement')
        call s:Check(4, 'LH', 'Data')
      endfor
    endfor
    call s:Example(['Header { Title "first" .', gap . '"next', 'last";',
          \ 'Source "start', 'end" . ' . gap . '"next', 'last"; }', 'Stop;'],
          \ [[2, 'last', 'String'], [3, 'Source', 'Property'], [5, 'last', 'String'], [6, 'Stop', 'Statement']])
    call s:Example(['Header { Title "first" . /* gap', gap . '*/ "hi', 'last"; }', 'Stop;'],
          \ [[0, 'gap', 'BlockComment'], [2, 'last', 'String'], [3, 'Stop', 'Statement']])
    call s:Example(['Header { Title "a" /* before */ . /*' . gap . '*/ "hi', 'last"; }', 'Stop;'],
          \ [[0, 'before', 'BlockComment'], [0, '.', 'Delimiter'], [1, 'last', 'String'], [2, 'Stop', 'Statement']])
    for comment in [gap . '/* c */ ', '/*' . gap . '*/ ']
      call s:Example(['Header { Title ' . comment . '"/* hi";',
            \ 'Source "generated"; History { Ann {* rev *} } }', 'Stop;'],
            \ [[1, 'Source', 'Property'], [1, 'History', 'Block'], [2, 'Stop', 'Statement']])
    endfor
    for literal in ['/* text', 'ANN {* text']
      call s:Example(['Header { Title ' . gap . '"' . literal . '";',
            \ 'History { Ann {* rev *} } }', 'Stop;'],
            \ [[1, 'History', 'Block'], [1, 'rev', 'Annotation'], [2, 'Stop', 'Statement']])
    endfor
    for sample in ['Title "first', 'Header { Source "a']
      call s:Example(['/* example', gap . sample, '*/ Header { Title "real"; }', 'Stop;'],
            \ [[2, 'Header', 'Block'], [2, 'real', 'String'], [3, 'Stop', 'Statement']])
    endfor
    if limit == 48
      for path in ['../tool', ';tool']
        enew!
        setlocal synmaxcol=48 syntax=stil
        syntax sync fromstart
        call setline(1, ['Header { Title "first', gap . '";',
              \ 'Source "' . path . '"; History { Ann {* rev *} } }', 'Stop;'])
        call synID(2, 49, 1)
        call s:Check(3, 'Source', 'Property')
        call s:Check(3, 'History', 'Block')
        call s:Check(3, 'rev', 'Annotation')
        call s:Check(4, 'Stop', 'Statement')
      endfor
      for literal in ["don't", '/* literal', 'ANN {* TESSENT_PRAGMA variable']
        enew!
        setlocal synmaxcol=48 syntax=stil
        syntax sync fromstart
        call setline(1, ['Header { Title "first', gap . literal, '"; }', 'IddqTestPoint; V { pin=LH; }'])
        call synID(2, 49, 1)
        call s:Check(3, '"', 'String')
        call s:Check(4, 'IddqTestPoint', 'Statement')
        call s:Check(4, 'LH', 'Data')
      endfor
    endif
    call s:Example(['Header { Date ' . gap . '"Tue Apr 28 12:23:48 EST 1996";',
          \ 'Source "generated"; History { Ann {* rev *} } }', 'Stop;'],
          \ [[1, 'Source', 'Property'], [1, 'History', 'Block'], [2, 'Stop', 'Statement']])
  endfor
endfor
let &l:synmaxcol = saved_limit

" A hidden opening apostrophe must not turn the closing one into an opener.
for g:stil_version in [1999, 2023]
  for limit in [0, 48, 3000]
    let gap = repeat(' ', limit+8)
    let cases = [
          \ ["SignalGroups { g = ", "'a+", "IddqTestPoint'; }", 'IddqTestPoint', 'Name'],
          \ ["V { ", "'a+", "IddqTestPoint'=HL; }", 'HL', 'Data'],
          \ ["V { @1 ", "'a+", "IddqTestPoint'=DU; }", 'DU', 'Event'],
          \ ["PatternBurst b { Termination { ", "'a+", "pin' TerminateHigh; } }", 'TerminateHigh', 'Constant'],
          \ ["Waveforms { ", "'a+", "pin' { 01 { D/U; } } }", '01', 'WaveformChar'],
          \ ["Waveforms { pin { 01 { ", "'t+", "1ns' D/U; } } }", 'D/U', 'Event'],
          \ ["Spec { Category cat { var = ", "'t>=", "1ns'; } }", '1ns', 'Unit'],
          \ ["Spec { Category cat { var = ", "'t+", "1ns'; } }", '1ns', 'Unit'],
          \ ["Timing { WaveformTable t { Period ", "'t+", "2ns'; Waveforms { } } }", 'Waveforms', 'Block']]
    if g:stil_version == 2023
      call extend(cases, [
            \ ["FreeRunningClockStart ", "'a+", "IddqTestPoint';", 'IddqTestPoint', 'Name'],
            \ ["FreeRunningClockStop ", "'a+", "IddqTestPoint';", 'IddqTestPoint', 'Name'],
            \ ["Signals { clk In { FreeRunningClock { Period ", "'t+", "1ns'; Gated; } } }", 'Gated', 'Property']])
    endif
    for [prefix, opening, tail, token, role] in cases
      enew!
      let &l:synmaxcol = limit
      setlocal syntax=stil
      syntax sync fromstart
      call setline(1, [prefix . gap . opening, tail, 'IddqTestPoint; V { pin=LH; }'])
      call s:Check(2, "'", 'Delimiter')
      call s:Check(2, token, role)
      call s:Check(3, 'IddqTestPoint', 'Statement')
      call s:Check(3, 'LH', 'Data')
    endfor
    call s:Example(["Period " . gap . "'a", "';", 'Stop;'],
          \ [[1, "'", 'Delimiter'], [2, 'Stop', 'Statement']])
    call s:Example(["Period " . gap . "'a+", '', '// delay', "1ns';", 'Stop;'],
          \ [[2, '//', 'LineComment'], [3, '1ns', 'Unit'], [4, 'Stop', 'Statement']])
    for [opening, tail, token, role] in [
          \ ["'a+", "/* note */ b' D/U;", 'note', 'BlockComment'],
          \ ["'a+ /* note", "*/ b' D/U;", '*/', 'BlockComment'],
          \ ["'a+ /* note", "} */ b' D/U;", '}', 'BlockComment'],
          \ ["'a+ /* note", "; */ b' D/U;", ';', 'BlockComment'],
          \ ["'a+ /* note", "more */ b' D/U;", 'more', 'BlockComment'],
          \ ["'a+\"x/*", "y\"' D/U;", 'y', 'String'],
          \ ["'a+\"a'b\"+ /* ' */", "b' D/U;", 'b', 'Name']]
      call s:Example(['Waveforms { pin { 01 { ' . gap . opening, tail, '} } }', 'Stop;'],
            \ [[1, token, role], [1, 'D/U', 'Event'], [3, 'Stop', 'Statement']])
    endfor
    let comments = repeat('/*x*/', limit/5 + 2)
    call s:Example(["Waveforms { pin { 01 { " . comments . "'a+/* note", "} */ b' D/U;", '} } }', 'Stop;'],
          \ [[0, '/*x', 'BlockComment'], [1, '}', 'BlockComment'], [1, 'D/U', 'Event'], [3, 'Stop', 'Statement']])
    for tail in ["';", "' // end"]
      call s:Example(["Period 'a+", 'b' . gap . tail, tail ==# "';" ? '' : ';', 'Stop;'],
            \ [[3, 'Stop', 'Statement']])
    endfor
    " Visiting the hidden column can discard the enclosing syntax region.
    " Compare a direct jump with replay after displaying that column.
    for [head, middle, rest, token, role] in [
          \ ["Period ", gap . "'t+", ["D/U';"], 'D/U', 'Name'],
          \ ["Period 'a+", 'b' . gap . "'", ['// delay', ';'], '//', 'LineComment'],
          \ ["Waveforms { pin { 01 { 'a+", 'b' . gap . "'", ['', '/* delay */', 'D/U; } } }'], 'D/U', 'Event'],
          \ ["V { 'a+", 'b' . gap . "'", ['=HL; }'], 'HL', 'Data'],
          \ ['/* test', 'foo ' . gap . "don't", ['*/'], '*/', 'BlockComment'],
          \ ['Waveforms { pin { 01 { /* test', 'foo ' . gap . "'a+", ["*/ '2ns' D/U; } } }"], 'D/U', 'Event'],
          \ ["Spec { Category x { a = 'b+", "c'; d = " . gap . "'t+", ["2ns'; } }"], '2ns', 'Unit'],
          \ ["V { 'a+", "b'=AB; " . gap . "'c+", ["d'=CD; }"], 'CD', 'Data']]
      for visit in [0, 1]
        enew!
        let &l:synmaxcol = limit
        setlocal syntax=stil
        syntax sync fromstart
        call setline(1, [head, middle] + rest + ['IddqTestPoint; V { pin=LH; }'])
        if visit
          call synID(2, limit + 1, 1)
        endif
        call s:Check(3 + len(rest), 'IddqTestPoint', 'Statement')
        call s:Check(3 + len(rest), 'LH', 'Data')
        call s:Check(token ==# '//' ? 3 : 2 + len(rest), token, role)
      endfor
    endfor
    for text in ["// 'a+", "/* 'a+ */", "Ann {* 'a+ *}", "Period 'a+1ns';", "Header { Title \"a'b\"; }"]
      call s:Example([gap . text, 'IddqTestPoint;'], [[1, 'IddqTestPoint', 'Statement']])
    endfor
  endfor
endfor
let &l:synmaxcol = saved_limit

" A hidden quote must end the expression before the next statement.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    let &l:synmaxcol = limit
    setlocal syntax=stil
    let delay = "'1ns / 2" . repeat(' + 2ns', 10) . "'"
    call s:Example([repeat(' ', 40) . "Period '1ns + 2ns';", 'Waveforms { pin { 01 {',
          \ repeat(' ', 47) . "'1ns' D/U;", "'2ns' L/H;", '} } }', 'Stop;'],
          \ [[0, "'", 'Delimiter'], [1, 'Waveforms', 'Block'], [2, "'", 'Delimiter'],
          \  [3, 'L/H', 'Event'], [5, 'Stop', 'Statement']])
    setlocal syntax=stil
    call s:Example(['Period ' . delay . ';', 'Waveforms { pin { 01 {',
          \ delay . " D/U;", "'0ns' D/U;", '} } }', 'Stop;'],
          \ [[0, '1ns', 'Unit'], [1, 'Waveforms', 'Block'], [2, '1ns', 'Unit'],
          \  [3, '0ns', 'Unit'], [3, 'D/U', 'Event'], [5, 'Stop', 'Statement']])
    call s:Example(["Period 'delta /* ' */ +", "  \"a'b\" + 1ns';", 'Stop;'],
          \ [[0, "' */", 'BlockComment'], [1, "a'b", 'String'],
          \  [1, '1ns', 'Unit'], [2, 'Stop', 'Statement']])
  endfor
endfor
let &l:synmaxcol = saved_limit

" A hidden end on a later line must close the vector and any nested data.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    let &l:synmaxcol = limit
    setlocal syntax=stil
    call s:Example(['V { first=1; }', 'C { si=' . repeat('1', 80) . '; }',
          \ 'V { p=H; }', '  Vector { pin=', '  LH; }', 'Condition { clk=P; } Stop;'],
          \ [[1, 'C', 'Statement'], [1, '11', 'Data'], [2, 'V', 'Statement'],
          \  [2, 'p=', 'Name'], [3, 'Vector', 'Statement'], [4, 'LH', 'Data'],
          \  [5, 'Condition', 'Statement'], [5, 'P;', 'Data'], [5, 'Stop', 'Statement']])
    call s:Example(['V {', 'io=' . repeat('1', 80) . ';', '}', 'V { test=1; }'],
          \ [[0, '{', 'Delimiter'], [1, '11', 'Data'], [2, '}', 'Delimiter'],
          \  [3, 'V', 'Statement'], [3, '1;', 'Data']])
    call s:Example(['V {', 'io=1;', ' }', 'V { test=1; }'],
          \ [[0, '{', 'Delimiter'], [1, '1;', 'Data'], [2, '}', 'Delimiter'],
          \  [3, 'V', 'Statement'], [3, '1;', 'Data']])
    call s:Example(['V {', repeat('p', 60) . '=// end', '10;', '}', 'V { test=1; }'],
          \ [[0, '{', 'Delimiter'], [1, 'pp', 'Name'], [2, '10', 'Data'],
          \  [3, '}', 'Delimiter'], [4, 'V', 'Statement']])
    call s:Example(['V {', 'io=1; //' . repeat('x', 80), '}', 'V { test=1; }'],
          \ [[0, '{', 'Delimiter'], [1, '1;', 'Data'], [1, 'xx', 'LineComment'],
          \  [2, '}', 'Delimiter'], [3, 'V', 'Statement']])
    " Read consecutive lines in display order, including the first-column brace.
    call s:Example(repeat(['V {', 'io=H;', 'clk=L;', '}'], 17)
          \ + ['Condition { si=LH; // last', '} // end', 'Stop;'],
          \ [[0, '{', 'Delimiter'], [1, 'H;', 'Data'], [2, 'L;', 'Data'],
          \  [3, '}', 'Delimiter'], [4, 'V', 'Statement'], [5, 'io', 'Name'],
          \  [63, '}', 'Delimiter'], [64, 'V', 'Statement'], [67, '}', 'Delimiter'],
          \  [68, 'LH', 'Data'], [69, '}', 'Delimiter'], [69, 'end', 'LineComment'],
          \  [70, 'Stop', 'Statement']])
    for [prefix, value, suffix, role] in [
          \ ['si=', '01', '; }', 'Data'],
          \ ['/* } */ "a}b"=', 'LH', '; }', 'Data'],
          \ ['bus { ', '01', '; } }', 'Data'],
          \ ['@30 pin=', 'DU', '; }', 'Event'],
          \ ['@40 { pin=', 'DU', '; } }', 'Event']]
      setlocal syntax=stil
      call s:Example(['V {', ' clk=P;', prefix . repeat(value, 80) . suffix,
            \ 'Stop;', 'V { next=H; }'],
            \ [[2, value, role], [3, 'Stop', 'Statement'], [4, 'V', 'Statement'],
            \  [4, 'next', 'Name'], [4, 'H;', 'Data']])
      setlocal syntax=stil
      call s:Check(line('$') - 1, 'Stop', 'Statement')
    endfor
    for [opener, value, role] in [['bus {', '01', 'Data'], ['@30 {', 'p=DU', 'Event']]
      setlocal syntax=stil
      call s:Example(['V {', opener, '  ' . value . repeat(value[-2:], 80) . '; } }', 'Stop;'],
            \ [[2, value[-2:], role], [3, 'Stop', 'Statement']])
      call s:Example(['V {', opener, '  ' . value . repeat(value[-2:], 80) . '; }', '}', 'Stop;'],
            \ [[2, value[-2:], role], [4, 'Stop', 'Statement']])
    endfor
    setlocal syntax=stil
    call s:Example(['V {', ' Ann {* x } y *}', 'si=' . repeat('0', 80) . '; }', 'Stop;'],
          \ [[1, 'y', 'Annotation'], [2, 'si', 'Name'], [3, 'Stop', 'Statement']])
    setlocal syntax=stil
    call s:Example(['V {', ' /* note }', ' */ si=' . repeat('0', 80) . '; }', 'Stop;'],
          \ [[1, 'note', 'BlockComment'], [2, 'si', 'Name'], [3, 'Stop', 'Statement']])
    setlocal syntax=stil
    call s:Example(['V {', ' clk=P;', 'si=' . repeat('0', 80) . '; /* } */',
          \ '  other=H; } Stop;'], [[3, 'other', 'Name'], [3, 'H;', 'Data'], [3, 'Stop', 'Statement']])
    call s:Example(['V {', ' bus { ' . repeat('0', 80) . '; }',
          \ ' next=H; } Stop;'], [[2, 'next', 'Name'], [2, 'H;', 'Data'], [2, 'Stop', 'Statement']])
    call s:Example(['V {', ' clk=P;', 'si=' . repeat('0', 80) . '; // }',
          \ ' next=H; } Stop;'], [[3, 'H;', 'Data'], [3, 'Stop', 'Statement']])
    call s:Example(['V {', ' clk=P;', 'si=' . repeat('0', 80) . '; } // end',
          \ 'Stop;'], [[3, 'Stop', 'Statement']])
    call s:Example(['V {', ' clk=P;', 'si=' . repeat('0', 80) . '; } /* end } */',
          \ 'Stop;'], [[3, 'Stop', 'Statement']])
    " Clause 22 statements can follow the hidden end of argument data.
    call s:Example(['Call lib."setup"; Macro lib."load"; Call reset; Stop;',
          \ 'Call init { x=H; } /* } */ Macro bar { y=LH; } Stop;',
          \ 'Call "one;two"; ANN {* Pattern:0 *} IddqTestPoint;',
          \ 'Call lib."setup"; /* label */ done: V { sig=1; }'],
          \ [[0, 'setup', 'String'], [0, 'Macro', 'Statement'], [0, 'load', 'String'],
          \  [0, 'reset', 'Name'], [1, 'H;', 'Data'], [1, '/*', 'BlockComment'],
          \  [1, 'bar', 'Name'], [1, 'LH', 'Data'], [2, 'one;', 'String'],
          \  [2, 'ANN', 'Statement'], [2, 'Iddq', 'Statement'], [3, 'done', 'Label'],
          \  [3, 'V {', 'Statement'], [3, '1;', 'Data']])
    call s:Example(repeat(['Call setup;', ' Macro lib."load" { si=01HX; }'], 8)
          \ + ['Call lib', ' .Fixed { si=LH; }', 'Macro lib /* target */ .load { clk=P; }',
          \    'Call reset', ' { si=HL; }', 'Macro do_reset; // done', 'Stop;'],
          \ [[0, 'Call', 'Statement'], [14, 'setup', 'Name'], [15, 'Macro', 'Statement'],
          \  [15, 'load', 'String'], [15, '01HX', 'Data'], [16, 'lib', 'Name'],
          \  [17, '.', 'Delimiter'], [17, 'Fixed', 'Name'], [17, 'LH', 'Data'],
          \  [18, 'target', 'BlockComment'], [18, 'P;', 'Data'], [20, 'HL', 'Data'],
          \  [21, 'done', 'LineComment'], [22, 'Stop', 'Statement']])
    call s:Example(['Call lib.load { si=1; /* note */ clk=P; }', 'Macro reset',
          \ ' { @10 pin=DU; }', 'Call load {', ' bus { ' . repeat('H', 60) . '; } ANN {* note *}',
          \ ' next=HL; }', 'Stop;'],
          \ [[0, 'note', 'BlockComment'], [0, 'P;', 'Data'], [1, 'Macro', 'Statement'],
          \  [2, '{', 'Delimiter'], [2, 'DU', 'Event'], [4, 'HH', 'Data'],
          \  [5, 'next', 'Name'], [5, 'HL', 'Data'], [6, 'Stop', 'Statement']])
    for continuation in [[" 'p+q'=LH; }"], [' // next pin', ' next=LH; }'],
          \ [' Ann {* another *}', ' next=LH; }'], [' ANN {* another *}', ' next=LH; }'],
          \ [' next', ' =LH; }'], [' /* next', ' pin */ next=LH; }']]
      setlocal syntax=stil
      call s:Example(['Call load {', ' scan=' . repeat('H', 48) . '; bus { 00; } Ann {* note *}']
            \ + continuation + ['Stop;'], [[1 + len(continuation), 'LH', 'Data'],
            \ [1 + len(continuation), '=', 'Operator'], [2 + len(continuation), 'Stop', 'Statement']])
      if continuation[0] ==# ' next'
        call s:Check(line('$') - 2, 'next', 'Name')
      endif
    endfor
    call s:Example(['Call lib."' . repeat('x', 64) . '" {',
          \ ' si=01HX;', ' clk=P; }', 'Macro ' . repeat('a', 62) . ' {',
          \ ' @5 pin=DU;', ' other[-2..1]=HL; }', 'V { x=H; }'],
          \ [[0, 'lib', 'Name'], [0, '.', 'Delimiter'], [0, 'xxx', 'String'],
          \  [1, '01HX', 'Data'], [2, 'P;', 'Data'], [3, 'aaa', 'Name'],
          \  [4, 'DU', 'Event'], [5, '-', 'Operator'], [5, '..', 'Operator'],
          \  [5, 'HL', 'Data'], [6, 'V', 'Statement']])
    call s:Example(['Macro top.' . repeat('m', 64) . ' /* start */ {',
          \ ' ANN {* Pattern:0 *}', ' "bus"=\r2 LL; }',
          \ 'Call "x' . repeat('x', 64) . '{";', 'Goto done;', 'done: Stop;'],
          \ [[1, 'ANN', 'Statement'], [1, 'Pattern:0', 'Annotation'], [2, '\r2', 'Flag'],
          \  [2, 'LL', 'Data'], [4, 'Goto', 'Statement'], [5, 'done', 'Label']])
    let trailers = ['Goto done;', 'Call setup;', 'Macro lib."reset}"; // note',
          \ 'W lib /* table */ . /* group */ fast;', 'Call lib /* path */ .foo;', 'BreakPoint;',
          \ 'ScanChain /* chain */ scan;', 'Ann {* note } *}', 'ANN /* note */ {* Pattern:0 *}',
          \ 'top.lib: W slow;', '"first"."second": W slow;', 'done /*1*/ /*2*/ : Stop;',
          \ 'after: W slow;', '"pattern 1": Macro load;', 'Stop; done /* label */ : IDDQTestPoint;',
          \ 'W slow; Stop;', 'Call setup; /* } */ Macro lib."reset}"; Goto done;',
          \ 'ANN {* Pattern:1 *} W fast;', 'W fast; Ann {* } *} IddqTestPoint;',
          \ 'Ann /*a*/ /*b*/ {* note *}', 'ANN /*a*/ /*b*/ {* TESSENT_PRAGMA variable x *}',
          \ 'lib. /*a*/ /*b*/ start: W fast;', 'done: /*a*/ /*b*/ Stop;',
          \ 'Include "file.stil" IfNeed Pattern;', 'V { clk=P; }', 'Call load { pin=H; }',
          \ 'Call test { cnt := (2*3); }', 'Macro calc { cnt := (6/2); }',
          \ 'MatchLoop 5 { V { io=H; } BreakPoint { V { } } }',
          \ repeat('W tp; ', 129) . 'Stop; // end']
    if g:stil_version == 1999
      call extend(trailers, ['IDDQ TestPoint;', 'IDDQ /* measurement */ TestPoint;',
            \ 'W slow; IDDQ TestPoint;', 'IDDQ /*a*/ /*b*/ TestPoint;'])
    else
      call extend(trailers, ['FreeRunningClockStart clk;', 'FreeRunningClockStop lib.clk;',
            \ 'FreeRunningClockStart clk[0];', "FreeRunningClockStop 'clk1 + clk2';",
            \ 'FreeRunningClockStart clk[/* bit */ 1];', 'FreeRunningClockStop clk[1 /* bit */ ];',
            \ 'FreeRunningClockStart clk[0]; FreeRunningClockStop clk[0];'])
    endif
    for tail in trailers
      setlocal syntax=stil
      call s:Example(['Call load {', ' clk=P;', ' si=' . repeat('H', 80) . '; } ' . tail,
            \ ' IddqTestPoint;', 'done: V { x=H; }'],
            \ [[2, 'HH', 'Data'], [3, 'IddqTestPoint', 'Statement'], [4, 'done', 'Label'],
            \  [4, 'V', 'Statement'], [4, 'H;', 'Data']])
      call s:Example(['Macro lib.reset {', ' clk=P;', ' @10 { p=' . repeat('DU', 36) . '; } } ' . tail,
            \ ' Call Fixed { si=LH; }', ' Stop;'],
            \ [[2, 'DU', 'Event'], [3, 'Call', 'Statement'], [3, 'Fixed', 'Name'],
            \  [3, 'LH', 'Data'], [4, 'Stop', 'Statement']])
    endfor
    for tail in ['W fast;', 'WaveformTable lib."a}b"; // end', 'IddqTestPoint;', 'Stop;',
          \ 'W fast; // /*', '// /*']
      setlocal syntax=stil
      call s:Example(['V {', ' clk=P;', 'si=' . repeat('0', 80) . '; } /* } */ ' . tail,
            \ 'Stop;', 'V { next=H; }', '/* reset */'], [[3, 'Stop', 'Statement'], [4, 'V', 'Statement'],
            \ [4, 'next', 'Name'], [4, 'H;', 'Data']])
    endfor
    call s:Example(['V { a=1; ' . repeat('/* x */ ', 17) . 'b=H; } // /*',
          \ 'Stop;', '/* reset */'], [[1, 'Stop', 'Statement']])
    call s:Example(['V {', 'clk=P;', 'si=' . repeat('0', 80) . '; /* } W fast; */',
          \ ' ANN=H; } Stop;'], [[3, 'ANN', 'Name'], [3, 'H;', 'Data'], [3, 'Stop', 'Statement']])
    call s:Example(['V { a=' . repeat('1', 60) . '; /* open', ' still */ pin=H; }',
          \ 'V { a=' . repeat('1', 60) . ' /* open', ' still */ pin; }'],
          \ [[1, 'still', 'BlockComment'], [1, 'pin', 'Name'], [1, '=', 'Operator'],
          \  [1, 'H;', 'Data'], [3, 'pin', 'Data']])
    call s:Example(['Call load {', 'clk=P;', 'si=' . repeat('0', 80) . '; /* open',
          \ 'still */ cnt := (1 + 2); }', 'Stop;'],
          \ [[3, 'still', 'BlockComment'], [3, 'cnt', 'Name'], [3, ':=', 'Operator'],
          \  [3, '2', 'Number'], [4, 'Stop', 'Statement']])
    call s:Example(repeat(['V { a=1; /* } // */ ANN=H; }'], 17) + [
          \ 'C { "/* pin */"=L /* ; } */ H; /* x */ b=U; }',
          \ 'V { a=1; /* first */ b=H; /* open }',
          \ ' still */ c=P; } // }', 'ANN {* Pattern:0 *} Stop;'],
          \ [[0, '//', 'BlockComment'], [1, 'ANN', 'Name'], [15, 'H;', 'Data'],
          \  [16, 'V', 'Statement'], [17, 'pin', 'String'], [17, 'H;', 'Data'],
          \  [17, 'b=', 'Name'], [18, 'b=', 'Name'], [19, 'still', 'BlockComment'],
          \  [19, 'P;', 'Data'], [19, '//', 'LineComment'], [20, 'ANN', 'Statement'],
          \  [20, 'Stop', 'Statement']])
    call s:Example(['V { a=H; } // V { b=0; } /*', 'C { "a//b"=L; }// TODO }',
          \ 'Vector { ANN=1; } // TODO ' . repeat('x', 80), 'V { last=P; }', 'Stop;'],
          \ [[0, 'b=', 'LineComment'], [1, 'a//', 'String'], [1, 'TODO', 'Todo'],
          \  [2, 'ANN', 'Name'], [3, 'V', 'Statement'], [3, 'P;', 'Data'],
          \  [4, 'Stop', 'Statement']])
    for verb in ['V', 'Cap']
      setlocal syntax=stil
      call s:Example([verb . ' { a=H; } // TODO ' . repeat('x', 80),
            \ verb . ' { next=H; }', 'Stop;'],
            \ [[0, 'TODO', 'Todo'], [1, 'next', 'Name'], [2, 'Stop', 'Statement']])
      call s:Example([verb . ' { a=' . repeat('1', 60) . '; } // /*',
            \ 'V { next=H; }', 'Stop;', '/* reset */'],
            \ [[1, 'V', 'Statement'], [1, 'H;', 'Data'], [2, 'Stop', 'Statement']])
    endfor
    " Complete offset rows can be batched. A split pair must use the
    " normal event rules, including an annotation before the next pin.
    call s:Example(['V {'] + repeat([' @10 io=DU; // TODO note', ' @20 { pin=H; io=LU; } // TODO tail'], 17)
          \ + [' @30 { pin=', ' LH; ANN {* Pattern:1 *}', ' io=DU; }', ' other=HH; } Stop;'],
          \ [[1, '@', 'Operator'], [31, 'DU;', 'Event'], [32, 'pin', 'Name'], [32, 'LU;', 'Event'],
          \  [31, 'TODO', 'Todo'], [31, 'note', 'LineComment'], [32, 'TODO', 'Todo'], [32, 'tail', 'LineComment'],
          \  [33, '10', 'Number'], [34, '{', 'Delimiter'], [35, 'pin', 'Name'], [36, 'LH', 'Event'],
          \  [36, 'Pattern', 'Annotation'], [37, 'DU', 'Event'], [38, 'HH', 'Data'], [38, 'Stop', 'Statement']])
    " A hidden timed semicolon releases the next offset or pin.
    for trailer in [';', '; /* end */', '; // ; }', '; ANN {* Pattern:1 *}']
      setlocal syntax=stil
      call s:Example(['V {', ' clk=P;', ' @10 p=' . repeat('DU', 40) . trailer,
            \ ' @20 { pin=DU; }', ' other=HH; } Stop;'],
            \ [[2, 'DU', 'Event'], [3, '@', 'Operator'], [3, 'pin', 'Name'], [3, 'DU', 'Event'],
            \  [4, 'HH', 'Data'], [4, 'Stop', 'Statement']])
      call s:Example(['Call load {', ' clk=P;', ' @10 { p=' . repeat('DU', 40) . trailer,
            \ ' pin=LU; }', ' other=HH; } Stop;'],
            \ [[3, 'pin', 'Name'], [3, 'LU', 'Event'], [4, 'HH', 'Data'], [4, 'Stop', 'Statement']])
    endfor
    " An inner brace can be followed by another assignment on the same
    " hidden part of the line. The following pin still belongs to the vector.
    for [body, continuation, role] in [
          \ [' @10 { p=' . repeat('DU', 40) . '; } @20 { io=', ' LH; }', 'Event'],
          \ [' @10 { p=' . repeat('DU', 40) . '; } @20 {', ' io=LH; }', 'Event'],
          \ [' @10 { p=' . repeat('DU', 40) . '; } @20 io=', ' LH;', 'Event'],
          \ [' bus { ' . repeat('H', 80) . '; } bus2 {', ' LH; }', 'Data']]
      setlocal syntax=stil
      call s:Example(['V {', ' clk=P;', body, continuation, ' other=HH; } Stop;'],
            \ [[3, 'LH', role], [4, 'HH', 'Data'], [4, 'Stop', 'Statement']])
    endfor
    for body in [' bus { ' . repeat('H', 80) . '; }', ' @10 { p=' . repeat('DU', 40) . '; }',
          \ ' lib.bus { ' . repeat('H', 80) . '; }', ' arr[2] { ' . repeat('H', 80) . '; }',
          \ ' bus { /* } */ ' . repeat('H', 80) . '; }', ' @10 { "a}b"=' . repeat('DU', 40) . '; }']
      for tail in ['', ' /* } */ next=H;', ' ANN {* Pattern:0 } *}']
        setlocal syntax=stil
        call s:Example(['Procedures {', ' load {', ' V {', ' clk=P;', body . tail,
              \ ' } Stop;', ' }', ' send { V { io=LH; } }', '}'],
              \ [[5, '}', 'Delimiter'], [5, 'Stop', 'Statement'], [6, '}', 'Delimiter'],
              \  [7, 'send', 'Name'], [7, '{', 'Delimiter'], [7, 'LH', 'Data']])
      endfor
      for tail in [' next=', ' "pin"=H', ' /* } */ x[2]=', ' next= // ; }']
        setlocal syntax=stil
        call s:Example(['V {', ' clk=P;', body . tail, ' LH; } Stop;'],
              \ [[3, 'LH', 'Data'], [3, 'Stop', 'Statement']])
      endfor
      for tail in [' pin=H;', ' /* } */ next=H;', ' b=0; /* } */']
        setlocal syntax=stil
        call s:Example(['V {', ' clk=P;', body . tail, ' ANN=H; } Stop;'],
              \ [[3, 'ANN', 'Name'], [3, 'H;', 'Data'], [3, 'Stop', 'Statement']])
        call s:Example(['Call load {', ' clk=P;', body . tail, ' @30 io=LU; } Stop;'],
              \ [[3, 'LU;', 'Event'], [3, 'Stop', 'Statement']])
      endfor
    endfor
    for next_pin in [' /* note */ next=H;', ' next /* note */ =H;', ' next { H; }']
      setlocal syntax=stil
      call s:Example(['V {', ' bus { ' . repeat('0', 80) . '; }', next_pin . ' } Stop;'],
            \ [[2, 'next', 'Name'], [2, 'H;', 'Data'], [2, 'Stop', 'Statement']])
    endfor
    " A dot can continue either a pin or a label. Inspect the suffix.
    if limit
      let saved_budget = &maxmempattern
      set maxmempattern=256
      try
        call s:Example(['V {', ' clk=P;', ' @10 { p=' . repeat('DU', 40) . '; } }',
              \ 'V ' . repeat('/*x*/', 3000) . ' { x=H; }', 'Stop;'],
              \ [[3, 'V', 'Statement'], [4, 'Stop', 'Statement']])
      finally
        let &maxmempattern = saved_budget
      endtry
    endif
    for name in ['lib.done', 'lib /* path */ . "done"', '"lib".done']
      setlocal syntax=stil
      call s:Example(['V {', ' @10 { p=' . repeat('DU', 40) . '; } }',
            \ name . ' /* label */', ': V { x=H; }', 'Stop;'],
            \ [[2, name, 'Label'], [3, 'V', 'Statement'], [3, 'H;', 'Data'], [4, 'Stop', 'Statement']])
      call s:Example(['V {', ' bus { ' . repeat('H', 80) . '; }',
            \ name . ' /* pin */', ' =LH; } Stop;'],
            \ [[3, 'LH', 'Data'], [3, 'Stop', 'Statement']])
    endfor
    call s:Example(['V {', ' clk=P;', 'si=' . repeat('0', 80) . '; }',
          \ 'V { pin=H; } Stop;'], [[3, 'V', 'Statement'], [3, 'H;', 'Data'], [3, 'Stop', 'Statement']])
    call s:Example(['V {', ' bus { ' . repeat('0', 80) . '; }', ' Fixed=H; } Stop;'],
          \ [[2, 'Fixed', 'Name'], [2, 'H;', 'Data'], [2, 'Stop', 'Statement']])
    for [head, body, tail] in [['Call load {', ' i := (', '); }'],
          \ ['Macro send {', ' count := ', '; }'], ['V { pin=', ' ', '; }']]
      setlocal syntax=stil
      call s:Example([head, ' ', body . repeat('1', 80) . tail, 'Stop;'],
            \ [[3, 'Stop', 'Statement']])
    endfor
    setlocal syntax=stil
    call s:Example(['V {', repeat('p', 80) . '=', repeat('H', 80) . '; }', 'Stop;'],
          \ [[2, 'HH', 'Data'], [3, 'Stop', 'Statement']])
    " Clause 21 data may continue across several lines after a hidden =.
    for head in ['V {', 'Condition {', 'Call load {', 'Macro lib.shift_one {']
      let pin = repeat('p', 64)
      call s:Example([head, ' clk=P;', pin . '=', ' LH', ' \r2 HL // data',
            \ ' LL; next=H; }', 'Stop;'],
            \ [[2, 'pp', 'Name'], [3, 'LH', 'Data'], [4, '\r2', 'Flag'],
            \  [4, 'HL', 'Data'], [4, 'data', 'LineComment'], [5, 'LL', 'Data'],
            \  [5, 'next', 'Name'], [5, 'H;', 'Data'], [6, 'Stop', 'Statement']])
      call s:Example([head . ' ' . pin . '=', ' #10', ' %', ' LH; }', 'Stop;'],
            \ [[1, '#', 'Substitution'], [1, '10', 'Data'], [2, '%', 'Substitution'],
            \  [3, 'LH', 'Data'], [4, 'Stop', 'Statement']])
      call s:Example([head . ' ' . pin . '=', ' LH /* } */', '', '// more', ' HL; }',
            \ 'Stop;'], [[1, 'LH', 'Data'], [1, '}', 'BlockComment'], [3, 'more', 'LineComment'],
            \  [4, 'HL', 'Data'], [5, 'Stop', 'Statement']])
      call s:Example([head, ' clk=P;', pin . '=HL;', ' next', ' =LL;', ' ANN {* Pattern:0 *}',
            \ ' final=H; }', 'Stop;'],
            \ [[3, 'next', 'Name'], [4, 'LL', 'Data'], [5, 'ANN', 'Statement'],
            \  [5, 'Pattern:0', 'Annotation'], [6, 'final', 'Name'], [7, 'Stop', 'Statement']])
    endfor
  endfor
endfor
let &l:synmaxcol = saved_limit
setlocal syntax=stil

" A semicolon at column one can precede another long assignment.
setlocal synmaxcol=48 syntax=stil
call s:Example(['V { a=H', '; clk=' . repeat('P', 50) . '; }', 'Stop;', 'W t;'],
      \ [[1, ';', 'Operator'], [1, 'clk', 'Name'], [1, 'PP', 'Data'],
      \  [2, 'Stop', 'Statement'], [3, 'W', 'Statement']])
let &l:synmaxcol = saved_limit
setlocal syntax=stil

" Leading comments can precede either continued data or a fresh pin.
setlocal synmaxcol=48 syntax=stil
call s:Example(['V { si=' . repeat('0', 64) . ';', '/* note */ clk=H; } Stop;',
      \ 'V { so=' . repeat('H', 64) . ';', ' /* * */ /* b */ "out"=X; }',
      \ 'V { in1=0', '/* data */ LH; /* pin */ clk=H; }'],
      \ [[1, 'note', 'BlockComment'], [1, 'clk', 'Name'], [1, '=', 'Operator'], [1, 'H;', 'Data'],
      \  [3, 'out', 'String'], [3, 'X;', 'Data'], [5, 'LH', 'Data'], [5, 'clk', 'Name']])
let &l:synmaxcol = saved_limit
setlocal syntax=stil

" The assignment recovery check must not backtrack over every space or
" comment character in a long data line (E363).
setlocal synmaxcol=0 syntax=stil
for gap in [repeat(' ', 10000), ' /*' . repeat('H', 10000) . '*/ ', repeat('/*a*/ ', 10000)]
  call s:Example(['V { a=', 'H' . gap . 'X;', 'clk=P; } Stop;'],
        \ [[1, 'H', 'Data'], [1, 'X;', 'Data'], [2, 'clk', 'Name'], [2, 'Stop', 'Statement']])
endfor
let &l:synmaxcol = saved_limit
setlocal syntax=stil

" IEEE 1450.1-2005 section 9.1. Nested declarations can end without a semicolon.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['Variables /* scope */ lib.ctl {',
        \ '  IntegerConstant SIZE := 0xFF;',
        \ '  Integer idx { Usage Test; InitialValue (SIZE - 1); }',
        \ '  SignalVariable bus[7..0] { Base Hex 01; Alignment LSB; InitialValue \r2 FF; }',
        \ '  WFCConstant RESET = HL; Integer i; SignalVariable Test;',
        \ '  Ann {* done *} } Stop;',
        \ 'Signals { IntegerConstant In; SignalVariable Out; InitialValue In; WFCConstant Out; }'],
        \ [[0, 'Variables', 'Block'], [0, 'scope', 'BlockComment'], [0, 'ctl', 'Name'],
        \  [1, 'IntegerConstant', 'Type'], [1, ':=', 'Operator'], [1, '0xFF', 'Number'],
        \  [2, 'Integer', 'Type'], [2, 'Usage', 'Property'], [2, 'Test', 'Constant'],
        \  [2, 'InitialValue', 'Property'], [2, 'SIZE', 'Name'], [2, '-', 'Operator'],
        \  [3, 'SignalVariable', 'Type'], [3, '..', 'Operator'], [3, 'Base', 'Property'],
        \  [3, 'Hex', 'Constant'], [3, '01', 'WaveformChar'], [3, 'Alignment', 'Property'],
        \  [3, 'LSB', 'Constant'], [3, 'InitialValue', 'Property'], [3, '\r2', 'Flag'],
        \  [3, 'FF', 'Data'], [4, 'WFCConstant', 'Type'], [4, 'RESET', 'Name'],
        \  [4, '=', 'Operator'], [4, 'HL', 'WaveformChar'], [4, 'Integer', 'Type'],
        \  [4, 'SignalVariable', 'Type'], [4, 'Test', 'Name'], [5, 'Ann', 'Statement'],
        \  [5, 'Stop', 'Statement'], [6, 'IntegerConstant', 'Name'], [6, 'SignalVariable', 'Name'],
        \  [6, 'InitialValue', 'Name'], [6, 'WFCConstant', 'Name']])
endfor

" IEEE 1450.1 sections 12 and 13. Keep names distinct from references and events.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['PatternBurst bundle { Variables /* domain */ lib.ctl;',
        \ ' PatSet { Variables; check { Variables Fixed; } }',
        \ ' PatList { If { If (idx :== 0xFF); While /* guard */ (idx < SIZE); } }',
        \ ' ParallelPatList Independent { While { If (done); Extend; } } }',
        \ 'Timing { Variables "scope"; }',
        \ 'Procedures { PatSet { V { If=H; While=L; } } }'],
        \ [[0, 'Variables', 'Block'], [0, 'ctl', 'Name'], [1, 'PatSet', 'Block'],
        \  [1, 'Variables;', 'Name'], [1, 'Variables Fixed', 'Block'], [1, 'Fixed', 'Name'],
        \  [2, 'If {', 'Name'], [2, 'If (', 'Statement'], [2, '0xFF', 'Number'], [2, 'While', 'Statement'],
        \  [3, 'While', 'Name'], [3, 'If', 'Statement'], [3, 'Extend', 'Statement'],
        \  [4, 'Variables', 'Block'], [4, 'scope', 'String'], [5, 'PatSet', 'Name'],
        \  [5, 'If', 'Name'], [5, 'While', 'Name']])
  call s:Example(["Waveforms { S { Ss { '0ns' S/s; '1ns' CompareSubstitute/CompareSubstituteWindow; } } }",
        \ 'Signals { CompareSubstitute In; CompareSubstituteWindow Out; }', 'V { s=Ss; }'],
        \ [[0, 'S {', 'Name'], [0, 'Ss', 'WaveformChar'], [0, 'S/', 'Event'], [0, 's;', 'Event'],
        \  [0, 'CompareSubstitute/', 'Event'], [0, 'CompareSubstituteWindow', 'Event'],
        \  [1, 'CompareSubstitute ', 'Name'], [1, 'CompareSubstituteWindow', 'Name'],
        \  [2, 's=', 'Name'], [2, 'Ss', 'Data']])
endfor

" IEEE 1450.1 sections 5.8 and 14.1. Annex L also uses lowercase if.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['ScanStructures scan { InheritScanStructures lib.base; ScanChain sc {',
        \ '  ScanEnable ~(a /* group */ & "b") ^~ // next',
        \ '    (en[-1..1] | ScanEnable) ~^ ctl; ScanLength 7;',
        \ '  ScanEnable (p & q) ScanOut so;',
        \ '  ScanCellType ff { Ann {* pins *} If /* mode */ (mode :== 2)',
        \ '    CellIn ! MASTER SHADOW ! SLAVE; if (mode > 0) CellOut SLAVE; }',
        \ '  ScanCells { If ff; } } } Stop;',
        \ 'Signals { InheritScanStructures In; If In; if Out; }'],
        \ [[0, 'InheritScanStructures', 'Property'], [0, 'base', 'Name'],
        \  [1, 'ScanEnable', 'Property'], [1, '~(', 'Operator'], [1, 'group', 'BlockComment'],
        \  [1, '&', 'Operator'], [1, 'b"', 'String'], [1, '^~', 'Operator'], [1, '~ /', 'Operator'],
        \  [1, 'next', 'LineComment'], [2, '-', 'Operator'], [2, '..', 'Operator'],
        \  [2, '|', 'Operator'], [2, 'ScanEnable', 'Name'], [2, '~^', 'Operator'],
        \  [2, '^ ctl', 'Operator'], [2, 'ScanLength', 'Property'], [3, '&', 'Operator'],
        \  [3, 'ScanOut', 'Property'], [4, 'ScanCellType', 'Block'], [4, 'If', 'Statement'],
        \  [4, ':==', 'Operator'], [5, 'CellIn', 'Property'], [5, '!', 'Operator'],
        \  [5, 'if', 'Statement'], [5, 'CellOut', 'Property'], [6, 'If', 'Name'],
        \  [6, 'Stop', 'Statement'], [7, 'InheritScanStructures', 'Name'],
        \  [7, 'If', 'Name'], [7, 'if', 'Name']])
endfor

" A long compound scan expression must fit Vim's default maxmempattern.
call s:Example(['ScanEnable ' . repeat('a & ', 30000) . 'last;', 'ScanLength 2;'],
      \ [[0, 'ScanEnable', 'Property'], [0, '&', 'Operator'], [1, 'ScanLength', 'Property']])

" Spaces and block comments between operands must stay within the same limits.
for gap in [repeat(' ', 30000), '/*' . repeat('x', 30000) . '*/',
      \ '/*' . repeat('*a', 30000) . '*/', repeat('/**/', 30000)]
  call s:Example(['ScanEnable a ' . gap, ' & b; ScanLength 2;'],
        \ [[0, 'ScanEnable', 'Property'], [1, '&', 'Operator'], [1, 'ScanLength', 'Property']])
endfor

" Substitute events can also name labels in an event block.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(["Waveforms { pin { H { CompareSubstitute: '0ns' L;",
        \ "  CompareSubstituteWindow /* label */ : '1ns' CompareSubstitute; } } }"],
        \ [[0, 'CompareSubstitute:', 'Label'], [0, '0ns', 'Unit'],
        \  [1, 'CompareSubstituteWindow', 'Label'], [1, 'label', 'BlockComment'],
        \  [1, 'CompareSubstitute;', 'Event']])
endfor

" Design 2005 sections 15.1–15.3. A readback consumes one reference.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  for flag in ['\C', '\D', '\E', '\S', '\U', '\W']
    call s:Example(['V { in=01 ' . flag . ' bus[7..0] HX; next=HL; }'],
          \ [[0, flag, 'Flag'], [0, 'bus', 'Name'], [0, '7', 'Number'], [0, '..', 'Operator'],
          \  [0, 'HX', 'Data'], [0, 'next', 'Name'], [0, 'HL', 'Data']])
  endfor
  call s:Example(['Macro load { bus=00 \m\W /* source */ lib."scan;pin"[-1] 11;',
        \ '  out=\W // ref', '    other[0] 100; next=L; } Stop;',
        \ 'C { x=\eHL? 01; y=00 \e DUsx HH; z=\eL; }',
        \ 'Fixed { grp { \eH; \W val; } } V { W=CDEUSW; }'],
        \ [[0, '\m', 'Flag'], [0, '\W', 'Flag'], [0, 'source', 'BlockComment'],
        \  [0, 'lib', 'Name'], [0, 'scan;', 'String'], [0, '-', 'Operator'], [0, '11', 'Data'],
        \  [1, 'ref', 'LineComment'], [2, 'other', 'Name'], [2, '0]', 'Number'],
        \  [2, '100', 'Data'], [2, 'next', 'Name'], [2, 'Stop', 'Statement'],
        \  [3, '\e', 'Flag'], [3, 'HL', 'Event'], [3, '?', 'Event'], [3, '01', 'Data'],
        \  [3, 'DUsx', 'Event'], [3, 'HH', 'Data'], [3, 'L;', 'Event'],
        \  [4, 'H;', 'Event'], [4, 'val', 'Name'], [4, 'W=', 'Name'], [4, 'CDEUSW', 'Data']])
endfor

" Design 2005 sections 15.4 and 17.2. Expressions stop before literal data.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['V { x=\l(WIDTH) \dLH (K+1) HC; y=\r((N - 1) * 2) X; }',
        \ 'Call load { bits=\d /* count */', '  (SIZE+2) LL; rest=\r8 H; }',
        \ 'C { n := #; idx := %; v=\d 75; w=\h01 AF; }',
        \ 'Macro run { i := (N+0xFF) / 2; io=00; } Stop;'],
        \ [[0, '\l', 'Flag'], [0, 'WIDTH', 'Name'], [0, '\d', 'Flag'], [0, 'LH', 'WaveformChar'],
        \  [0, 'K+', 'Name'], [0, '+', 'Operator'], [0, '1)', 'Number'], [0, 'HC', 'Data'],
        \  [0, '\r', 'Flag'], [0, 'N ', 'Name'], [0, '-', 'Operator'], [0, '*', 'Operator'],
        \  [0, '2)', 'Number'], [0, 'X;', 'Data'], [1, 'count', 'BlockComment'],
        \  [2, 'SIZE', 'Name'], [2, 'LL', 'Data'], [2, '\r8', 'Flag'], [2, 'H;', 'Data'],
        \  [3, ':=', 'Operator'], [3, '#', 'Substitution'], [3, '%', 'Substitution'],
        \  [3, '75', 'Data'], [3, '01', 'WaveformChar'], [3, 'AF', 'Data'],
        \  [4, 'N+', 'Name'], [4, '+', 'Operator'], [4, '0xFF', 'Number'], [4, '/', 'Operator'],
        \  [4, '00', 'Data'], [4, 'Stop', 'Statement']])
endfor

" Pattern flow and integer counts (Design 2005 sections 5.7 and 16).
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['Procedures { run { X /* id */ 42; X Fixed;',
        \ '  AllowInterleave ''enable + sync''; AllowInterleave test[2..0];',
        \ '  If /* mode */ (MergedScan() & (count >= 0xFF)) {',
        \ '    LoopData { V { si=#; } } } Else {',
        \ '    While (\W pins[0] == H) { C { count := count - 1; } } }',
        \ '  Loop (count + 1) { V { io=L; } } MatchLoop 0xff { BreakPoint {} }',
        \ '} LoopData { V { If=H; } } Else { W tbl; } } Stop;'],
        \ [[0, 'X /', 'Statement'], [0, 'id', 'BlockComment'], [0, '42', 'Number'],
        \  [0, 'X Fixed', 'Statement'], [0, 'Fixed', 'Name'], [1, 'AllowInterleave', 'Statement'],
        \  [1, 'enable', 'Name'], [1, '+', 'Operator'], [1, 'test', 'Name'],
        \  [2, 'If', 'Statement'], [2, 'MergedScan', 'Function'], [2, '&', 'Operator'],
        \  [2, '0xFF', 'Number'], [3, 'LoopData', 'Block'], [3, '#', 'Substitution'],
        \  [3, 'Else', 'Statement'], [4, 'While', 'Statement'], [4, '\W', 'Flag'],
        \  [4, 'pins', 'Name'], [4, 'H)', 'Name'], [4, '-', 'Operator'], [5, 'count', 'Name'],
        \  [5, 'L;', 'Data'], [5, '0xff', 'Number'], [6, 'LoopData', 'Name'],
        \  [6, 'If', 'Name'], [6, 'Else', 'Name'], [6, 'Stop', 'Statement']])
  call s:Example(['Pattern run { X "mark"; If (\D clk == U) { V { X=X; } } Else { Stop; } }',
        \ 'C { i := 48_000_000; j := 0x7FF_FFFF; } Loop 0xff {}',
        \ 'Signals { X In; If Out; Else In; While Out; MergedScan In; AllowInterleave In; }',
        \ 'If: Goto Else; X: Stop; Call While;'],
        \ [[0, 'X "', 'Statement'], [0, 'mark', 'String'], [0, 'If', 'Statement'],
        \  [0, '\D', 'Flag'], [0, 'X=', 'Name'], [0, 'X;', 'Data'], [0, 'Else', 'Statement'],
        \  [1, '48_000_000', 'Number'], [1, '0x7FF_FFFF', 'Number'], [1, '0xff', 'Number'],
        \  [2, 'X', 'Name'], [2, 'If', 'Name'], [2, 'Else', 'Name'], [2, 'While', 'Name'],
        \  [2, 'MergedScan', 'Name'], [2, 'AllowInterleave', 'Name'],
        \  [3, 'If', 'Label'], [3, 'Else', 'Name'], [3, 'X', 'Label'], [3, 'While', 'Name']])
endfor

" Design 2005 sections 18–20. Keep metadata vocabulary out of mapped names.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['Environment prod { InheritEnvironment lib.ref;',
        \ ' NameMaps root { Prefix "top"; Separator "/";',
        \ '  InheritNameMap base::sub { Prefix "u"; ScanCells { Prefix; } }',
        \ '  Signals { Format "a"; } SignalGroups group { Prefix "b"; }',
        \ '  Variables { Integer "i"; } AllNames { Separator "c"; } }',
        \ ' FileReference "pins.dat" { Type Pins; Format Text; Version "1"; }',
        \ ' FileReference "other.dat"; Ann {* end *} } Stop;',
        \ 'Signals { Environment In; Type In; NameMaps Out; Pragma Out; }'],
        \ [[0, 'Environment', 'Block'], [0, 'prod', 'Name'], [0, 'InheritEnvironment', 'Property'],
        \  [1, 'NameMaps', 'Block'], [1, 'Prefix', 'Property'], [1, 'Separator', 'Property'],
        \  [2, 'InheritNameMap', 'Property'], [2, 'base', 'Name'], [2, '::', 'Operator'],
        \  [2, 'Prefix "', 'Property'], [2, 'ScanCells', 'Block'], [2, 'Prefix;', 'Name'],
        \  [3, 'Signals', 'Block'], [3, 'Format', 'Name'], [3, 'SignalGroups', 'Block'],
        \  [3, 'group', 'Name'], [3, 'Prefix', 'Name'], [4, 'Variables', 'Block'],
        \  [4, 'Integer', 'Name'], [4, 'AllNames', 'Block'], [4, 'Separator', 'Name'],
        \  [5, 'FileReference', 'Block'], [5, 'pins', 'String'], [5, 'Type', 'Property'],
        \  [5, 'Format', 'Property'], [5, 'Version', 'Property'], [6, 'FileReference', 'Block'],
        \  [6, 'Ann', 'Statement'], [6, 'Stop', 'Statement'], [7, 'Environment', 'Name'],
        \  [7, 'Type', 'Name'], [7, 'NameMaps', 'Name'], [7, 'Pragma', 'Name']])
  call s:Example(['Pragma /* tool */ Fixed {* arbitrary { data; } *}',
        \ 'PatternFailReport results { DeviceID "dut"; TestConditions {}',
        \ ' Pattern Fixed { LogStart a.b 1; LogStop 20; } PatternBurst run; PatternExec job;',
        \ ' FailData { X If 5 "H"; a.b pins[2] 6 "L"; } }',
        \ 'V { Pragma=01; } Pragma {* note *} Stop;',
        \ 'Procedures { Environment { W t; } PatternFailReport { Stop; } }'],
        \ [[0, 'Pragma', 'Block'], [0, 'tool', 'BlockComment'], [0, 'Fixed', 'Name'],
        \  [0, 'arbitrary', 'Annotation'], [1, 'PatternFailReport', 'Block'],
        \  [1, 'DeviceID', 'Property'], [1, 'TestConditions', 'Block'],
        \  [2, 'Pattern ', 'Block'], [2, 'Fixed', 'Name'], [2, 'LogStart', 'Property'],
        \  [2, 'LogStop', 'Property'], [2, 'PatternBurst', 'Block'], [2, 'PatternExec', 'Block'],
        \  [3, 'FailData', 'Block'], [3, 'X', 'Name'], [3, 'If', 'Name'], [3, 'H', 'String'],
        \  [4, 'Pragma=', 'Name'], [4, 'Pragma {', 'Block'], [4, 'note', 'Annotation'],
        \  [4, 'Stop', 'Statement'], [5, 'Environment', 'Name'], [5, 'PatternFailReport', 'Name']])
endfor

" Trivia must not change the role of a count or an event override.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['Loop /* count */ Fixed {} MatchLoop // tries', '  0xFF { BreakPoint {} }',
        \ 'Loop /* sum */ (N + 0xff) { Stop; }',
        \ 'V { out=\e /* HOLD */ Hh 101; }',
        \ 'V { out=\e', '  HL 00; } Stop;'],
        \ [[0, 'Fixed', 'Name'], [1, '0xFF', 'Number'], [2, '0xff', 'Number'],
        \  [3, '\e', 'Flag'], [3, 'HOLD', 'BlockComment'], [3, 'Hh', 'Event'], [3, '101', 'Data'],
        \  [4, '\e', 'Flag'], [5, 'HL', 'Event'], [5, '00', 'Data'], [5, 'Stop', 'Statement']])
endfor

for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['V { in=\W', '  bus 10; } Stop;',
        \ 'C { p=\S', '  p[1..0] 101; } Stop;'],
        \ [[1, 'bus', 'Name'], [1, '10', 'Data'], [1, 'Stop', 'Statement'],
        \  [3, '1..', 'Number'], [3, '..', 'Operator'], [3, '101', 'Data'], [3, 'Stop', 'Statement']])
endfor

" A readback starting row two needs the complete assignment context.
call s:Example(['V { x =', '  \C sig [ 7 .. 0 ] 10 ; } Stop;',
      \ 'Call load { p=', '\W top . bus 101; }'],
      \ [[1, '\C', 'Flag'], [1, '7', 'Number'], [1, '10', 'Data'], [1, 'Stop', 'Statement'],
      \  [3, '\W', 'Flag'], [3, 'bus', 'Name'], [3, '101', 'Data']])

" Section 5.7 permits single-quoted integers in each expression context.
call s:Example(["Variables { IntegerConstant N := '42'; Integer i { InitialValue '0xFF'; } }",
      \ "C { i := '65_535'; } If (i :== '1') { Loop '2' { Stop; } }"],
      \ [[0, "'42", 'Delimiter'], [0, "'0x", 'Delimiter'], [0, '0xFF', 'Number'],
      \  [1, "'65", 'Delimiter'], [1, '65_535', 'Number'], [1, "'1", 'Delimiter'],
      \  [1, "'2", 'Delimiter'], [1, 'Stop', 'Statement']])

" Names in inherited mappings and log positions can spell metadata keywords.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['Pattern ids { X 0xFF; X /* index */ 1_000; }',
        \ 'PatternFailReport { Pattern FailData { LogStart LogStop 1; LogStop FailData; }',
        \ '  FailData { X If 3; } } Stop;',
        \ 'Environment { NameMaps { InheritNameMap Prefix::Signals;',
        \ '  InheritNameMap Variables::Separator { Prefix "a"; } Separator "/"; } } Stop;',
        \ 'Pattern run { V { io=LH; } }'],
        \ [[0, 'X 0', 'Statement'], [0, '0xFF', 'Number'], [0, 'X /', 'Statement'],
        \  [0, '1_000', 'Number'], [1, 'FailData {', 'Name'], [1, 'LogStart', 'Property'],
        \  [1, 'LogStop 1', 'Name'], [1, 'LogStop Fail', 'Property'], [1, 'FailData;', 'Name'],
        \  [2, 'FailData', 'Block'], [2, 'Stop', 'Statement'], [3, 'Prefix', 'Name'],
        \  [3, 'Signals', 'Name'], [4, 'Variables', 'Name'], [4, 'Separator {', 'Name'],
        \  [4, 'Prefix', 'Property'], [4, 'Separator "', 'Property'], [4, 'Stop', 'Statement'],
        \  [5, 'Pattern', 'Block'], [5, 'LH', 'Data']])
endfor

" Long Design rows must release the assignment at a hidden closing brace.
call append('$', ['V { io=0; }'] + repeat(['// gap'], 10))
setlocal synmaxcol=48 syntax=stil
for rows in [['V { "si"=\W s ' . repeat('H', 80) . '; }'],
      \ ['V { "si"=\eH ' . repeat('X', 80) . '; }'],
      \ ['V { si=\W s', repeat('H', 80) . '; }'],
      \ ['V { si=\W', '  s ' . repeat('0', 80) . '; }'],
      \ ['V { si=\e', '  ' . repeat('H', 80) . '; }']]
  call s:Example(rows + ['Stop;', 'W t;'],
        \ [[len(rows), 'Stop', 'Statement'], [len(rows)+1, 'W', 'Statement']])
endfor
let &l:synmaxcol = saved_limit
setlocal syntax=stil

" Attached readbacks, comparisons and binary modulus in Design expressions.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['V { out=\WVAR 101; x=\Stop.bus[2] H; }',
        \ 'If (\Dsig == \eU) { While (TIME >= 20ns) { Stop; } }',
        \ 'If (\C sig == \e HL) { V { v=\r(N%2) X; } }',
        \ 'C { i := N % 4; j := %; k := (i%2); }'],
        \ [[0, '\W', 'Flag'], [0, 'VAR', 'Name'], [0, '101', 'Data'], [0, '\S', 'Flag'],
        \  [0, 'top', 'Name'], [0, 'bus', 'Name'], [0, 'H;', 'Data'], [1, '\D', 'Flag'],
        \  [1, 'sig', 'Name'], [1, '\e', 'Flag'], [1, 'U)', 'Event'], [1, '20ns', 'Unit'],
        \  [2, 'HL', 'Event'], [2, '%2', 'Operator'], [3, '% 4', 'Operator'],
        \  [3, '%;', 'Substitution'], [3, '%2', 'Operator']])
endfor

call s:Example(['V { p=\W pins 10', '; } Stop;', 'C { Include "defs.stil" IfNeed Pattern',
      \ ' ; io=L; } Stop;', 'If (\w1111 == \WOP_CODE) { C { i := N % -2; } }'],
      \ [[1, ';', 'Operator'], [1, '}', 'Delimiter'], [3, 'io', 'Name'], [3, 'L;', 'Data'],
      \  [4, '\w', 'Flag'], [4, '1111', 'Data'], [4, 'OP_CODE', 'Name'], [4, '%', 'Operator']])

" IEEE 1450-1999 17.1 and 2023 17.2. Burst termination takes signal
" references, including names that introduce statements in extensions.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['PatternBurst burst { Termination /* pins */ {',
        \ '  Equivalent TerminateOff; ScanEnable TerminateHigh;',
        \ '  AllowInterleave TerminateLow; ActiveScanChains TerminateUnknown;',
        \ '  Ann {* body *} Include "other.stil" IfNeed Signals; }',
        \ ' PatList { p { Termination // local',
        \ '  { ''pin[0..3] + ctrl'' TerminateOff; ScanEnable TerminateLow; } Stop last; } } }',
        \ 'Signals { p In { Termination TerminateOff; } } Stop;'],
        \ [[0, 'Termination', 'Property'], [0, 'pins', 'BlockComment'],
        \  [1, 'Equivalent', 'Name'], [1, 'TerminateOff', 'Constant'],
        \  [1, 'ScanEnable', 'Name'], [1, 'TerminateHigh', 'Constant'],
        \  [2, 'AllowInterleave', 'Name'], [2, 'TerminateLow', 'Constant'],
        \  [2, 'ActiveScanChains', 'Name'], [2, 'TerminateUnknown', 'Constant'],
        \  [3, 'Ann', 'Statement'], [3, 'Include', 'Include'], [3, 'Signals', 'Block'],
        \  [4, 'Termination', 'Property'], [4, 'local', 'LineComment'], [5, '..', 'Operator'],
        \  [5, 'ctrl', 'Name'], [5, 'ScanEnable', 'Name'], [5, 'TerminateLow', 'Constant'],
        \  [5, 'Stop', 'Statement'], [6, 'TerminateOff', 'Constant'], [6, 'Stop', 'Statement']])
endfor

" IEEE 1450-1999 18.1 and 2023 18.2. A repeat in Waveforms selects
" a subwaveform. The same spellings can be extension events or vector data.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(["SubWaveforms { S: Duration '2ns' { D/U[0]; } }",
        \ 'Waveforms { pin { 01 { ''0ns'' \r3 /* count */ S[#];',
        \ '  ''2ns'' \r2 // gap', '   CompareSubstitute; ''4ns'' s[1];',
        \ '  ''5ns'' CompareSubstituteWindow /* index */ [2];',
        \ '  ''6ns'' S/s[0]; ''7ns'' CompareSubstitute/CompareSubstituteWindow; } } }',
        \ 'V { pins=\r3 S; out=\r2 CompareSubstitute; } Stop;'],
        \ [[0, 'S:', 'Label'], [0, 'U[', 'Event'], [1, '\r3', 'Flag'],
        \  [1, 'count', 'BlockComment'], [1, 'S[', 'Name'], [1, '#', 'Substitution'],
        \  [2, 'gap', 'LineComment'], [3, 'CompareSubstitute', 'Name'], [3, 's[', 'Name'],
        \  [4, 'CompareSubstituteWindow', 'Name'], [4, 'index', 'BlockComment'],
        \  [5, 'S/', 'Event'], [5, 's[', 'Event'], [5, 'CompareSubstitute/', 'Event'],
        \  [5, 'CompareSubstituteWindow', 'Event'], [6, 'S;', 'Data'],
        \  [6, 'CompareSubstitute', 'Data'], [6, 'Stop', 'Statement']])
endfor

" Non-event entries shared by 1999 Table 1 and 2023 Table 19. These are
" lexical fragments. Separate tests check C, ShiftMultiple, FreeRunningClock
" and the 1999 CompareZ aliases in their own contexts.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  for [role, fragment, words] in [
        \ ['Block', '%s 1.0;', 'STIL'],
        \ ['Block', '%s { }', 'Category Header History MacroDefs PatList Pattern PatternBurst PatternExec'
        \ . ' Procedures ScanChain ScanStructures Selector SignalGroups Signals Spec SubWaveforms Timing Waveforms WaveformTable'],
        \ ['Property', '%s ;', 'Alignment DataBitCount Date DefaultState InheritWaveform InheritWaveformTable'
        \ . ' Max Meas Min Period ScanCells ScanIn ScanInversion ScanLength ScanMasterClock ScanOut ScanOutLength'
        \ . ' ScanSlaveClock Source Termination TimeUnit Title Typ Variable'],
        \ ['Property', '%s Hex 01;', 'Base'],
        \ ['Statement', '%s { }', 'Ann BreakPoint Call Condition Goto IDDQTestPoint Macro Shift Start Stop Vector W'],
        \ ['Constant', 'Base %s 01;', 'Dec Hex'],
        \ ['Constant', '%s;', 'Infinite LSB MSB TerminateHigh TerminateLow TerminateOff TerminateUnknown'],
        \ ['Include', '%s foo;', 'Include UserFunctions UserKeywords'],
        \ ['Include', 'Include "file" %s Signals;', 'IfNeed'],
        \ ['Type', 'Signals { io %s; }', 'In InOut Out Pseudo Supply'],
        \ ['Repeat', '%s 2 { }', 'Loop MatchLoop']]
    for word in split(words)
      call s:Example([printf(fragment, word)], [[0, word, role]])
    endfor
  endfor

  " 1999 Tables 3–4 and 2023 Tables 21–22. Include unscaled units.
  for prefix in [''] + split('EPTGMkmunpfa', '\zs')
    for unit in split('A Cel F H Hz m Ohm s W V')
      let value = '1.2e-3' . prefix . unit
      call s:Example(["Spec { Category cat { x = '" . value . "'; } }"], [[0, value, 'Unit']])
    endfor
  endfor

  " 1999 Tables 9–12 and 2023 Tables 28–31, including both
  " CompareUnknown spellings. Check each side of an event separator.
  for [code, event] in items({
        \ 'D': 'ForceDown', 'U': 'ForceUp', 'Z': 'ForceOff', 'P': 'ForcePrior',
        \ 'L': 'CompareLow', 'H': 'CompareHigh', 'X': 'CompareUnknown', 'x': 'CompareUnknown',
        \ 'T': 'CompareOff', 'V': 'CompareValid', 'l': 'CompareLowWindow',
        \ 'h': 'CompareHighWindow', 't': 'CompareOffWindow', 'v': 'CompareValidWindow',
        \ 'R': 'ExpectLow', 'G': 'ExpectHigh', 'Q': 'ExpectOff', 'M': 'Marker',
        \ 'N': 'ForceUnknown', 'A': 'LogicLow', 'B': 'LogicHigh', 'F': 'LogicZ', '?': 'Unknown'})
    call s:Example(['Waveforms { pin { 01 {', "  '0ns' " . code . '/' . event . ';',
          \ "  '1ns' " . event . '/' . code . '; } } }'],
          \ [[1, code . '/', 'Event'], [1, event, 'Event'], [2, event, 'Event'],
          \  [2, code . ';', 'Event']])
  endfor
endfor

" Clause 18 permits a waveform name after a signal expression.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(["Waveforms { 'bus[0..3]' DATA { 01 { '0ns' D/U; } }",
        \ "  'clk + en' /* name */", "  e { LH { '1ns' e/E; } }",
        \ "  'pins' S { 01 { '2ns' S/s; } } }",
        \ "V { @0 pins=DATA; } Stop;"],
        \ [[0, '..', 'Operator'], [0, 'DATA', 'Name'], [0, 'D/U', 'Event'],
        \  [1, '+', 'Operator'], [1, 'name', 'BlockComment'], [2, 'e {', 'Name'],
        \  [2, 'e/', 'Event'], [3, 'S {', 'Name'], [3, 'S/', 'Event'],
        \  [4, 'DATA', 'Event'], [4, 'Stop', 'Statement']])
endfor

" A qualified subwaveform can contain event-like names in any position.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(["SubWaveforms { lib.S: Duration '1ns' { D/U[0]; } }",
        \ 'Waveforms { pin { 01 { ''0ns'' \r2 lib.S; ''2ns'' S.tail[0];',
        \ '  ''3ns'' \r2 lib.CompareSubstitute; ''4ns'' "top".s.inner[1];',
        \ '  ''5ns'' CompareSubstituteWindow /* note */ . lib . // scope',
        \ '     S[2]; ''6ns'' S/s; } } } Stop;'],
        \ [[0, 'S:', 'Label'], [1, 'S;', 'Name'], [1, 'S.', 'Name'], [1, 'tail', 'Name'],
        \  [2, 'CompareSubstitute', 'Name'], [2, 'top', 'String'], [2, 's.inner', 'Name'],
        \  [3, 'CompareSubstituteWindow', 'Name'], [3, 'note', 'BlockComment'],
        \  [3, 'scope', 'LineComment'], [4, 'S[', 'Name'], [4, 'S/', 'Event'],
        \  [4, 's;', 'Event'], [4, 'Stop', 'Statement']])
endfor

" Include can precede cell fields, even when the filename contains punctuation.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['ScanCellType ff { Include /* path */ "pins;}1.stil";',
        \ '  ANN {* Pattern:1 *} Include "types.stil" IfNeed ScanStructures;',
        \ '  CellIn si; CellOut ! so; } Stop;',
        \ 'Procedures { ScanCellType { Include "part.stil"; CellIn: V { pin=1; } } }'],
        \ [[0, 'ScanCellType', 'Block'], [0, 'Include', 'Include'], [0, 'pins;', 'String'],
        \  [1, 'ANN', 'Statement'], [1, 'IfNeed', 'Include'], [1, 'ScanStructures', 'Block'],
        \  [2, 'CellIn', 'Property'], [2, 'CellOut', 'Property'], [2, 'Stop', 'Statement'],
        \  [3, 'ScanCellType', 'Name'], [3, 'CellIn', 'Label'], [3, '1;', 'Data']])
  call s:Example(['ScanCellType ff { Include "dir/" . /* join */ "pins.stil";',
        \ '  CellIn si; CellOut so; } Stop;'],
        \ [[0, 'ScanCellType', 'Block'], [0, 'join', 'BlockComment'], [0, 'pins', 'String'],
        \  [1, 'CellIn', 'Property'], [1, 'CellOut', 'Property'], [1, 'Stop', 'Statement']])
endfor

" A leading Tessent annotation must not hide the cell definition.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['ScanCellType ff { Ann {* pin *} ANN /* tag */ {* Pattern:0 *}',
        \ '  CellIn si; CellOut so; } Stop;',
        \ 'Signals { ANN In; ScanCellType Out; CellIn In; }'],
        \ [[0, 'ScanCellType', 'Block'], [0, 'ANN', 'Statement'], [0, 'Pattern', 'Annotation'],
        \  [1, 'CellIn', 'Property'], [1, 'CellOut', 'Property'], [1, 'Stop', 'Statement'],
        \  [2, 'ANN', 'Name'], [2, 'ScanCellType', 'Name'], [2, 'CellIn', 'Name']])
endfor

" Design 2005 cell fields contain pin names, including after an inversion
" or a master/slave separator (STARC SSTAG PDF 143).
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['ScanCellType CellOut {', ' CellIn /* pin */ ! CellOut : CellIn;',
        \ ' CellOut "SLAVE" : CellIn; }', 'ScanCells { "ff" CellOut; } ScanOut so;'],
        \ [[0, 'CellOut', 'Name'], [1, 'CellIn /*', 'Property'], [1, '!', 'Operator'],
        \  [1, 'CellOut', 'Name'], [1, ':', 'Operator'], [1, 'CellIn;', 'Name'],
        \  [2, 'CellOut', 'Property'], [2, 'SLAVE', 'String'], [2, 'CellIn;', 'Name'],
        \  [3, 'CellOut', 'Name'], [3, 'ScanOut', 'Property']])
endfor

" The 1999 reserved-word table omits D and the lower-case event codes.
let g:stil_version = 1999
setlocal syntax=stil
call s:Example(['Waveforms { pin { 01 {', '''1ns'' \r2 // name;', 'x[0];', '} } }'],
      \ [[1, 'name', 'LineComment'], [2, 'x[', 'Name']])
for code in split('D h l t v x')
  " The # index identifies a subwaveform even in a fragment missing its repeat.
  call s:Example(['Waveforms { pin { 01 {', '  ''1ns'' ' . code . '[#];',
        \ '  ''2ns'' ' . code . ' /* index */ [', '    # ];', '  ''3ns'' ' . code . '[1]; } } }'],
        \ [[1, code . '[', 'Name'], [1, '#', 'Substitution'], [2, code . ' /', 'Name'],
        \  [2, 'index', 'BlockComment'], [3, '#', 'Substitution'], [4, code . '[', 'Event']])
  call s:Example(['Waveforms { pin { 01 { ''0ns'' \r2 /* repeat */ ' . code . '[#];',
        \ '  ''1ns'' ' . code . '.pulse; ''2ns'' ' . code . '/U[0];',
        \ '  ''3ns'' \r2 ' . code . '; ''4ns'' ' . code . '[0]; } } }',
        \ 'SubWaveforms { pulse: Duration ''1ns'' { ''0ns'' ' . code . '[0]; } }',
        \ 'V { pin=\r2 ' . code . '; }'],
        \ [[0, code . '[#]', 'Name'], [1, code . '.', 'Name'], [1, code . '/', 'Event'],
        \  [2, code . ';', 'Name'], [2, code . '[0]', 'Event'],
        \  [3, code . '[0]', 'Event'], [4, code . ';', 'Data']])
endfor

" Replay simple timing rows next to a split event list and a label.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  " A semicolon inside a line comment cannot finish the event list.
  call s:Example(['Waveforms { pin { 01 {', "  '1ns' D / // compare;", '  S[0];',
        \ '  ''2ns'' \r2 // name;', '  s[0];', '} } } Stop;'],
        \ [[1, 'compare', 'LineComment'], [2, 'S[', 'Event'], [3, 'name', 'LineComment'],
        \  [4, 's[', 'Name'], [5, 'Stop', 'Statement']])
  call s:Example(['Waveforms { pin { 01 {', '  ''2ns'' \r4 pulse[#]; ''5ns'' D/U;',
        \ "  '6ns' h/ /* compare */", '  l;', "  mark: '7ns' E/e; } } } Stop;"],
        \ [[1, '2ns', 'Unit'], [1, '\r4', 'Flag'], [1, 'pulse', 'Name'], [1, '#', 'Substitution'],
        \  [1, 'D/', 'Event'], [1, 'U;', 'Event'], [2, 'compare', 'BlockComment'],
        \  [3, 'l;', 'Event'], [4, 'mark', 'Label'], [4, 'e;', 'Event'], [4, 'Stop', 'Statement']])
endfor

" Inside a SubWaveforms definition, indices still select events.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(["SubWaveforms { demo: Duration '2ns' {",
        \ "  '0ns' S[0]; '1ns' CompareSubstitute[1]; s[2];",
        \ "  'lib.delay.Typ' /* gap */ D/U[3]; } } Stop;"],
        \ [[1, 'S[', 'Event'], [1, 'CompareSubstitute', 'Event'], [1, 's[2]', 'Event'],
        \  [1, '2]', 'Number'], [2, 'Typ', 'Property'], [2, 'gap', 'BlockComment'],
        \  [2, 'D/', 'Event'], [2, 'U[', 'Event'], [2, 'Stop', 'Statement']])
endfor

" STARC SSTAG 6.20, pages 79–84, 107, 118, 122 and 145–146.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['STIL 1.0 { CTL 2005; CTLMode 2005; AMD P7; }',
        \ 'UserKeywords e InfiniteLoop Cap ScanBranch;',
        \ 'Waveforms { e { E { ''0ns'' e; ''1ns'' D/E; ''2ns'' \r2 e[#]; } } }',
        \ 'PatternExec p { TestType /* test */ "FC"; }',
        \ 'Pattern p { go: InfiniteLoop // repeat', '  { StartAnalogVoltage;',
        \ '  ADCMeasLoop { V { Cap=e; } } StopAnalogVoltage; }',
        \ '  DACMeasPattern { Cap /* read */ { pin=LH; } }',
        \ '  PeriodCounterLoop { W Cap; } InfinitieLoop { V { pin=0; } } }',
        \ 'ScanStructures { ScanChain c { ScanBranch /* next */ branch1 1; } } Stop;',
        \ 'Signals { ADCMeasLoop In; Cap Out; } Call InfiniteLoop { Cap=E; }',
        \ 'Cap: Stop; E io \m pin; TestType ScanBranch Cap InfiniteLoop;'],
        \ [[0, 'CTL ', 'Property'], [0, 'CTLMode', 'Property'], [0, 'AMD', 'Property'],
        \  [0, 'P7', 'Revision'], [1, 'e ', 'Name'], [1, 'InfiniteLoop', 'Name'],
        \  [2, 'e {', 'Name'], [2, 'E {', 'WaveformChar'], [2, 'e;', 'Event'],
        \  [2, 'E;', 'Event'], [2, 'e[', 'Name'], [3, 'TestType', 'Property'],
        \  [3, 'FC', 'String'], [4, 'go', 'Label'], [4, 'InfiniteLoop', 'Repeat'],
        \  [5, 'StartAnalogVoltage', 'Statement'], [6, 'ADCMeasLoop', 'Repeat'],
        \  [6, 'Cap', 'Name'], [6, 'e;', 'Data'], [6, 'StopAnalogVoltage', 'Statement'],
        \  [7, 'DACMeasPattern', 'Statement'], [7, 'Cap', 'Statement'], [7, 'LH', 'Data'],
        \  [8, 'PeriodCounterLoop', 'Repeat'], [8, 'Cap', 'Name'], [8, 'InfinitieLoop', 'Repeat'],
        \  [9, 'ScanBranch', 'Property'], [9, 'branch1', 'Name'], [9, '1;', 'Number'],
        \  [9, 'Stop', 'Statement'], [10, 'ADCMeasLoop', 'Name'], [10, 'InfiniteLoop', 'Name'],
        \  [10, 'E;', 'Data'], [11, 'Cap:', 'Label'], [11, 'E io', 'Statement'],
        \  [11, 'TestType', 'Name'], [11, 'ScanBranch', 'Name'], [11, 'InfiniteLoop', 'Name']])
endfor

" STARC PDF 97–122. Unit settings, grouped selections and counter tests.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['ADCUnits /* cfg */ Slope { InheritADCUnits Limit;',
        \ " AinSignals 'a+b'; ForceRange '1V','5mV','2mV'; ADC_Bit_Number 8;",
        \ " ZeroCode_Voltage '0V'; FullCode_Voltage '1V'; Limit '0V,1V';",
        \ " Ain_Resolution '1mV'; ADC_Resolution '2mV'; OverDrive_Voltage '0V,1V';",
        \ " DC_Offset_Voltage '0V'; Gain_Ratio '1'; Slope Negative; DoutCapUnits Slope; }",
        \ "VrefLevels ref { Force_VRH { Force_VRL '0V'; Force_VRM '1V';",
        \ " Force_VRH '2V'; ForceRange '2V'; IClamp '-1mA,1mA'; } }",
        \ "DoutCapUnits cap { DoutSignals MSB 'q'; DoutSignalsMapping AlphaBusNo;",
        \ ' CapMode Serial LSB; Sampling_Count 2; }',
        \ 'DACUnits "d" { InheritDACUnits base; AoutSignals ''o''; DcodeSignals LSB ''i'';',
        \ " DcodeAoutMapping { Slope 'x+y'; } MeasRange '1V'; DAC_Bit_Number 4;",
        \ " DAC_Resolution '5mV'; FullScaleLevelResio On; Slope Positive; }",
        \ 'DCSets dc { ADCUnits adc; DACUnits dac; VrefLevels ref; DoutCapUnits cap; }',
        \ 'PatternExec { DCSets dc; ADCUnits // group', ' { ParallelForce Slope other; }',
        \ ' DoutCapUnits { SerialCapture q; } DACUnits { ParallelMesure "d"; }',
        \ ' PeriodCounter meter; } Pattern p { DACMeasPattern { DACUnits dac; } }',
        \ 'PeriodCounter meter { InheritPeriodCounter slow; TestMode Freq;',
        \ " MeasureSignals Limit; ComparatorLevels pin { '5V'; } Limit '1ns,2ns'; } Stop;",
        \ 'Signals { ADCUnits In; Limit Out; } Macro DACUnits { Slope=01; }',
        \ 'V { PeriodCounter=ADCUnits; } UserKeywords DACUnits VrefLevels;'],
        \ [[0, 'ADCUnits', 'Block'], [0, 'Slope', 'Name'], [0, 'InheritADC', 'Property'],
        \  [0, 'Limit', 'Name'], [1, 'AinSignals', 'Property'], [1, 'ForceRange', 'Property'],
        \  [1, '5mV', 'Unit'], [1, 'ADC_Bit_Number', 'Property'], [2, 'ZeroCode', 'Property'],
        \  [2, 'FullCode', 'Property'], [2, 'Limit', 'Property'], [3, 'Ain_Resolution', 'Property'],
        \  [3, 'ADC_Resolution', 'Property'], [3, 'OverDrive', 'Property'], [4, 'DC_Offset', 'Property'],
        \  [4, 'Gain_Ratio', 'Property'], [4, 'Slope Negative', 'Property'], [4, 'Negative', 'Constant'],
        \  [4, 'DoutCapUnits', 'Property'], [4, 'Slope;', 'Name'], [5, 'VrefLevels', 'Block'],
        \  [5, 'Force_VRH', 'Name'], [5, 'Force_VRL', 'Property'], [5, 'Force_VRM', 'Property'],
        \  [6, 'Force_VRH', 'Property'], [6, 'ForceRange', 'Property'], [6, 'IClamp', 'Property'],
        \  [7, 'DoutCapUnits', 'Block'], [7, 'DoutSignals ', 'Property'], [7, 'MSB', 'Constant'],
        \  [7, 'DoutSignalsMapping', 'Property'], [7, 'AlphaBusNo', 'Constant'],
        \  [8, 'CapMode', 'Property'], [8, 'Serial', 'Constant'], [8, 'LSB', 'Constant'],
        \  [8, 'Sampling_Count', 'Property'], [9, 'DACUnits', 'Block'], [9, 'InheritDAC', 'Property'],
        \  [9, 'AoutSignals', 'Property'], [9, 'DcodeSignals', 'Property'],
        \  [10, 'DcodeAoutMapping', 'Property'], [10, 'Slope', 'Name'], [10, 'MeasRange', 'Property'],
        \  [10, 'DAC_Bit_Number', 'Property'], [11, 'DAC_Resolution', 'Property'],
        \  [11, 'FullScaleLevelResio', 'Property'], [11, 'On', 'Constant'], [11, 'Positive', 'Constant'],
        \  [12, 'DCSets', 'Block'], [12, 'ADCUnits', 'Statement'], [12, 'DACUnits', 'Statement'],
        \  [12, 'VrefLevels', 'Statement'], [12, 'DoutCapUnits', 'Statement'], [13, 'DCSets', 'Statement'],
        \  [13, 'ADCUnits', 'Statement'], [14, 'ParallelForce', 'Property'], [14, 'Slope', 'Name'],
        \  [15, 'SerialCapture', 'Property'], [15, 'ParallelMesure', 'Property'],
        \  [16, 'PeriodCounter', 'Statement'], [16, 'DACUnits', 'Statement'],
        \  [17, 'PeriodCounter', 'Block'], [17, 'InheritPeriodCounter', 'Property'],
        \  [17, 'TestMode', 'Property'], [17, 'Freq', 'Constant'], [18, 'MeasureSignals', 'Property'],
        \  [18, 'Limit;', 'Name'], [18, 'ComparatorLevels', 'Property'], [18, '5V', 'Unit'],
        \  [18, 'Limit ''', 'Property'], [18, 'Stop', 'Statement'], [19, 'ADCUnits', 'Name'],
        \  [19, 'DACUnits', 'Name'], [19, '01', 'Data'], [20, 'ADCUnits', 'Data'], [20, 'VrefLevels', 'Name']])
endfor

" STARC PDF 124–133. Fields can be direct or nested by macro and instance.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['MemoryBist BistIf { BistIf Serial; BiraIf Parallel;',
        \ ' BistFlagPin BistIf; RepairFlagPin BiraIf; BistDataPin /* list */ { Serial; }',
        \ ' RepairDataPin { BistStart; } BistStart begin; BiraStart repair;',
        \ ' MacroName BistIf { MacroNo 1; MacroType Parallel; Instance RepairBitNo {',
        \ ' BistBitLength 2; BistOutPin { Instance; } BistBitNo { 0; 1; }',
        \ ' BistPatternOut { label Increment /* gap */ (2); Increment; }',
        \ ' RepairBitLength 1; RepairOutPin { Parallel; } RepairBitNo { 0; }',
        \ ' RepairPatternOut // repair', ' { label Decrement(1); } } } }',
        \ 'PatternBurst b { MemoryBist m; PatList { BistStart; } }',
        \ 'Pattern p { BistStart { Shift; } BistPatternOut { Cap; }',
        \ ' BiraStart /* repair */ { Relation; } RepairPatternOut { BistIf; } } Stop;',
        \ 'UserKeywords MemoryBist BistStart; Call BistPatternOut { BistIf=HL; }'],
        \ [[0, 'MemoryBist', 'Block'], [0, 'BistIf {', 'Name'], [0, 'BistIf Serial', 'Property'],
        \  [0, 'Serial', 'Constant'], [0, 'BiraIf', 'Property'], [0, 'Parallel', 'Constant'],
        \  [1, 'BistFlagPin', 'Property'], [1, 'BistIf', 'Name'], [1, 'RepairFlagPin', 'Property'],
        \  [1, 'BiraIf', 'Name'], [1, 'BistDataPin', 'Property'], [1, 'Serial', 'Name'],
        \  [2, 'RepairDataPin', 'Property'], [2, 'BistStart;', 'Name'], [2, 'BistStart begin', 'Property'],
        \  [2, 'BiraStart', 'Property'], [3, 'MacroName', 'Block'], [3, 'BistIf', 'Name'],
        \  [3, 'MacroNo', 'Property'], [3, 'MacroType', 'Property'], [3, 'Parallel', 'Name'],
        \  [3, 'Instance', 'Block'], [3, 'RepairBitNo', 'Name'], [4, 'BistBitLength', 'Property'],
        \  [4, 'BistOutPin', 'Property'], [4, 'Instance', 'Name'], [4, 'BistBitNo', 'Property'],
        \  [5, 'BistPatternOut', 'Property'], [5, 'Increment ', 'Property'], [5, 'Increment;', 'Name'],
        \  [5, '2)', 'Number'], [6, 'RepairBitLength', 'Property'], [6, 'RepairOutPin', 'Property'],
        \  [6, 'Parallel', 'Name'], [6, 'RepairBitNo', 'Property'], [7, 'RepairPatternOut', 'Property'],
        \  [8, 'Decrement', 'Property'], [9, 'MemoryBist', 'Statement'], [9, 'BistStart', 'Name'],
        \  [10, 'BistStart', 'Statement'], [10, 'Shift', 'Name'], [10, 'BistPatternOut', 'Statement'],
        \  [11, 'BiraStart', 'Statement'], [11, 'Relation', 'Name'], [11, 'RepairPatternOut', 'Statement'],
        \  [11, 'BistIf', 'Name'], [11, 'Stop', 'Statement'], [12, 'MemoryBist', 'Name'],
        \  [12, 'BistPatternOut', 'Name'], [12, 'HL', 'Data']])
endfor

" STARC PDF 81 and 135–140. Purpose values and clock words are local to CTL.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['Environment env { CTLMode /* mode */ Internal { PatternInformation {',
        \ ' Pattern TestType { Purpose User TestType FC User ScanLaunch Shift',
        \ '  User Load DeCompression User Unload Compression; }',
        \ ' PatternBurst Capture { Purpose User ScanLaunch Capture; } }',
        \ ' Internal { ClockRelations Relation { LaunchClock { IsConnected In {',
        \ " TestAccess User VectorCountToLaunch 2 StartDelay '5ns'",
        \ '  User VectorCountToCaptue 4 Macro CaptureClock;',
        \ ' TestAccess User VectorCountToCapture 2 Procedure Shift;',
        \ ' LaunchClock LeadingEdge { LeadingEdge; StateAfterEvent ExpectHigh; }',
        \ ' CaptureClock offset 2 clk { TrailingEdge; StateAfterEvent ExpectLow; }',
        \ ' CaptureClock "pin" { TraillingEdge; } } } } } }',
        \ ' FileReference f { Type Capture; } } Stop;',
        \ 'Pattern p { V { Relation=H; } ClockRelations /* rel */ r1 r2;',
        \ ' Relation "c"; Shift { V { pin=0; } } }',
        \ 'Signals { Internal In; CaptureClock Out; Relation Out; } UserKeywords ClockRelations;'],
        \ [[0, 'CTLMode', 'Block'], [0, 'Internal', 'Name'], [0, 'PatternInformation', 'Block'],
        \  [1, 'Pattern ', 'Block'], [1, 'TestType {', 'Name'], [1, 'Purpose', 'Property'],
        \  [1, 'User', 'Property'], [1, 'TestType FC', 'Property'], [1, 'FC', 'Constant'],
        \  [1, 'ScanLaunch', 'Property'], [1, 'Shift', 'Constant'], [2, 'Load', 'Property'],
        \  [2, 'DeCompression', 'Constant'], [2, 'Unload', 'Property'], [2, 'Compression;', 'Constant'],
        \  [3, 'PatternBurst', 'Block'], [3, 'Capture {', 'Name'], [3, 'Capture;', 'Constant'],
        \  [4, 'Internal', 'Block'], [4, 'ClockRelations', 'Block'], [4, 'Relation {', 'Name'],
        \  [4, 'LaunchClock', 'Name'], [4, 'IsConnected', 'Property'], [4, 'In ', 'Type'],
        \  [5, 'TestAccess', 'Property'], [5, 'VectorCountToLaunch', 'Property'],
        \  [5, 'StartDelay', 'Property'], [5, '5ns', 'Unit'], [6, 'VectorCountToCaptue', 'Property'],
        \  [6, 'Macro', 'Statement'], [6, 'CaptureClock', 'Name'], [7, 'VectorCountToCapture', 'Property'],
        \  [7, 'Procedure', 'Statement'], [7, 'Shift', 'Name'], [8, 'LaunchClock', 'Block'],
        \  [8, 'LeadingEdge {', 'Name'], [8, 'LeadingEdge;', 'Property'], [8, 'StateAfterEvent', 'Property'],
        \  [8, 'ExpectHigh', 'Event'], [9, 'CaptureClock', 'Block'], [9, 'offset', 'Property'],
        \  [9, 'TrailingEdge', 'Property'], [9, 'ExpectLow', 'Event'], [10, 'TraillingEdge', 'Property'],
        \  [11, 'FileReference', 'Block'], [11, 'Stop', 'Statement'], [12, 'Relation=', 'Name'],
        \  [12, 'ClockRelations', 'Statement'], [12, 'r2', 'Name'], [13, 'Relation', 'Statement'],
        \  [13, 'Shift', 'Statement'], [13, '0;', 'Data'], [14, 'Internal', 'Name'],
        \  [14, 'CaptureClock', 'Name'], [14, 'ClockRelations', 'Name']])
endfor

" Repeated simple captures, general vectors and labels can be adjacent.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['DACMeasPattern { Cap { "pin"=H; }', '  Cap { "a}b"=01; Cap=LH; }',
        \ 'Cap { "si"=\r2 01; }', 'Cap { /* gap */ "pin"=H; }',
        \ 'V { "a"=H; }', '  Vector { "b"=L; }', 'Cap: Cap { pin=1; } } Stop;'],
        \ [[0, 'Cap', 'Statement'], [0, 'pin', 'String'], [1, 'Cap {', 'Statement'],
        \  [1, 'a}b', 'String'], [1, '01', 'Data'], [1, 'Cap=', 'Name'], [1, 'LH', 'Data'],
        \  [2, 'Cap', 'Statement'], [2, '\r2', 'Flag'], [2, '01', 'Data'],
        \  [3, 'gap', 'BlockComment'], [3, 'H;', 'Data'], [4, 'a"', 'String'],
        \  [5, 'Vector', 'Statement'], [5, 'L;', 'Data'], [6, 'Cap:', 'Label'],
        \  [6, 'Cap {', 'Statement'], [6, 'Stop', 'Statement']])
  call s:Example(['DACMeasPattern {', ' Cap { clk=01; }', ' Cap { Cap=LH; a[0]=#; }',
        \ ' Cap: Cap /* gap */ { "pin"=\r2', '  X; } V { pin=0; } } Stop;',
        \ 'ClockRelations rel /* next */ StartAnalogVoltage; V { Cap=H; }',
        \ 'ClockRelations "one"', 'V { data=0; } Stop;',
        \ 'ADCUnits top."mixed.name" { CapMode Pararel; DoutSignalsMapping BusNoAlpha; }',
        \ 'DACUnits { SerialMeasure DACUnits; } PeriodCounter clk { TestMode Priod; }'],
        \ [[1, 'Cap', 'Statement'], [1, '01', 'Data'], [2, 'Cap {', 'Statement'],
        \  [2, 'Cap=', 'Name'], [2, 'LH', 'Data'], [2, '#', 'Substitution'],
        \  [3, 'Cap:', 'Label'], [3, 'Cap /', 'Statement'], [3, '\r2', 'Flag'],
        \  [4, 'X;', 'Data'], [4, '0;', 'Data'], [4, 'Stop', 'Statement'],
        \  [5, 'StartAnalogVoltage', 'Name'], [5, 'H;', 'Data'], [6, 'ClockRelations', 'Statement'],
        \  [7, 'V', 'Statement'], [7, '0;', 'Data'], [7, 'Stop', 'Statement'],
        \  [8, 'mixed', 'String'], [8, 'Pararel', 'Constant'], [8, 'BusNoAlpha', 'Constant'],
        \  [9, 'SerialMeasure', 'Property'], [9, 'DACUnits;', 'Name'], [9, 'Priod', 'Constant']])
endfor

" STARC PDF 138 and 146. Pseudo follows a pin, offset precedes a pin.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['ScanStructures { ScanChain c { ScanOut ADCUnits Pseudo;',
        \ ' ScanOut ClockRelations /* pin */ Pseudo; ScanBranch out 1;',
        \ ' ScanOut TestType // pin', '   Pseudo; } }',
        \ 'Environment { CTLMode { Internal { ClockRelations r { pin { IsConnected In {',
        \ ' CaptureClock offset 2 CaptureClock { LeadingEdge; }',
        \ ' CaptureClock Offset /* n */ 3 // name', '   User { TrailingEdge; }',
        \ ' CaptureClock offset { LeadingEdge; } } } } } } } Stop;'],
        \ [[0, 'ADCUnits', 'Name'], [0, 'Pseudo', 'Type'], [1, 'ClockRelations', 'Name'],
        \  [1, 'Pseudo', 'Type'], [1, 'ScanBranch', 'Property'], [2, 'TestType', 'Name'],
        \  [3, 'Pseudo', 'Type'], [5, 'offset', 'Property'], [5, '2 ', 'Number'],
        \  [5, 'CaptureClock {', 'Name'], [5, 'LeadingEdge', 'Property'], [6, 'Offset', 'Property'],
        \  [6, '3 ', 'Number'], [7, 'User', 'Name'], [7, 'TrailingEdge', 'Property'],
        \  [8, 'offset', 'Name'], [8, 'Stop', 'Statement']])
endfor

" The first relation name can follow a line break or a comment.
for g:stil_version in [1999, 2023]
  setlocal syntax=stil
  call s:Example(['Pattern p { Relation /* gap */', ' StartAnalogVoltage;',
        \ ' ClockRelations // list', '', ' StopAnalogVoltage TestType;',
        \ ' ClockRelations', ' "pin;1"', ' V { pin=0; } } Stop;'],
        \ [[0, 'Relation', 'Statement'], [0, 'gap', 'BlockComment'],
        \  [1, 'StartAnalogVoltage', 'Name'], [2, 'ClockRelations', 'Statement'],
        \  [2, 'list', 'LineComment'], [4, 'StopAnalogVoltage', 'Name'],
        \  [4, 'TestType', 'Name'], [6, 'pin', 'String'], [7, 'V', 'Statement'],
        \  [7, '0;', 'Data'], [7, 'Stop', 'Statement']])
endfor

" A long variable must not restart the function search on each line.
call append('$', ["Period 'root."] + repeat([repeat('part.', 20)], 200)
      \ + ['"tail".Typ + lib.adjust(1ns)'';'])
call s:Check(line('$') - 1, 'part', 'Name')
call assert_true(index(map(synstack(line('$') - 1, 1), 'synIDattr(v:val, "name")'), 'stilQualifier') >= 0)
call s:Check(line('$'), 'tail', 'String')
call s:Check(line('$'), 'Typ', 'Property')
call s:Check(line('$'), 'lib', 'Function')

" Request a cold syntax lookup well beyond the normal redraw window.
for row in ["Fixed { slow = '1ns';", "F { slow = /* offset */ '1ns';",
      \ "ObserveValue { slow { Min '1ns'; }"]
  call append('$', ['Spec { Variable', row]
        \ + repeat(['// gap'], 30) + ["fast = '2ns';", '}', '}'])
  setlocal syntax=stil
  call s:Check(line('$') - 2, '2ns', 'Unit')
endfor
for [opener, body, closer, token, group] in [
      \ ['V { scan=', '0101HX', '; }', '0101HX', 'Data'],
      \ ['Fixed { scan=', '0101HX', '; }', '0101HX', 'Data'],
      \ ['  Macro "load" { pins=', 'HHLLXX', '; }', 'HHLLXX', 'Data'],
      \ ['SignalGroups {', '  alias = one_pin;', '}', 'one_pin', 'Name'],
      \ ['Waveforms {', "  clk { 01N { '0ns' D/U/N; } }", '}', '01N', 'WaveformChar'],
      \ ['Waveforms { clk {', "  C { '10ns' D; }", '} }', 'C', 'WaveformChar'],
      \ ["Waveforms { clk {\n  Ann {* note *}", "  W { '0ns' D; }", '} }', 'W', 'WaveformChar'],
      \ ["Vector { bus {\n  Ann {* note *}", '  LH;', '} }', 'LH', 'Data'],
      \ ['Ann {*', '  Timing', '*}', 'Timing', 'Annotation'],
      \ ['/*', '  Pattern', '*/', 'Pattern', 'BlockComment']]
  call append('$', split(opener, "\n") + repeat([body], 600) + [closer])
  setlocal syntax=stil
  call s:Check(line('$') - 100, token, group)
endfor

" A cold jump can start syntax replay on the closing quote of a prior expression.
call append('$', ["Period 't +", "  1ns';", 'Fixed { scan='] + repeat(['0101HX'], 1026) + ['; }'])
setlocal syntax=stil
call s:Check(line('$') - 1, '0101HX', 'Data')
call append('$', repeat(['V { pins=01HX; }'], 100000))
call s:Check(line('$'), 'V', 'Statement')
call s:Check(line('$'), '01HX', 'Data')
" Statement keywords can be literal sequences of waveform characters.
for word in ['Call', 'Macro', 'Vector', 'Condition', 'SignalGroups', 'Waveforms', 'SubWaveforms']
  call append('$', ['V { bus=', '  ' . word] + repeat(['  LH'], 20) + ['; }'])
  setlocal syntax=stil
  call s:Check(line('$') - 17, 'LH', 'Data')
  call append('$', ['Waveforms { bus {', word . " { '0ns' D/U; }"]
        \ + repeat(["  01 { '0ns' D/U; }"], 20) + ['} }'])
  setlocal syntax=stil
  call s:Check(line('$') - 17, '01', 'WaveformChar')
endfor
for note in [['/* range */'], ['/* range', '   ends */']]
  call append('$', ['Macro load { scan='] + note + repeat(['LH01'], 100) + ['; }'])
  setlocal syntax=stil
  call s:Check(line('$') - 50, 'LH01', 'Data')
endfor
" A jump can otherwise start replay in the middle of an earlier expression.
let first = line('$')
call append('$', ["SignalGroups {", " grp = 'one +", "two';", '}', 'ScanStructures {', '// head']
      \ + repeat(['ScanChain chain {', ' ScanLength 2;', ' ScanCells { "a"; "b"; }',
      \           ' ScanOut so;', '}'], 220) + ['}'])
setlocal syntax=stil
call s:Check(first + 1030, 'ScanOut', 'Property')

call append('$', ['Signals {'] + repeat([' "a" In; "b" Out;'], 1200) + ['}'])
setlocal syntax=stil
call s:Check(line('$') - 1, 'Out', 'Type')
call assert_true(index(map(synstack(line('$') - 1, 3), 'synIDattr(v:val, "name")'), 'stilDeclarations') >= 0)

for row in [' "a" CTSIQ;', ' "a" CTSIQ; "b"; "c";', ' "\ff[2] " ; "\ff[1] " ; "\ff[0] " ;',
      \ ' "a" CTSIQ; // cell }', ' "a" CTSIQ; /* cell } */', ' ! "a" CTSIQ;',
      \ ' "a" CTSIQ; ! "b}" CT2; // tail']
  call append('$', ['ScanCells {'] + repeat([row], 1200)
        \ + [' "last" IddqTestPoint;', substitute(row, '//.*$', '', '') . ' } ScanOut so;']
        \ + repeat(['// gap'], 10) + ['V { pin=LH; }'])
  setlocal syntax=stil
  call s:Check(line('$') - 12, 'last', 'String')
  call s:Check(line('$') - 12, 'Iddq', 'Name')
  call s:Check(line('$') - 11, 'ScanOut', 'Property')
  setlocal syntax=stil
  call s:Check(line('$'), 'LH', 'Data')
endfor
" A single typed-looking row can end an ordinary list of two names.
for keyword in ['ScanCells', 'ScanMasterClock']
  call append('$', ['ScanStructures { ScanChain chain {', 'ScanLength 2;', keyword,
        \ '"a" CT1; // tail'] + repeat(['// gap'], 10) + ['ScanSlaveClock c;', 'ScanInversion 0;', '} }'])
  setlocal syntax=stil
  call s:Check(line('$') - 2, 'ScanSlaveClock', 'Property')
  call s:Check(line('$') - 1, 'ScanInversion', 'Property')
endfor
" A cold restart can mistake distant comment text or an incomplete
" pattern for cell records. Resume normal syntax at the next boundary.
for [start, finish] in [['/*', '*/'], ['Pattern p {', '']]
  call append('$', [start] + repeat([' "a" CT1; // tail'], 1200)
        \ + [finish, 'V { pin=LH; }', 'Stop;'])
  setlocal syntax=stil
  call synID(line('$') - 3, 3, 1)
  call s:Check(line('$') - 1, 'V', 'Statement')
  call s:Check(line('$') - 1, 'LH', 'Data')
endfor
" Two quoted names can be pattern entries or subwaveform references.
for g:stil_version in [1999, 2023]
  for [opener, row, target, token, group, closer] in [
        \ ['PatList {', '"alpha"; "beta";', 'IddqTestPoint;', 'Iddq', 'Name', '}'],
        \ ['PatList {', '"\a " ; "\b " ;', 'test { Start go; }', 'Start', 'Statement', '}'],
        \ ['Waveforms { clk { 01 {', '"rise"; "fall";', '\r3 pulse[#];', '#', 'Substitution', '} } }'],
        \ ['Waveforms { clk { 01 {', '"\a " ; "\b " ;', '\r3 pulse[#];', '#', 'Substitution', '} } }'],
        \ ['ScanCells {', '"a" CTSIQ; "b";', '"c" IddqTestPoint;', 'Iddq', 'Name', '}'],
        \ ['Signals {', '"a" In; "b" Out;', 'clk In;', 'In', 'Type', '}'],
        \ ['Selector fast {', '"a" Typ; "b" Max;', '"c" Min;', 'Min', 'Property', '}']]
    call append('$', [opener] + repeat([row], 30) + [target, closer, 'Stop;'])
    setlocal syntax=stil
    call s:Check(line('$') - 2, token, group)
    call s:Check(line('$'), 'Stop', 'Statement')
  endfor
endfor
for header in ['SignalGroups { alias = pin; }', "Waveforms { clk { C { '0ns' U; } } }",
      \ 'V { pins=0101; }', 'Macro "do" { scan=XX; }']
  call append('$', [header] + repeat(['Stop;'], 80))
  setlocal syntax=stil
  call s:Check(line('$'), 'Stop', 'Statement')
endfor

" Edition tables omit some spellings used as statements or events elsewhere.
for g:stil_version in [1999, 2023]
  enew!
  setlocal syntax=stil
  let names = g:stil_version == 1999 ? ['C', 'CompareOff', 'CompareOffWindow']
        \ : ['ScanClock', 'LeadingEdge', 'TrailingEdge', 'Gated', 'OffState',
        \    'FreeRunningClockStart', 'FreeRunningClockStop']
  for name in names + ['Duration']
    call s:Example([name . ': Stop;', name . ' /* label */', ': C { pin=H; }'],
          \ [[0, name, 'Label'], [1, name, 'Label'], [2, 'C', 'Statement'], [2, 'H', 'Data']])
  endfor
  for label in ['Duration', 'Duration.edge']
    call s:Example(["SubWaveforms { " . label . ": Duration '1ns' { '0ns' D; } }"],
          \ [[0, label, 'Label'], [0, "Duration '", 'Property'], [0, '1ns', 'Unit'], [0, 'D;', 'Event']])
  endfor
  call s:Example(["Waveforms { io { 01 { '0ns' CompareOff/CompareOffWindow; } } }"],
        \ [[0, 'CompareOff/', 'Event'], [0, 'CompareOffWindow', 'Event']])
  if g:stil_version == 1999
    call s:Example(["Waveforms { io { 01 { '0ns' \\r2 CompareOff; } } }"],
          \ [[0, '\r2', 'Flag'], [0, 'CompareOff', 'Name']])
    call s:Example(["Waveforms { io { 01 { '0ns' \\r2 CompareOff[#];",
          \ " '1ns' CompareOffWindow.part; '2ns' CompareOffWindow[#]; } } }"],
          \ [[0, 'CompareOff', 'Name'], [1, 'CompareOffWindow.', 'Name'],
          \  [1, 'CompareOffWindow[', 'Name']])
  else
    call s:Example(['Timing { FreeRunningClock {',
          \ " ScanClock[1] { Period '2ns'; OffState D; }",
          \ " ScanClock /* clock */ { Period '3ns'; Gated; }",
          \ " Fixed { Period '1ns'; OffState U; } } }",
          \ 'Signals { clk In { ScanClock /* attribute */ ; } }'],
          \ [[1, 'ScanClock', 'Name'], [2, 'ScanClock', 'Name'], [3, 'Fixed', 'Name'],
          \  [3, 'Period', 'Property'], [3, 'U;', 'Event'], [4, 'ScanClock', 'Property']])
    call s:Example(['Timing { FreeRunningClock { Gated { Period ''10ns''; Gated; }',
          \ ' LeadingEdge[1] { LeadingEdge ''1ns''; OffState D; } } }'],
          \ [[0, 'Gated {', 'Name'], [0, 'Gated;', 'Property'], [1, 'LeadingEdge[', 'Name'],
          \  [1, 'LeadingEdge ', 'Property'], [1, 'OffState', 'Property'], [1, 'D;', 'Event']])
    enew!
    call setline(1, ['Timing { FreeRunningClock { clk {', ' OffState', ' /* waiting */',
          \ ' D;', '} } }'])
    setlocal syntax=stil
    call s:Check(4, 'D;', 'Event')
  endif
  " Repeated jumps across the sync window must find vectors whose first
  " timed assignment starts on the next line.
  enew!
  let rows = [' V {', ' @10 { pin=' . repeat('DU', 40) . '; } @20 io=', '']
        \ + repeat([' // gap'], 10) + ['LH;', ' clk=LH; } Stop;']
  call setline(1, ['Pattern run {'] + repeat(rows, 100) + ['}'])
  setlocal synmaxcol=48 syntax=stil
  for n in range(100)
    let nr = len(rows) * (1 + (n * 73) % 100)
    call s:Check(nr, 'LH', 'Event')
    call s:Check(nr + 1, 'LH', 'Data')
    call s:Check(nr + 1, 'Stop', 'Statement')
  endfor
  " A first lookup in multiline text must not restart at sample STIL code.
  for [open, close, role] in [['Ann {*', '*}', 'Annotation'],
        \ ['ANN {* TESSENT_PRAGMA variable x', '*}', 'Annotation'],
        \ ['/*', '*/', 'BlockComment'], ['Signals { "', '" In; }', 'String']]
    let samples = [[' sample', 'V { x=1; }'], [' sample', 'ScanLength 10;'],
          \ [' sample', 'SignalGroups { a=pin; }'], ['W init;', 'V { x=1; }'],
          \ ['W init;', 'V {', ' @10 { x=D; } }'],
          \ ['W init;', 'V { x=1; }', ' * example/test'],
          \ ['ScanChain example {', 'ScanLength 10;', '}']]
    " Quoted declaration and scan examples cannot occur inside a quoted name.
    if role !=# 'String'
      call extend(samples, [['"pin" In; "po" Out;'], ['"a" CT1;', '"b" CT2;'],
            \ repeat(['"a"', ' CT1;'], 4),
            \ ['"\a[1] " ; "\b[2] " ; "\c[3] " ;'],
            \ repeat(['"pin" In; "po" Out;'], 4), repeat(['! "bit" CTSIQ;'], 5)])
    endif
    for sample in samples
      enew!
      call setline(1, ['STIL 1.0;', open] + sample + repeat([' body'], 128)
            \ + ['Stop;', ' end ' . close, 'Pattern run { Stop; }'])
      setlocal syntax=stil
      call s:Check(line('$') - 2, 'Stop', role)
      call s:Check(line('$'), 'Pattern', 'Block')
    endfor
  endfor
  for [prefix, tail] in [[['W init;', 'V { x=1; }'], ' end "'],
        \ [['ScanChain example {', 'ScanLength 10;', '}'], ' end " /* direction */'],
        \ [['W init;', 'V { x=1; }'], ' end " // direction']]
    enew!
    call setline(1, ['Signals { "'] + prefix + repeat([' body'], 128)
          \ + ['Stop;', tail, 'In; }', 'Pattern run { Stop; }'])
    setlocal syntax=stil
    call s:Check(line('$') - 3, 'Stop', 'String')
    call s:Check(line('$') - 1, 'In', 'Type')
    call s:Check(line('$'), 'Pattern', 'Block')
  endfor
  " A wrapped pragma may have quoted pins and braced option values.
  for rows in [['"pin" In; "po" Out;'], ['"a" CT1;', '"b" CT2;'],
        \ ['"\a[1] " ; "\b[2] " ; "\c[3] " ;'], ['W init;', 'V { x=1; }']]
    enew!
    call setline(1, ['ANN {* TESSENT_PRAGMA variable x'] + rows + repeat([' text'], 32)
          \ + [' -var_bits {4:0}', ' -pin "dut/so" *}', 'Pattern p { Stop; }'])
    setlocal syntax=stil
    call s:Check(line('$') - 2, '-var_bits', 'PragmaOption')
    call s:Check(line('$') - 1, '-pin', 'PragmaOption')
    call s:Check(line('$'), 'Pattern', 'Block')
  endfor
  " The final record can share a line with the end of the comment.
  for records in [['"a" CT1;', '"b" CT2;'], repeat(['"a" In; "b" Out;'], 4),
        \ repeat(['"\a[1] " ; "\b[2] " ; "\c[3] " ;'], 3)]
    for tail in [' */', ' done */', ' */ // comment', ' */ Stop;']
      enew!
      call setline(1, ['/*'] + records[:-2] + [records[-1] . tail]
            \ + repeat(['// gap'], 20) + ['Stop;'])
      setlocal syntax=stil
      call s:Check(line('$'), 'Stop', 'Statement')
    endfor
  endfor
endfor

" Punctuation inside an annotation must not exhaust the regex stack.
enew!
call setline(1, ['Ann {*', 'W init;', 'V { x=1; }', repeat('p/q*', 3000)]
      \ + repeat([' * note/test'], 940) + ['Stop;', ' end *}', 'Pattern p { Stop; }'])
let saved_budget = &maxmempattern
set maxmempattern=256
setlocal synmaxcol=0 syntax=stil
call s:Check(line('$') - 2, 'Stop', 'Annotation')
call s:Check(line('$'), 'Pattern', 'Block')
let &maxmempattern = saved_budget

" Label lookahead must not retry every suffix of a long domain.
enew!
setlocal synmaxcol=0 syntax=stil
for prefix in [repeat(' ', 1000), repeat('a.', 10000)]
  call s:Example(["Period '" . prefix . '"delay"(1ns)'';', 'Waveforms { }'],
        \ [[0, 'delay', 'Function'], [1, 'Waveforms', 'Block']])
endfor
setlocal synmaxcol=48 syntax=stil
call s:Example(['Call load {', ' clk=P;', ' si=' . repeat('x', 80) . '; } Call lib.'
      \ . repeat('x.', 10000) . 'last;', 'Stop;'], [[3, 'Stop', 'Statement']])
call s:Example(['Macro ' . repeat('a . /*x*/ ', 2000) . 'load', ' { si=LH; }', 'Stop;'],
      \ [[1, 'LH', 'Data'], [2, 'Stop', 'Statement']])
call s:Example(['PatternBurst b {', ' Procedures lib.' . repeat('a.', 10000) . 'b;',
      \ ' ScanStructures other;', ' PatList { p; }', '}', 'Pattern p { chip.first: V { x=H; } }'],
      \ [[1, 'lib', 'Name'], [2, 'ScanStructures', 'Block'], [5, 'chip', 'Label'],
      \  [5, 'first', 'Label'], [5, 'H;', 'Data']])

" A closing brace can be hidden at any level of a timing definition.
for g:stil_version in [1999, 2023]
  for limit in [48, 0]
    enew!
    let &l:synmaxcol = limit
    setlocal syntax=stil
    let gap = repeat(' ', 60)
    " A version declaration scopes extension names only until its closing brace.
    for revision in ['1.0', '2.0']
      " While editing, the extension list can end at EOF before the brace is typed.
      call s:Example(['STIL ' . revision . ' {', ' Design 2005;'], [[1, 'Design', 'Property']])
      call s:Example(['}', 'Header { Title "Design"; }'], [[1, 'Title', 'Property']])
      call s:Example(['/* leading', gap . '*/ STIL ' . revision . ' {',
            \ ' Design 2005; TRC P2006; }'], [[0, 'leading', 'BlockComment'],
            \  [2, 'Design', 'Property'], [2, 'P2006', 'Revision']])
      for start in ['STIL ' . revision . ' { ', 'STIL ' . revision . ' { /* " */ ']
        call s:Example([start . repeat(' ', 37 - len(start)) . 'Ann {* " *} "foo',
              \ 'bar"; Design 2005; }', 'Header { Title "end"; }'],
              \ [[1, 'bar', 'String'], [1, 'Design', 'Property'], [2, 'Header', 'Block']])
        call s:Example([start . gap . '/* " */ "one" "two', 'part"; Design 2005; }',
              \ 'Header { Title "test"; }'], [[1, 'part', 'String'], [1, 'Design', 'Property'],
              \  [2, 'Header', 'Block']])
        call s:Example([start . '"foo', 'bar' . gap . '" ;', ' Design 2005; }',
              \ 'Header { Title "Design"; }'], [[1, 'bar', 'String'],
              \  [2, 'Design', 'Property'], [3, 'Header', 'Block']])
        call s:Example([start . gap . '"foo', 'middle', 'bar' . gap . '" ;',
              \ ' Design 2005; }', 'Header { Title "Design"; }'], [[1, 'middle', 'String'],
              \  [2, 'bar', 'String'], [3, 'Design', 'Property'], [4, 'Header', 'Block']])
        call s:Example([start . gap . '"foo', 'bar}q" ;', ' Design 2005; TRC P2006; }',
              \ 'Header { Title "Design"; }', 'Signals { Design In; }',
              \ 'Pattern p { V { pin=H; } }'],
              \ [[1, 'bar', 'String'], [2, 'Design', 'Property'], [2, 'P2006', 'Revision'],
              \  [3, 'Header', 'Block'], [4, 'In;', 'Type'], [5, 'H;', 'Data']])
      endfor
      call s:Example(['STIL ' . revision . ' { Ann {* brace } *}',
            \ ' ANN {* TESSENT_PRAGMA variable -pin "p" *}',
            \ ' Design 2005; }', 'Header { Title "Design"; }'],
            \ [[0, 'Ann', 'Statement'], [0, 'brace', 'Annotation'],
            \  [1, 'ANN', 'Statement'], [1, 'variable', 'PragmaKind'],
            \  [1, '-pin', 'PragmaOption'], [2, 'Design', 'Property'], [3, 'Title', 'Property']])
      call s:Example(['/*' . gap . '*/ STIL ' . revision . ' {', ' Design 2005; }',
            \ 'STIL ' . revision . ' { Design 2005;' . gap . '} /* trailing',
            \ ' end */ Signals { Design In; }', '// ' . gap . 'STIL 1.0 {', ' Design: Stop;'],
            \ [[1, 'Design', 'Property'], [3, 'Design', 'Name'], [3, 'In;', 'Type'],
            \  [5, 'Design', 'Label'], [5, 'Stop', 'Statement']])
      call s:Example(['STIL', revision, '{', ' Design 2005; }',
            \ gap . 'STIL ' . revision . ' {', ' Design 2005; }',
            \ 'STIL ' . revision . ' { Design 2005;' . gap . '} /* trailing',
            \ ' more */ Header { Title "Design"; }'],
            \ [[1, revision, 'Number'], [2, '{', 'Delimiter'], [3, 'Design', 'Property'],
            \  [5, 'Design', 'Property'], [5, '}', 'Delimiter'],
            \  [7, 'more', 'BlockComment'], [7, 'Header', 'Block'],
            \  [7, 'Title', 'Property']])
      for head in [['STIL' . gap . revision . ' {'], ['STIL ' . revision . gap . '{'],
            \ ['STIL' . gap . revision, '{'], ['STIL /*' . gap . '*/ ' . revision . ' {'],
            \ ['STIL ' . revision . ' // {', ' /* } */ {'],
            \ ['STIL ' . revision . ' /* split', ' end */ {']]
        call s:Example(head + [' Design 2005; TRC P2006; }', 'Signals { Design In; }'],
              \ [[0, 'STIL', 'Block'], [len(head), 'Design', 'Property'],
              \  [len(head), 'P2006', 'Revision'], [len(head) + 1, 'Design', 'Name'],
              \  [len(head) + 1, 'In;', 'Type']])
      endfor
      for tail in ['}', '/* } */ } // {', '} Header {']
        let header = tail =~# 'Header' ? [] : ['Header {']
        call s:Example(['STIL ' . revision . ' { Design 2005;' . gap . tail]
              \ + header + [' Title "Design"; }', 'Pattern p { ANN {* Pattern:0 *} V { pin=L; } }'],
              \ [[0, 'Design', 'Property'], [1 + len(header), 'Title', 'Property'],
              \  [1 + len(header), 'Design', 'String'], [2 + len(header), 'ANN', 'Statement'],
              \  [2 + len(header), 'L;', 'Data']])
      endfor
      call s:Example(['STIL ' . revision . ' /* { */;', 'Signals { Design In; }',
            \ 'STIL ' . revision . ' { // ' . gap . '}', ' Design 2005; }'],
            \ [[0, revision, 'Number'], [1, 'Design', 'Name'], [1, 'In;', 'Type'],
            \  [3, 'Design', 'Property']])
    endfor
    " Tessent IJTAG symbolic variables can produce consecutive pragmas.
    " A marker inside ordinary annotation text does not start a pragma.
    call s:Example(['Ann {* plain' . gap . 'ANN {* TESSENT_PRAGMA variable',
          \ ' -pin text TODO *} Stop;'], [[1, '-pin', 'Annotation'],
          \  [1, 'TODO', 'Todo'], [1, 'Stop', 'Statement']])
    for head in ['Ann' . gap . '{*', 'ANN /* note */' . gap . '{*', gap . 'ANN {*',
          \ 'Ann {* first' . gap . '*} ANN {*', 'ANN /* long' . gap . '*/ {*']
      call s:Example(['V {', head, ' TESSENT_PRAGMA variable -pin "io" *}', ' clk=LH; } Stop;'],
            \ [[2, 'TESSENT_PRAGMA', 'Pragma'], [2, 'variable', 'PragmaKind'],
            \  [2, '-pin', 'PragmaOption'], [3, 'LH', 'Data'], [3, 'Stop', 'Statement']])
      call s:Example([head . ' TESSENT_PRAGMA', ' procedure -type read *} Stop;',
            \ head . ' ordinary', ' procedure -type read TODO *} Stop;'],
            \ [[1, 'procedure', 'PragmaKind'], [1, '-type', 'PragmaOption'], [1, 'Stop', 'Statement'],
            \  [3, 'procedure', 'Annotation'], [3, '-type', 'Annotation'], [3, 'TODO', 'Todo'],
            \  [3, 'Stop', 'Statement']])
    endfor
    for head in ['Ann {* TESSENT_PRAGMA variable', 'ANN' . gap . '{* TESSENT_PRAGMA variable']
      call s:Example([head . gap . '"first', ' -pin text" -type read *} Stop;',
            \ head . ' "first' . gap . '"', ' -pin io *} Stop;'],
            \ [[1, '-pin', 'Annotation'], [1, '-type', 'PragmaOption'], [1, 'Stop', 'Statement'],
            \  [3, '-pin', 'PragmaOption'], [3, 'Stop', 'Statement']])
    endfor
    " A quote on the last visible column and several more beyond the
    " limit can either end an option value or leave it open.
    for prefix in ['', 'Ann {* TESSENT_PRAGMA procedure *} ', 'V { "TESSENT_PRAGMA"=LH; } ']
      call s:Example([prefix . 'Ann {* TESSENT_PRAGMA variable -pin ' . gap
            \ . '"foo TESSENT_PRAGMA bar"', ' -type read *} Stop;',
            \ prefix . 'ANN {* TESSENT_PRAGMA variable "first',
            \ ' a TESSENT_PRAGMA' . gap . '"', ' -pin io *} Stop;'],
            \ [[1, '-type', 'PragmaOption'], [1, 'Stop', 'Statement'],
            \  [3, 'TESSENT_PRAGMA', 'Annotation'], [4, '-pin', 'PragmaOption'],
            \  [4, 'Stop', 'Statement']])
    endfor
    for pad in [30, 48, 60]
      call s:Example(['Ann {*', repeat(' ', pad) . 'TESSENT_PRAGMA variable "first',
            \ ' -pin text" -type read *} Stop;', 'Ann {* TESSENT_PRAGMA variable "first',
            \ repeat(' ', pad) . 'TESSENT_PRAGMA text' . gap . '"', ' -pin io *} Stop;'],
            \ [[2, '-pin', 'Annotation'], [2, '-type', 'PragmaOption'],
            \  [5, '-pin', 'PragmaOption']])
    endfor
    for pad in [39, 40, 60]
      let part = ' -type "' . repeat('x', pad)
      call s:Example(['ANN {* TESSENT_PRAGMA variable', part . '" "more',
            \ ' -pin text" -type read *} Stop;', 'Ann {* TESSENT_PRAGMA procedure "start',
            \ repeat('x', pad + 12) . '" "next', ' -pin text" -type read *} Stop;'],
            \ [[1, '-type', 'PragmaOption'], [2, '-pin', 'Annotation'], [2, '-type', 'PragmaOption'],
            \  [5, '-pin', 'Annotation'], [5, '-type', 'PragmaOption'], [5, 'Stop', 'Statement']])
    endfor
    for batch in [31, 32, 33]
      let rows = [' ANN {* TESSENT_PRAGMA variable "first', ' -pin text" -type read *}']
      call s:Example(repeat(rows, batch) + ['Ann {* plain', ' TODO *} V { x=LH; } Stop;'],
            \ [[2, 'ANN', 'Statement'], [2, 'variable', 'PragmaKind'],
            \  [2 * batch - 1, '-pin', 'Annotation'], [2 * batch - 1, '-type', 'PragmaOption'],
            \  [2 * batch, 'Ann', 'Statement'], [2 * batch + 1, 'TODO', 'Todo'],
            \  [2 * batch + 1, 'LH', 'Data'], [2 * batch + 1, 'Stop', 'Statement']])
    endfor
    for batch in [15, 16, 17, 63, 64, 65]
      call s:Example(['Ann {* TESSENT_PRAGMA variable x']
            \ + repeat([' -type read -pin "dut -port so"'], batch)
            \ + [' -type "two', ' -pin text" -var_bits {0} *} Stop;'],
            \ [[1, '-type', 'PragmaOption'], [batch, '-pin', 'PragmaOption'],
            \  [batch, '-port', 'Annotation'], [batch + 2, '-pin', 'Annotation'],
            \  [batch + 2, '-var_bits', 'PragmaOption'], [batch + 2, 'Stop', 'Statement']])
      call s:Example(repeat(['Ann {* TESSENT_PRAGMA variable "a * b" -pin x *}'], batch)
            \ + ['ANN {* x ** y *} V { clk=LH; } Stop;'],
            \ [[0, 'variable', 'PragmaKind'], [batch - 1, '-pin', 'PragmaOption'],
            \  [batch, '**', 'Annotation'], [batch, 'LH', 'Data'], [batch, 'Stop', 'Statement']])
      let note = ' Ann {* TESSENT_PRAGMA variable status -type read -pin so *}'
      call s:Example(['Ann {* Pattern:0 Vector:124 TesterCycle:243 *}']
            \ + repeat([note], batch - 1)
            \ + ['ANN {* TESSENT_PRAGMA pattern_set p *} V{x=H;}',
            \    'Ann {* ordinary *}', 'Ann {* text * with an asterisk', '  TODO *} Stop;'],
            \ [[0, 'Pattern', 'Annotation'], [1, 'variable', 'PragmaKind'],
            \  [batch - 1, '-type', 'PragmaOption'], [batch, 'ANN', 'Statement'],
            \  [batch, 'pattern_set', 'PragmaKind'], [batch, 'H;', 'Data'],
            \  [batch + 2, 'asterisk', 'Annotation'], [batch + 3, 'TODO', 'Todo'],
            \  [batch + 3, 'Stop', 'Statement']])
    endfor
    " A hidden semicolon must end a nested Include even in a split filename.
    let path = repeat('p', 64)
    call s:Example(['Signals {', ' Include "pins.stil"', ' // ' . path . ' ";',
          \ ' IfNeed Signals;', ' pin In;', '}'],
          \ [[2, '//', 'LineComment'], [3, 'IfNeed', 'Include'], [3, 'Signals', 'Block'],
          \  [4, 'In;', 'Type']])
    call s:Example(['Signals {', ' Include // ' . path . ' ";', ' "file" IfNeed Signals;',
          \ ' Include "pins"', ' . // ' . path . ' ";', ' "extra" IfNeed Spec;',
          \ ' Include "more"', ' IfNeed // ' . path . ' ";', ' Signals;', ' pin In;', '}'],
          \ [[2, 'IfNeed', 'Include'], [5, 'IfNeed', 'Include'], [8, 'Signals', 'Block'],
          \  [9, 'In;', 'Type']])
    call s:Example(['Signals {', ' Include "lib;/*old*/.' . path . '" IfNeed Signals;',
          \ ' pin In;', '}', 'Pattern run { Stop; }'],
          \ [[1, 'Include', 'Include'], [1, '/*old', 'String'], [2, 'In;', 'Type'],
          \  [4, 'Stop', 'Statement']])
    for tail in ['dir/' . path . '" . "more;data" IfNeed Signals;',
          \ 'dir//' . path . '";']
      call s:Example(['Signals {', ' Include "parts', tail, ' pin In;', '}'],
            \ [[2, 'dir/', 'String'], [3, 'In;', 'Type']])
    endfor
    call s:Example(['ScanCellType ff {', ' Include "parts." // path',
          \ '  . "lib;' . path . '" /* gap */ IfNeed UserKeywords;',
          \ ' CellIn si; CellOut so;', '}'],
          \ [[0, 'ScanCellType', 'Block'], [1, 'path', 'LineComment'], [2, 'lib;', 'String'],
          \  [3, 'CellIn', 'Property'], [3, 'so;', 'Name']])
    call s:Example(['Waveforms { pin {', ' Include "split', 'name/' . path . '";',
          \ " Include { '0ns' D/U; }", '} }', 'V {',
          \ ' Include "lib.stil" /* ; ' . path . ' */ IfNeed Pattern;',
          \ ' pins=Include;', '}', 'IddqTestPoint;'],
          \ [[2, 'name', 'String'], [3, 'Include', 'WaveformChar'], [3, 'D/U', 'Event'],
          \  [6, '/*', 'BlockComment'], [7, 'Include', 'Data'], [9, 'Iddq', 'Statement']])

    call s:Example(['Timing { WaveformTable first {',
          \ "SubWaveforms { pulse: Duration '10ns' { D; /* edge */ } }",
          \ "Waveforms { pin { A { '0ns' pulse; } } } }",
          \ 'WaveformTable second {', 'Waveforms { pin {',
          \ "Spec { '0ns' D/U/D/U; }",
          \ 'A { InheritWaveform first.shape.' . repeat(' ', 50) . 'V; } } } } }',
          \ 'Pattern run { ANN {* Pattern:0 *} V { pin=H; } }'],
          \ [[1, 'D;', 'Event'], [2, 'Waveforms', 'Block'], [2, 'A {', 'WaveformChar'],
          \  [3, 'WaveformTable', 'Block'], [5, 'Spec', 'WaveformChar'],
          \  [6, 'Inherit', 'Property'], [7, 'Pattern', 'Block'], [7, 'ANN', 'Statement'],
          \  [7, 'H;', 'Data']])
    setlocal syntax=stil
    call s:Example(["Waveforms { pin { A { '0ns' D; /* long comment */ } } } }",
          \ 'WaveformTable /* gap */ "fast" {', " Period '5ns';", ' Waveforms { } }'],
          \ [[1, 'WaveformTable', 'Block'], [1, 'fast', 'String'], [2, 'Period', 'Property']])
    call s:Example(['Timing { WaveformTable first {', 'Waveforms { pin {',
          \ "A { '0ns' D; /* } } */" . repeat(' ', 48) . '}',
          \ "Spec { '0ns' D/U/D/U; /* long comment about the pin */ } } } } }",
          \ 'PatternExec { Timing t; PatternBurst b; }'],
          \ [[2, 'D;', 'Event'], [3, 'Spec', 'WaveformChar'], [3, 'D/U', 'Event'],
          \  [4, 'PatternExec', 'Block'], [4, 'Timing', 'Block']])
    call s:Example(['V ' . repeat('/**/', 15) . '// note', ' { pin=HL; }',
          \ 'Waveforms ' . repeat('/**/', 15) . '// /*', " { pin { 01 { '0ns' D/U; } } }",
          \ 'Pattern run { IddqTestPoint; }'],
          \ [[0, '/**/', 'BlockComment'], [1, 'HL;', 'Data'], [3, '01', 'WaveformChar'],
          \  [3, 'D/U', 'Event'], [4, 'Iddq', 'Statement']])
    call s:Example(["Waveforms { pin { A { '0ns' D; /* end of first pin */ } }",
          \ "second { 01 { '0ns' D/U; } }", '}', 'Pattern p { Stop; }'],
          \ [[1, 'second', 'Name'], [1, '01', 'WaveformChar'], [1, 'D/U', 'Event'],
          \  [3, 'Stop', 'Statement']])
    call s:Example(['Waveforms { pin {', ' InheritWaveform first.' . repeat(' ', 48) . 'shape;',
          \ ' A { InheritWaveform first.shape.' . repeat(' ', 48) . 'V; }',
          \ "Spec { '0ns' D/U/D/U; }", '} }', 'Pattern p { Stop; }'],
          \ [[2, 'A {', 'WaveformChar'], [3, 'Spec', 'WaveformChar'],
          \  [3, 'D/U', 'Event'], [5, 'Stop', 'Statement']])
    call s:Example(['V { @10 ' . repeat('/**/', 15) . '{ clk=DU; } }',
          \ 'Pattern run { Stop; }'], [[0, '@', 'Operator'], [1, 'Pattern', 'Block'],
          \  [1, 'Stop', 'Statement']])
  endfor
  enew!
  setlocal synmaxcol=0 syntax=stil
  for count_comments in [127, 128, 129]
    call s:Example(['V { pin=H' . repeat('/**/', count_comments)
          \ . '/* // TODO */L; } // end', 'V /**//**/// gap', ' { pin=U; }'],
          \ [[0, '// TODO', 'BlockComment'], [0, 'TODO', 'Todo'], [0, 'L;', 'Data'],
          \  [0, 'end', 'LineComment'], [1, 'gap', 'LineComment'], [2, 'U;', 'Data']])
  endfor
endfor

" A load error must propagate without changing the user's compatibility flags.
enew!
let saved_cpo = &cpo
set cpo+=Z
let expected_cpo = &cpo
let g:stil_version = []
try
  source syntax/stil.vim
  call assert_report('Expected an invalid edition type to raise E691')
catch /^Vim(if):E691:/
  call assert_false(exists('b:current_syntax'))
  call assert_equal(expected_cpo, &cpo)
finally
  let &cpo = saved_cpo
  unlet g:stil_version
endtry
setlocal syntax=stil
call assert_equal('stil', b:current_syntax)

if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
qa!
