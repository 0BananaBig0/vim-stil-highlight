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
  for [kind, args] in [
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

" A long variable must not restart the function search on each line.
call append('$', ["Period 'root."] + repeat([repeat('part.', 20)], 200)
      \ + ['"tail".Typ + lib.adjust(1ns)'';'])
call s:Check(line('$') - 1, 'part', 'Name')
call assert_true(index(map(synstack(line('$') - 1, 1), 'synIDattr(v:val, "name")'), 'stilQualifier') >= 0)
call s:Check(line('$'), 'tail', 'String')
call s:Check(line('$'), 'Typ', 'Property')
call s:Check(line('$'), 'lib', 'Function')

" Request a cold syntax lookup well beyond the normal redraw window.
for [opener, body, closer, token, group] in [
      \ ['V { scan=', '0101HX', '; }', '0101HX', 'Data'],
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

for row in [' "a" CTSIQ;', ' "a" CTSIQ; "b"; "c";', ' "\ff[2] " ; "\ff[1] " ; "\ff[0] " ;']
  call append('$', ['ScanCells {'] + repeat([row], 1200)
        \ + [' "last" IddqTestPoint;', row . ' } ScanOut so;']
        \ + repeat(['// gap'], 10) + ['V { pin=LH; }'])
  setlocal syntax=stil
  call s:Check(line('$') - 12, 'last', 'String')
  call s:Check(line('$') - 12, 'Iddq', 'Name')
  setlocal syntax=stil
  call s:Check(line('$'), 'LH', 'Data')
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

if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
qa!
