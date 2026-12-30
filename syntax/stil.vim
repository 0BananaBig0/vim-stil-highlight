" Vim syntax file for IEEE 1450 STIL
if exists('b:current_syntax')
  finish
endif
" Restore the user's options even if a syntax command fails during loading.
let s:save_cpo = &cpo
try
set cpo&vim
syntax case match
" IEEE 1450 clause 6 uses ASCII letters, digits and underscores in names.
" Keep these boundaries independent of the user's word-motion settings.
syntax iskeyword 48-57,65-90,_,97-122

syntax keyword stilBlock Header History
syntax keyword stilBlock PatternExec Pattern PatternBurst Timing ScanStructures
      \ nextgroup=@stilReference skipwhite skipnl skipempty
syntax keyword stilInclude Include IfNeed
syntax keyword stilType In Out InOut Supply Pseudo
syntax keyword stilProperty Title Date Source Alignment DataBitCount
      \ ScanLength ScanOutLength ScanInversion InheritWaveform
" Avoid searching for labels and unrelated statements inside a known time value.
syntax keyword stilProperty Period TimeUnit containedin=stilClockList,stilClockFields,stilClockLine
      \ nextgroup=stilExpression skipwhite skipnl skipempty
syntax keyword stilProperty ScanIn ScanOut InheritWaveformTable
      \ nextgroup=@stilReference skipwhite skipnl skipempty
syntax cluster stilSpecContexts contains=stilSpecBody,stilSpecFields
syntax keyword stilProperty Meas Min Typ Max containedin=stilExpression,stilWaveTime,stilQualifier,@stilSpecContexts
syntax keyword stilProperty DefaultState nextgroup=@stilEvent skipwhite skipnl skipempty
" A signal has a single termination value. A burst or PatList entry can
" instead supply a list of signal expressions and their overrides.
syntax keyword stilProperty Termination nextgroup=@stilTermination skipwhite skipnl skipempty
syntax keyword stilConstant TerminateHigh TerminateLow TerminateOff TerminateUnknown
      \ containedin=stilTermination,stilTermResume,stilTerminationFields
syntax keyword stilConstant MSB LSB
syntax keyword stilConstant Infinite containedin=stilReference
syntax keyword stilStatement Shift BreakPoint IDDQTestPoint
syntax keyword stilStatement W Start Stop Goto nextgroup=@stilReference skipwhite skipnl skipempty
syntax cluster stilVectorBodies contains=stilVector,stilVectorResume,stilCallBody
syntax cluster stilStatementBodies contains=stilExtensions,@stilVectorBodies,stilWaves,stilDeclarations,stilGroupBody,
      \stilEvents,stilSubwaveEvents,stilSubwaves,stilCell,stilTimedBlock,stilTimedWrap,stilCellList,stilRoutineList,stilClockBody,
      \stilFreeRunning,stilClockProcedure,stilChainList,stilVariableList,stilIntegerFields,
      \stilSignalFields,@stilSpecContexts,stilClockList,stilClockFields,stilEnvironmentBody,stilNameMapBody,
      \stilFileFields,stilReportBody,stilRecords,stilTermination,stilTermResume,stilPatResume,stilTermList
syntax cluster stilCharacterBodies contains=stilMultiData,stilMultiResume,stilMapping,stilMapTable,stilWaveInherit,stilCharInherit
syntax keyword stilRepeat Loop MatchLoop nextgroup=@stilCount skipwhite skipnl skipempty

" IEEE 1450-2023 Annex F.1. The vimrc selection also applies to included files.
if get(g:, 'stil_version', 2023) !=# '1999'
  " Signal attributes contain clock fields directly. Timing adds one level
  " for signal references, including names shared with vendor statements.
  syntax keyword stilProperty FreeRunningClock nextgroup=@stilClockList skipwhite skipnl skipempty
  syntax keyword stilProperty contained containedin=stilAttributes FreeRunningClock
        \ nextgroup=@stilClockFields skipwhite skipnl skipempty
  syntax keyword stilStatement ShiftMultiple
else
  syntax keyword stilEvent CompareZ CompareZWindow nextgroup=@stilEventSlash skipwhite skipnl skipempty
endif

" Skip stateless tokens during off-screen replay. The backtracking engine
" handles repeated names and numbers cheaply on dense assignment rows.
syntax match stilName display /\%#=1\<[A-Za-z_]\w*\>/
" Duration is a timing field but absent from both reserved-word tables.
" A keyword would outrank the later label match in Duration: Duration '1ns'.
syntax match stilProperty display /\<Duration\>/ containedin=stilSubwaves,stilSubwaveFields
syntax match stilDelimiter display /[][.,]/
      \ containedin=@stilVectorBodies,stilCallTarget,stilGroupBody,
      \stilWaveInherit,stilCharInherit,stilCell
syntax match stilOperator display /!/ containedin=stilCells,stilCellList
syntax match stilOperator display /\.\.\|-/ containedin=stilNameList,stilTimed,stilTimedBlock,@stilVectorBodies,stilFlatContents,
      \stilCells,stilCellList,stilClockProcedure,stilEnable
syntax match stilOperator #[+*/@()<>=]#
syntax match stilOperator contained display /[<>=!]=\|[=?:]/
syntax match stilNumber display /\%#=1\<\d\+\%(\.\d\+\)\?\%([eE][+-]\?\d\+\)\?\>/
let s:groupedInteger = '\%(0[xX]\x\+\%(_\x\+\)*\|\d\+\%(_\d\+\)\+\)'
execute 'syntax match stilNumber contained display /\%#=1\<' . s:groupedInteger . '\>/'
syntax match stilUnit display /\%#=1\<\d\+\%(\.\d\+\)\?\%([eE][+-]\?\d\+\)\?[EPTGMkmunpfa]\?\%(Hz\|Ohm\|Cel\|[AFHmsWV]\)\>/
" A backslash is literal in a quoted STIL name (IEEE 1450-2023 §6.9).
" A name continued from another line may end beyond synmaxcol.
syntax region stilString start=/"/ end=/"/ end=/^[^"]*"/
" Prefer a closed name even if the list opener was hidden or the end lies
" beyond 'synmaxcol'. The region still handles names spanning lines.
syntax match stilString /"[^"]*"/
" Consume whitespace in runs and commit each comment at the first */.
" Repeating a branch per character can exhaust maxmempattern (E363).
let s:gap = '\_s*\%(\%(//.*\n\|/\*\_[^*]*\%(\*\+\_[^*/]\_[^*]*\)*\*\+/\)\_s*\)*'
let s:segment = '\%(\<[A-Za-z_]\w*\>\|"\_[^"]*"\)'
function! s:QualifiedName(first, gap) abort
  return a:first . '\%(' . a:gap . '\.' . a:gap . s:segment . '\)*'
endfunction
let s:name = s:QualifiedName(s:segment, s:gap)
syntax cluster stilTrivia contains=stilBlockComment,stilLineComment,stilAnnotation
" If the name was not a call, consume its dotted suffix once. Otherwise Vim
" retries the function lookahead on every line of a long variable name.
execute 'syntax match stilQualifier contained transparent #\.' . s:gap . s:name . '#'
      \ . ' contains=stilName,stilString,stilDelimiter,@stilTrivia'
" Commit runs of unambiguous tokens every 128 matches to bound the
" regex stack on long scan expressions, vectors and comment lists (E363).
function! s:RepeatBatches(token) abort
  return '\%(\%(\%(' . a:token . '\)\{1,128}\)\@>\)*'
endfunction
let s:comment = '\%(/\*.\{-}\*/\s*\)\@>'
let s:comments = s:RepeatBatches(s:comment)
let s:padding = '\%(\s*\)\@>' . s:comments
" A list or vector terminator may be hidden beyond synmaxcol. Inspect
" the preceding line, skipping quoted names, annotations and comments.
let s:protected = '"[^"]*"\|{\*.\{-}\*}\|{\*\@!\|/\*.\{-}\*/'
function! s:HiddenTerminator(separator, context = '', limit = &l:synmaxcol) abort
  let chunk = '\%([^{"/' . a:separator . ']*\)\@>'
  " s:protected already consumes a plain { and a complete annotation.
  " Do not step past an unclosed {* in search of a second opener.
  let visible = a:separator ==# '{' ? '' : '\|\%<' . a:limit . 'c' . a:separator
  let part = '\%(' . s:protected . '\|/[*/]\@!' . visible . '\)'
  let prefix = '\%(\s*\*/\)\=' . chunk . s:RepeatBatches(part . chunk)
  " A multiline annotation can end on this line without its opening {*.
  let terminator = a:separator ==# '}' ? '\*\@<!}' : a:separator
  return '\%(^' . a:context . prefix . '\%>' . a:limit . 'c' . terminator
endfunction
let s:direction = '\<\%(In\|Out\|InOut\|Supply\|Pseudo\)\>\s*'
let s:semiEnd = ''
let s:listEnd = ''
let s:includeStart = ''
let s:includeEnd = ''
let s:braceEnd = ''
if &l:synmaxcol
  let s:hiddenBrace = s:HiddenTerminator('}')
  " A stray */ or *} after a candidate means it may still be inside
  " a comment or annotation that started on a previous line.
  let s:plain = '\%([^*/"{]*\)\@>'
  let s:lineEnd = s:plain . s:RepeatBatches('\%(' . s:protected . '\)' . s:plain)
        \ . '\%(//.*\)\=\n\)\@<=~'
  let s:listClose = s:HiddenTerminator(';') . s:lineEnd
  let s:listEnd = ' end=~\%#=1^' . s:listClose
  " A filename split inside quotes can end on a line without its opening
  " quote. Require the Include suffix so a semicolon in the path stays text.
  " A comment after a segment separator or keyword can contain a false end.
  let s:includeComment = s:padding . '\%(\%(Include\>\|\.\|IfNeed\>\|\*/\)' . s:padding . '\)\=/[*/]'
  let s:includeEnd = s:listEnd . ' end=~\%#=1^\%(^\%(' . s:includeComment . '\)\@![^"]*"' . s:padding
        \ . s:RepeatBatches('\.' . s:padding . '"[^"]*"' . s:padding)
        \ . '\%(IfNeed\>' . s:padding . '\h\w*' . s:padding . '\)\='
        \ . '\%>' . &l:synmaxcol . 'c;' . s:padding . '\%(//.*\)\=\n\)\@<=~'
  unlet s:includeComment
  let s:braceEnd = ' end=~\%#=1^' . s:hiddenBrace . s:lineEnd
  " Only leave a list at a semicolon reference when a hidden brace
  " preceded it. Variables may also be an ordinary signal name.
  let s:semiEnd = ' end=~\%#=1^\%(\s*\%(SignalGroups\|Variables\|PatternExec\|PatternBurst'
        \ . '\|ScanChain\|WaveformTable\|Procedures\|MacroDefs\|Spec\|Selector\)\>' . s:padding
        \ . '\%(' . s:direction . ';\)\@!' . s:QualifiedName('\%(\h\w*\|"[^"]*"\)', s:padding)
        \ . s:padding . ';\)\@='
        \ . s:hiddenBrace . s:lineEnd
  unlet s:lineEnd s:plain
endif

execute 'syntax region stilBase transparent matchgroup=stilConstant start=/\<Hex\>/ start=/\<Dec\>/'
      \ . ' matchgroup=NONE end=/\ze[;}]/' . s:listEnd . ' contains=stilWaveformChar,@stilTrivia'

" Skip token searches during replay for up to 32 complete lines. Confine
" displayed fields to their row even when synmaxcol hides a closing brace.
function! s:BatchRows(group, row, fields, scope = '') abort
  " Commit each complete line so dense rows cannot accumulate backtracking.
  let line = '\%(\%(\s*\)\@>' . a:row . '\%(//.*\)\=$\)\@>'
  " Use the row pattern once to fit Vim's limit on counted groups. The
  " first row must start here, subsequent rows follow the preceding $.
  execute 'syntax match ' . a:group . 'Rows contained transparent keepend ~\%#=1^.\@='
        \ . '\%(\n\=' . line . '\)\{1,32}~ contains=' . a:group . 'Fields'
        \ . (empty(a:scope) ? '' : ' containedin=' . a:scope)
  execute 'syntax match ' . a:group . 'Fields contained display transparent keepend /^.*$/ contains=' . a:fields
endfunction

" Both lists contain names with optional attribute blocks. Skip label and
" timing searches on each pin or pattern name.
syntax keyword stilBlock Signals PatList nextgroup=@stilDeclarations skipwhite skipnl skipempty
" Unlike a general name, every segment in a replay row must end on this line.
" Never split a pin into shorter candidates for the optional waveform name.
let s:rowSegment = '\%(\h\%(\w*\)\@>\|"[^"]*"\)'
let s:part = s:rowSegment . '\s*'
let s:rowName = s:part . s:RepeatBatches('\.\s*' . s:part)
" A call may split before its first dot.
let s:callName = s:part . '\%(\%(' . s:comment . '\|\n\s*\)\=\.\s*' . s:rowName . '\)\='
" A hidden reference must end on this line. Consume comments and dotted
" segments in bounded runs, including comments on either side of a dot.
let s:destination = s:part . s:RepeatBatches('\%(' . s:comment . '\|\.\s*' . s:comments . s:part . '\)')
let s:entry = s:rowName . '\%(\[[0-9. -]*]\s*\)\='
unlet s:part
" If synmaxcol hid a closing brace, a new block header can restore context.
" Require the opening brace so references in PatList attributes stay local.
let s:waveEnd = ''
let s:mapEnd = ''
let s:subwaveEnd = ''
let s:declarationEnd = ''
let s:nextDeclaration = ''
let s:headers = 'Signals\|SignalGroups\|Timing\|Spec\|Selector'
      \ . '\|PatternExec\|PatternBurst\|ScanStructures\|Procedures\|MacroDefs\|Pattern'
let s:top = s:headers . '\|STIL\|Header\|UserKeywords\|UserFunctions'
if &l:synmaxcol
  let s:includeTypes = s:top . '\|Include\|Ann'
  let s:headers .= '\|PatList'
  let s:declarationEnd = ' end=~^\ze\s*\%(' . s:headers . '\)\>'
        \ . s:gap . '\%(' . s:name . s:gap . '\)\={~'
  " A bare word like Spec before { can itself be a waveform character list.
  " Accept an unnamed header only after two or more hidden closing braces.
  let s:namedHeader = ' end=~^\ze\s*\%(' . s:headers . '\|WaveformTable\)\>'
        \ . s:gap . s:name . s:gap . '{~'
  let s:waveClose = s:hiddenBrace . '\%(\s*}\)\{1,4}' . s:padding . '\%(//.*\)\=\n\)\@<=~'
  let s:waveEnd = s:namedHeader
        \ . ' end=~\%#=1^\%(\s*\%(' . s:headers . '\)\>' . s:gap . '{\*\@!\)\@='
        \ . s:waveClose
  " Two braces close the event list and its pin. Keep Waveforms for the next pin.
  let s:mapEnd = s:namedHeader . ' end=~\%#=1^\%(\s*["''A-Za-z_]\)\@=' . s:waveClose
  " Waveforms can follow the last visible closing brace on the same line.
  let s:subwaveEnd = s:waveEnd . ' end=~\ze\<Waveforms\>' . s:gap . '{\*\@!~'
  unlet s:namedHeader s:waveClose
  " A new group assignment or pin direction can also end an attribute list.
  let s:nextDeclaration = ' end=~\%#=1^\ze\s*' . s:entry . '\%(==\@!\|' . s:direction . '[;{]\)~'
endif
" Skip closed names and comments before looking for a brace or apostrophe.
let s:part = '\%([^''"/{}]*\)\@>'
let s:literal = '"[^"]*"\|' . s:comment
let s:terms = s:part . s:RepeatBatches('\%(' . s:literal . '\)' . s:part)
" A time expression also admits division. Stop at a line comment or
" unfinished name so a later apostrophe there cannot end the expression.
let s:timeTerms = s:part . s:RepeatBatches('\%(' . s:literal . '\|/[*/]\@!\)' . s:part)
let s:inlineNote = '\%({\*.\{-}\*}\)\@>'
let s:signals = '''' . s:terms . '''\s*'
" Only Termination needs quoted signal expressions. Consume one complete
" string, comment, annotation or nested block before trying another brace.
let s:inner = s:part . s:RepeatBatches('\%(' . s:signals . '\|' . s:literal . '\)' . s:part)
let s:patPrefix = s:part . '\%(\%(' . s:literal . '\|' . s:inlineNote . '\|{\*\@!'
let s:patSuffix = '}\)' . s:part . '\)\{0,32}'
let s:patBody = s:patPrefix . s:inner . s:patSuffix
let s:patEnd = ''
let s:entryEnd = ''
if &l:synmaxcol
  " The list and its first entry may open on the same line (clause 17).
  let s:patOpen = 'PatList\>' . s:padding . '{'
  " Skip earlier flat entries. An annotation can precede a Termination
  " block whose opening brace belongs to the current entry.
  let s:patEntry = s:patPrefix . s:terms . s:patSuffix . '\%(\<Termination\>' . s:padding . '\)\@<!{\*\@!'
  let s:patClose = '\%>' . &l:synmaxcol . 'c}' . s:padding . '\%(//.*\)\=\n\)\@<=~'
  let s:prior = ' end=~\%#=1^\%(^\%(' . s:padding . '\)\@>'
  let s:override = '\%(SignalGroups\|MacroDefs\|Procedures\|ScanStructures'
        \ . '\|Start\|Stop\|Termination\|Include\)\>'
  " Termination { ... } } closes an override and its entry, leaving the list open.
  let s:patEnd = s:prior . s:patOpen . s:patBody . s:patClose
        \ . s:prior . '\%(' . s:patOpen . '\|\%(PatList\>\|' . s:override . '\)\@!\)'
        \ . s:patEntry . s:patBody . '}' . s:padding . s:patClose
  let s:entryEnd = s:prior . '\%(\%(' . s:patOpen . '\|\%(Ann\|ANN\)\>\)' . s:patEntry . '\|' . s:override
        \ . '\|Ann\>\|ANN\>\%(' . s:padding . '{\*\)\@=\)' . s:patBody . s:patClose
  " A hidden second brace closes the entry after its Termination list.
  let s:entryEnd .= s:prior . '}' . s:padding . s:patClose
  unlet s:prior s:patOpen s:patEntry s:patClose
endif
" Complete expressions can contain a comment on either side of division.
" Check remaining divisions in one pass to bound the stack.
let s:fragment = '\%([^''"{/]*\%(' . s:protected . '\|/[*/]\@!\)\@>\)\='
let s:expression = '''' . s:fragment . s:fragment . '\%([^'']*/[*/]\)\@![^''"{]*''\s*'
unlet s:fragment
" IEEE clock fields and the FreeRunning extension both fit in five statements.
let s:clockItem = '\h\w*\>\s*\%(' . s:expression . '\|\h\w*\s*\)\=;'
let s:fields = '{\s*\%(' . s:clockItem . '\s*\)\{1,5}}'
let s:clock = '{\s*FreeRunningClock\s*' . s:fields . '\s*}'
" Flat attributes may contain comments with apparent closing braces.
let s:words = '\%([A-Za-z0-9_; \t]*\)\@>'
let s:attributes = '{' . s:words . s:RepeatBatches(s:comment . s:words) . '}'
unlet s:words
syntax cluster stilDeclarationTokens contains=stilName,stilString,stilNumber,stilOperator,stilDelimiter,stilType,@stilTrivia
let s:declarationsEnd = ' end=/}/' . s:declarationEnd . s:semiEnd . s:patEnd
      \ . ' contains=@stilDeclarationTokens,stilAttributes,stilDeclarationRows'
execute 'syntax region stilDeclarations contained transparent matchgroup=stilDelimiter start=/{/' . s:declarationsEnd
let s:line = '\%(' . s:comment . '\|' . s:entry . '\%(;\|' . s:direction
      \ . '\%(;\|' . s:attributes . '\|' . s:clock . '\)\|' . s:comments . '{\*\@!' . s:patBody . '}\)\s*\)\{1,32}'
call s:BatchRows('stilDeclaration', s:line, '@stilDeclarationTokens,stilAttributes')
unlet s:line s:patEnd s:patBody s:inner s:patPrefix s:patSuffix
" A split domain name or comment can hide the reference terminator.
" A reserved statement can follow a comment anywhere on the next line.
let s:exprEnd = ''
let s:execEnd = s:listEnd
let s:burstEnd = s:listEnd
if &l:synmaxcol
  let s:commonEnd = '\|Ann\>\|Include\>\|ANN\>' . s:gap . '{\*\)~'
  let s:execEnd .= ' end=~\ze\<\%(\%(Category\|Selector\|Timing\|PatternBurst\)\>' . s:commonEnd
  let s:burstEnd .= ' end=~\ze\<\%(\%(SignalGroups\|MacroDefs\|Procedures'
        \ . '\|ScanStructures\|Start\|Stop\|Termination\|PatList\)\>' . s:commonEnd
  " A Period call can hide its closing apostrophe before the next table field.
  let s:exprEnd = ' end=~\%#=1\ze\%(^' . s:padding . '\)\=\<\%('
        \ . '\%(InheritWaveformTable\|SubWaveforms\|Waveforms\)\>' . s:commonEnd
  unlet s:commonEnd
endif
let s:groupsTail = ' matchgroup=NONE end=/[;}]/' . s:burstEnd . s:declarationEnd . s:semiEnd
      \ . ' contains=stilName,stilString,stilDelimiter,stilGroupBody,@stilTrivia'
execute 'syntax region stilGroups transparent matchgroup=stilBlock start=/\<SignalGroups\>/' . s:groupsTail
syntax cluster stilGroupTokens contains=@stilNames,stilOperator,stilExpression,stilAttributes
let s:groupBodyEnd = ' end=/\ze}/' . s:declarationEnd . s:semiEnd
      \ . ' contains=@stilGroupTokens,stilGroupValue,stilGroupRows'
execute 'syntax region stilGroupBody contained transparent matchgroup=stilDelimiter start=/{/' . s:groupBodyEnd
" Clause 15. A signal expression can quote every bus bit individually.
let s:value = '\%(' . s:entry . '\|' . s:signals . '\)'
let s:afterClock = 'Termination\|DefaultState\|Base\|Alignment\|ScanIn\|ScanOut\|DataBitCount'
let s:attributeStart = ''
if &l:synmaxcol
  " A pin direction or group value can start on its own line. Require
  " a hidden opener with only simple fields or comments after it.
  " Do not reuse a list opener as its first attribute block. Skip
  " semicolons inside earlier quoted names and comments.
  let s:plain = '\%([^";/{}]*\)\@>'
  let s:earlier = s:plain . s:RepeatBatches('\%(' . s:literal . '\)' . s:plain)
  " An isolated name and brace could be a group domain or an attribute
  " opener. Require a field after comments and short annotations.
  " Expand two optional lines to fit Vim's counted-group limit. Stop
  " at the first closer. Longer spans retain the attribute fallback.
  let s:wrap = '\%(\%(\%(.*\*CLOSE\)\@!.*\n\)\=\)\@>'
  let s:skip = '\%(\%(\s*\)\@>\%(/\*' . repeat(substitute(s:wrap, 'CLOSE', '/', ''), 2)
        \ . '.\{-}\*/\|\%(//.*\)\=\n\|A\%(nn\|NN\)\s*{\*'
        \ . repeat(substitute(s:wrap, 'CLOSE', '}', ''), 2) . '.\{-}\*}\)\)\@>'
  let s:skip = '\%(\%(' . s:skip . '\)\{0,16}\)\@>\s*'
  " FreeRunning can name a pin, group or pattern. Only a following
  " block confirms the property, even across comments and line breaks.
  let s:field = s:skip . '\%(' . s:override . '\|\%(' . s:afterClock . '\)\>'
        \ . '\%(\s*\%([.=]\|' . s:direction . '\)\)\@!\|FreeRunning\%(Clock\)\=\>'
        \ . s:skip . '{\*\@!\%(\s*' . s:override . '\)\@!'
        \ . '\|ScanClock\>\s*\%(' . s:comment . '\)\=\%(\%(//.*\)\=\n\s*\)\=;'
        \ . '\|/\*\|A\%(nn\|NN\)\s*{\*\)'
  " Check the previous header before inferring a field from its spelling.
  let s:header = '\%(^[^/]*\<\%(Signals\|SignalGroups\|PatList\)\>\s*\%(//.*\)\=\n\)\@<='
  let s:attributeStart = ' start=~\%#=1^\%(^\%(.*{\%>' . &l:synmaxcol . 'c\)\@='
        \ . '\%(' . s:header . '\|\%(^' . s:header . '\s*\%(' . s:comment
        \ . '\|//.*\)\=\n\)\@<=\)\@!\%(\s*\)\@>'
        \ . '\%(' . s:RepeatBatches('\%(' . s:comment . '\|' . s:earlier . ';\s*\)\@>')
        \ . '\%(\%(Signals\|PatList\|SignalGroups\)\>\|\%(' . s:destination
        \ . '\)\={.*\n\%(' . s:field . '\)\@!\)\)\@!' . s:terms . '\%(' . s:signals . s:comments
        \ . '\)\=\%>' . &l:synmaxcol . 'c{\s*'
        \ . s:RepeatBatches('\%(' . s:comment . '\|[A-Za-z0-9_ \t]*;\s*\)\@>') . '\%(//.*\)\=\n\)\@<=~'
  " A closing brace at column one wins against an empty attribute
  " start there. Start in the gap after a pin, group or pattern entry.
  let s:attributeStart .= ' start=~\%#=1^\%(\%(.*{\%>' . &l:synmaxcol . 'c\)\@='
        \ . '\%(^\%(\s*\)\@>\%(\%(Signals\|SignalGroups\|PatList\)\>\)\@!' . s:entry
        \ . '\%(' . s:direction . '\|=\s*' . s:value . '\)\=\n\)\@<='
        \ . s:padding . '\%>' . &l:synmaxcol . 'c{[^{}]*\n' . s:skip . '}\)\@=.~rs=s'
  unlet s:plain s:earlier s:field s:skip s:wrap s:override s:header
endif
let s:clock = '{\s*FreeRunning\s*' . s:fields . '\s*}'
let s:line = '\%(' . s:rowName . '=\s*' . s:value . '\%(;\|' . s:attributes . '\|' . s:clock . '\)\s*\)\{1,32}'
call s:BatchRows('stilGroup', s:line, '@stilGroupTokens')
unlet s:literal s:part s:terms s:value s:line s:clock s:attributes
" FreeRunningClock can introduce another block inside signal attributes.
let s:attributeEnd = ' end=/}/' . s:declarationEnd . s:nextDeclaration . s:entryEnd . ' contains=TOP'
execute 'syntax region stilAttributes contained transparent start=/{/' . s:attributeStart
      \ . s:attributeEnd . ' containedin=stilAttributes'
unlet s:attributeStart s:entryEnd
" The backtracking engine also needs a bound for runs of adjacent comments.
let s:gapToken = '\%(//.*\n\|/\*\_.\{-}\*/\)\_s*'
let s:boundedGap = '\_s*' . s:RepeatBatches(s:gapToken)
let s:fieldEnd = s:braceEnd
if &l:synmaxcol
  " A trailing comment or annotation can span the hidden terminator's
  " line. Resume at the next attribute or pin, never at an Ann opener.
  let s:fieldEnd .= ' end=~\%#=1\%(^\|\%(\*[/}]\)\@2<=\)\ze\s*\%(' . s:entry . '{\*\@!'
        \ . '\|\%(' . s:afterClock . '\)\>\)~'
endif
if get(g:, 'stil_version', 2023) !=# '1999'
  " ScanClock can name a Timing operand. Only the attribute ends in ';'.
  let s:clockEnd = &l:synmaxcol ? ' end=~^\ze\s*\%(' . s:afterClock . '\|WaveformTable\)\>~'
        \ . ' end=~^\ze\s*ScanClock\>' . s:gap . ';~' : ''
  " A hidden field terminator must not close the enclosing Timing list too.
  let s:opener = ''
  let s:inner = ''
  if &l:synmaxcol
    " Period distinguishes a hidden field opener from the outer list.
    let s:open = ' start=~\%#=1\s\@1<!\ze' . s:padding . '\%>' . &l:synmaxcol . 'c{'
    let s:opener = s:open . '~'
    let s:inner = s:open . '\%(' . s:padding . s:entry . '{\)\=' . s:boundedGap
          \ . s:RepeatBatches('\%(Ann\|ANN\)\>' . s:boundedGap . '{\*\_.\{-}\*}' . s:boundedGap) . 'Period\>~'
    unlet s:open
  endif
  let s:clock = ' matchgroup=stilDelimiter start=/{/ end=/}/'
        \ . s:declarationEnd . s:nextDeclaration . s:clockEnd
  syntax cluster stilClockTokens contains=@stilNames,stilExpression,stilUnit,stilOperator,stilClockField
  syntax cluster stilClockPins contains=@stilClockTokens,stilClockFields,stilClockRow
  execute 'syntax region stilClockList contained transparent' . s:opener . s:clock
        \ . ' contains=@stilClockPins,stilClockPinRows'
  execute 'syntax region stilClockFields contained transparent' . s:inner . s:clock . s:fieldEnd
        \ . ' contains=@stilClockTokens'
  unlet s:clock s:clockEnd s:opener s:inner
endif
unlet s:nextDeclaration s:semiEnd
" TestMAX accepts both one mapping per statement and a table of mappings.
syntax region stilMap contained transparent containedin=stilAttributes matchgroup=stilProperty
      \ start=/\<WFCMap\>/ matchgroup=NONE end=/[;}]/ contains=stilMapTable,stilWaveformChar,stilOperator,stilDelimiter,@stilTrivia
syntax region stilMapTable contained transparent start=/{/ end=/\ze}/
      \ contains=stilWaveformChar,stilOperator,stilDelimiter,@stilTrivia
syntax match stilProperty contained containedin=stilAttributes /\<FreeRunning\>/
      \ nextgroup=stilFreeRunning,stilFreeRunningSpan skipnl skipempty
execute 'syntax region stilFreeRunning contained transparent start=~\ze\%(\s\|/[*/]\|{\)~ end=/}/' . s:fieldEnd
      \ . ' contains=stilExpression,stilNumber,stilUnit,@stilTrivia'
unlet s:fieldEnd s:afterClock
syntax keyword stilProperty contained containedin=stilFreeRunning Period LeadingEdge TrailingEdge
syntax keyword stilProperty contained containedin=stilFreeRunning OffState nextgroup=@stilEvent skipwhite skipnl skipempty

" Both names introduce blocks or select an existing definition (clause 22).
for s:block in ['ScanChain', 'WaveformTable']
  execute 'syntax match stilBlock #\<' . s:block . '\># nextgroup=@stilReference skipwhite skipnl skipempty'
  execute 'syntax match stilStatement #\<' . s:block . '\>\ze' . s:gap . s:name . s:gap . ';#'
        \ . ' nextgroup=@stilReference skipwhite skipnl skipempty'
endfor
unlet s:block
" IEEE cell names end at a semicolon. Tessent groups records inside braces.
" Keep label and time-expression searches out of long lists of quoted names.
syntax cluster stilNames contains=stilString,stilName,stilNumber,stilDelimiter,@stilTrivia
" Clause 19 permits either category or variable first. Vendor verbs such
" as Fixed can be ordinary names at either level and in a Selector.
let s:between = '\%(\s*\)\@>' . s:RepeatBatches('\%(' . s:comment . '\|A\%(nn\|NN\)\s*' . s:inlineNote . '\s*\)')
let s:choice = '\<\%(Min\|Typ\|Max\|Meas\)\>'
let s:specStart = ''
let s:specHead = ''
let s:specEnd = s:declarationEnd
if &l:synmaxcol
  " Enter at the first space before a hidden brace. If even the end of
  " the name was hidden, recover on the first body line instead.
  let s:prefix = '~\%#=1^\%(^\%(.*\%>' . (&l:synmaxcol - 1) . 'c\S\s*{\*\@!\)\@=' . s:padding
        \ . '\%(\%(Spec\|Category\|Variable\)\>\s*\%(' . s:rowSegment . '\s*\)\=\%<'
        \ . (&l:synmaxcol + 1) . 'c{\s*\)\{0,2}'
        \ . '\%(\%(Spec\|Selector\|Category\|Variable\)\>' . s:padding . '\)\=\%(' . s:destination . '\)\='
  let s:section = '\%(\%(Category\|Variable\)\>\s*\)\=' . s:rowSegment . '\s*{\*\@!\s*'
  let s:tail = '\%(//.*\)\=\n\)\@<=~'
  " Recover stacked openers together, never both in the gap and on the next line.
  let s:gapOpen = '~\%#=1\s\@1<!\ze\s*\%>' . &l:synmaxcol . 'c{\*\@!'
        \ . '\%(' . s:between . s:section . '\)\@!~'
  let s:prefix .= '\%>' . &l:synmaxcol . 'c{' . s:between
  let s:open = s:prefix
        \ . '\%(' . s:section . '\)\{0,2}'
        \ . s:RepeatBatches(s:rowName . s:choice . '\s*;\s*') . s:tail
  let s:specHead = ' end=' . s:gapOpen . ' end=' . s:open
  let s:specStart = ' start=' . s:gapOpen . ' start=' . s:open
  unlet s:gapOpen s:open
  " These declarations can follow any number of hidden closing braces.
  " A split IfNeed operand belongs to the enclosing Spec or Selector.
  " An IfNeed example in a comment must not hide a user statement.
  let s:notOperand = '\%(\%(^\%(.*\<Include\>\)\@=.*\<IfNeed\>' . s:padding
        \ . '\%(\%(//.*\)\=\n\|/\*.*\n\%(.\{-}\*/\)\@>\)\)\@<='
        \ . '\s*\%(' . s:includeTypes . '\)\s*;\)\@!'
  let s:specEnd .= ' end=~\%#=1\ze\<\%(UserKeywords\|UserFunctions\)\>\%(' . s:boundedGap . ';\)\@!~'
  " A hidden } may close just a limit or a category. Keep the next
  " section and split Selector choices inside the specification.
  let s:next = '\ze\s*\%(\%(Category\|Variable\)\>\|' . s:choice . '\)\@!'
        \ . '\h\w*\>\s*\%(;\|' . s:rowName . '{\*\@!\)~'
  let s:specEnd .= ' end=~\%#=1^' . s:notOperand . s:next
        \ . ' end=~\%#=1\*[/}]\zs' . s:notOperand . s:next . 'lc=2'
  unlet s:next s:notOperand
endif
let s:specTail = ' matchgroup=NONE end=/;/ end=/\ze{/' . s:specHead . s:execEnd . s:declarationEnd
      \ . ' contains=@stilNames nextgroup=stilSpecBody'
execute 'syntax region stilSpec transparent matchgroup=stilBlock start=/\<\%(Spec\|Selector\)\>/' . s:specTail
syntax cluster stilSpecTokens contains=@stilNames,stilOperator,stilExpression
syntax keyword stilBlock Category containedin=@stilSpecContexts nextgroup=@stilReference skipwhite skipnl skipempty
syntax keyword stilProperty Variable containedin=@stilSpecContexts
let s:value = '''' . s:timeTerms . '''\s*;'
let s:limit = '\%(Min\|Typ\|Max\)\>\s*' . s:value
let s:limits = '{\s*\%(' . s:limit . '\s*\)\{1,3}}'
let s:line = '\%(' . s:rowName . '\%(=\s*' . s:value . '\|' . s:limits
      \ . '\|' . s:choice . '\s*;\)' . s:padding . '\)\{1,32}'
" Match one complete wrapped block or up to 32 inline entries per row.
" Display its braces without opening a region that can outlive the row.
let s:break = '\s*\%(\n\s*\)\='
let s:wrapped = s:rowName . '{' . s:break . '\%(' . s:limit . s:break . '\)\{1,3}}\s*'
call s:BatchRows('stilSpec', '\%(' . s:line . '\|' . s:wrapped . '\)', '@stilSpecTokens,stilRoutineBrace')
unlet s:line s:limits s:limit s:value s:break s:wrapped s:choice
" Give the hidden opener priority over a batch on the first body line.
let s:body = 'syntax region stilSpecBody contained transparent'
let s:end = ' end=/}/' . s:specEnd . ' contains=@stilSpecTokens,stilSpecRows,stilSpecBody'
execute s:body . s:specStart . ' matchgroup=stilDelimiter start=/{/' . s:end
if &l:synmaxcol
  " Each extra opener needs its own region at the first visible column.
  for s:depth in [1, 2]
    execute s:body . ' start=' . s:prefix . '\%(' . s:section . '\)\{' . s:depth . ',2}'
          \ . s:tail . ' matchgroup=stilDelimiter' . s:end
  endfor
  unlet s:depth s:prefix s:section s:tail
endif
unlet s:body s:end
unlet s:execEnd s:specHead s:specStart s:specEnd
" A procedure or macro name may be spelled like any vendor statement.
let s:routinesEnd = s:declarationEnd
if &l:synmaxcol
  " A routine name requires a body. A bare statement after a hidden
  " closing brace belongs outside the list and its domain header.
  let s:routinesEnd .= ' end=~\%#=1^\%(\s*\h\w*\s*;\)\@=' . s:hiddenBrace
        \ . s:padding . '\%(//.*\)\=\n\)\@<=~'
endif
let s:routinesTail = ' matchgroup=NONE end=/[;}]/' . s:burstEnd . s:routinesEnd
      \ . ' contains=@stilNames,stilRoutineList'
execute 'syntax region stilRoutines transparent matchgroup=stilBlock start=/\<Procedures\>/ start=/\<MacroDefs\>/' . s:routinesTail
" A long domain or routine name can hide the brace. Start at the next
" line so the header keeps its name, string and comment groups.
let s:listStart = ''
let s:bodyEnd = ' matchgroup=stilDelimiter end=/}/' . s:declarationEnd
let s:nestedEnd = s:bodyEnd
let s:shift = get(g:, 'stil_version', 2023) ==# '1999' ? 'Shift' : 'Shift\%(Multiple\)\='
let s:patternOpener = '\%([VCW]\|Vector\|Condition\|WaveformTable\|Call\|Macro\|Shift\|ShiftMultiple'
      \ . '\|Loop\|MatchLoop\|Goto\|Stop\|BreakPoint\)\>'
if &l:synmaxcol
  let s:opening = '\%>' . &l:synmaxcol . 'c{' . s:padding . '\%(//.*\)\='
  let s:listStart = ' start=~\%#=1^\%(^' . s:padding . '\%(\%(Procedures\|MacroDefs\)\>'
        \ . s:padding . '\)\=\%(' . s:destination . '\)\=' . s:opening . '\n\)\@<=~'
  " Check the preceding opener too. Three hidden braces after a vector
  " can close two loops without ending the routine.
  let s:close = '\s*}' . s:padding . '\%(//.*\)\=\n\)\@<=~'
  let s:nestedEnd .= ' end=~\%#=1^' . s:hiddenBrace . '\s*}' . s:close
  " At column one the Shift keyword wins over a complete scan row.
  let s:inlineShift = '\%(\s*' . s:shift . '\s*{\)\@='
  let s:nestedEnd .= ' end=~\%#=1^' . s:HiddenTerminator('}', s:inlineShift) . s:close
  let s:prior = '\s*{\s*\%(//.*\)\=\n\)\@<='
  let s:scanHead = '\%(^\s*' . s:shift . s:prior
  let s:outerHead = '\%(^\s*\%(' . s:patternOpener . '\)\@!' . s:rowName . s:prior
        \ . '\%(\s*\%([VC]\|Vector\|Condition\)\s*{\)\@='
  let s:bodyEnd .= ' end=~\%#=1^' . s:HiddenTerminator('}', s:scanHead) . '\s*}' . s:close
        \ . ' end=~\%#=1^' . s:HiddenTerminator('}', s:outerHead) . s:close
  execute 'syntax match stilRoutineHead contained transparent ~\%#=1^' . s:padding
        \ . '\%(\.\s*\)\=' . s:destination . s:opening
        \ . '$~ contains=@stilNames nextgroup=stilRoutineTail skipnl'
  execute 'syntax region stilRoutineTail contained transparent start=/^/' . s:bodyEnd . ' contains=TOP'
  unlet s:opening s:close s:prior s:scanHead s:outerHead s:inlineShift
endif
execute 'syntax region stilRoutineList contained transparent' . s:listStart
      \ . ' matchgroup=stilDelimiter start=/{/ end=/\ze}/' . s:routinesEnd
      \ . ' contains=@stilNames,stilRoutineHead,stilRoutineBody,stilRoutineRows,stilRoutineSpan'
syntax cluster stilRoutineScopes contains=stilRoutineBody,stilRoutineTail,stilRoutineNested
execute 'syntax region stilRoutineBody contained transparent matchgroup=stilDelimiter start=/{/'
      \ . s:bodyEnd . ' contains=TOP'
execute 'syntax region stilRoutineNested contained transparent matchgroup=stilDelimiter start=/{/'
      \ . s:nestedEnd . ' contains=TOP containedin=@stilRoutineScopes,stilScanFields'
unlet s:burstEnd s:routinesEnd s:declarationEnd s:listStart s:bodyEnd s:nestedEnd
" A name or comment can span lines and hide the terminator. Clause 20
" fields and the next top-level declaration are reserved in both editions.
" Ann and Include are legal inside braced cell lists.
let s:user = 'User\%(Keywords\|Functions\)\>'
let s:scanField = 'Scan\%(Length\|OutLength\|Cells\|In\|Out\|MasterClock\|SlaveClock\|Inversion\|Chain\)\>'
let s:field = s:scanField
let s:scanEnd = s:listEnd
let s:recordEnd = s:braceEnd
if &l:synmaxcol
  let s:recordEnd .= ' end=~\ze\<' . s:field . '~'
  let s:field .= '\|\%(' . s:headers . '\)\>\|' . s:user
  let s:scanEnd .= ' end=~\ze\<\%(' . s:field . '\|Ann\>\|Include\>\|ANN\>' . s:gap . '{\*\)~'
endif
let s:scanStart = ''
let s:recordStart = ''
let s:items = '\%([][.!A-Za-z0-9_ \t-]\+\|"[^"]*"\|' . s:comment . '\)\@>'
if &l:synmaxcol
  " A long statement can hide the next scan keyword and its first
  " operands. Skip complete names, annotations and comments on that line.
  let s:chunk = '\%([^"{/S]*\)\@>'
  let s:fieldStart = '\%(\<Scan\%(Cells\|MasterClock\|SlaveClock\)\>'
        \ . '\|\<Scan\%(In\|Out\)\>' . s:padding . '\%>' . &l:synmaxcol . 'c\)'
  let s:lists = '\%(Cells\|MasterClock\|SlaveClock\)'
  let s:operands = '\%(In\|Out\|' . s:lists . '\)\>' . s:RepeatBatches(s:items)
  let s:recordItem = '\%(' . s:items . '\|' . s:inlineNote . '\)'
  let s:records = s:RepeatBatches(s:recordItem . ';\=')
  " Pass earlier complete fields. Only the unfinished one selects the list.
  let s:part = '\%(' . s:protected . '\|/[*/]\@!\|' . s:fieldStart . '\@!S'
        \ . '\|ScanCells\>' . s:between . '{\*\@!' . s:records . '}'
        \ . '\|Scan' . s:operands . ';\)'
  " Check just the previous newline before reading the statement prefix.
  let s:longRow = '\%(\%(\%>' . &l:synmaxcol . 'c\n\)\@1<=\)\@='
  let s:prefix = '\%(^' . s:chunk . s:RepeatBatches(s:part . s:chunk)
  " Avoid parsing the prefix of unrelated long lines. Scan must appear
  " on the preceding line before any of these lists can resume.
  let s:prefix = '\%(\%(Scan.*\n\)\@<=\)\@=' . s:prefix
  let s:lead = ' start=~\%#=1^' . s:longRow . s:prefix . '\<Scan'
  let s:scanPrefix = s:prefix . '\%>' . &l:synmaxcol . 'c\<Scan'
  let s:scanQuote = s:prefix . '\<Scan'
  unlet s:prefix
  " Consume one character so a hidden semicolon from the preceding
  " statement cannot also end this region at column one.
  let s:tail = '\%(//.*\|"[^"]*\)\=\n\)\@<=\_[^;}]~'
  let s:scanStart = s:lead . s:operands . s:tail
  let s:cells = 'Cells\>' . s:between
  let s:braced = s:cells . '{\*\@!' . s:records
  " A hidden comment can separate ordinary names, precede a braced
  " Tessent list, or begin inside one. Remember which terminator to use.
  let s:scanQuote .= '\%(' . s:braced . '\|' . s:operands . '\)'
  let s:commentTargets = [[s:scanPrefix . s:operands, 'stilScanResume,stilScanBrace'],
        \ [s:scanPrefix . s:braced, 'stilRecordResume']]
  let s:recordStart = s:lead . '\%(' . s:braced . '\|' . s:cells
        \ . '\%(\%(\%(//.*\)\=\n' . s:between . '\)\{1,16}{\*\@!\)\@=\)' . s:tail
  let s:commentLine = '\%(.*\*/\)\@!'
  " Remember whether an annotation interrupted a list or a braced
  " record. ScanIn and ScanOut take a single pin, not a list.
  let s:hasNote = s:longRow . '\%(\%({\*.*\n\)\@<=\)\@='
  let s:openNote = '{\*\%(.*\*}\)\@!.*\n\)\@<='
  " A complete annotation may precede the split one on the same row.
  let s:lists .= '\>' . s:RepeatBatches(s:recordItem)
  let s:noteTargets = [[s:hasNote . s:scanPrefix . s:lists . s:openNote, 'stilScanResume,stilScanBrace'],
        \ [s:hasNote . s:scanPrefix . s:braced . s:openNote, 'stilRecordResume']]
  unlet s:scanPrefix s:lists s:recordItem
  " A wrapped comment can outlive the preceding-line check. Start
  " in the visible gap and let the comment region span the rest.
  let s:userGap = ' start=~\%#=1\%' . &l:synmaxcol . 'c\s\+' . s:user
        \ . s:RepeatBatches(s:items) . '\ze/\*' . s:commentLine . '~'
  unlet s:fieldStart s:chunk s:part s:lead s:tail s:records s:operands
  unlet s:cells s:braced s:commentLine
endif
let s:listEnds = ' matchgroup=NONE end=/;/ end=/\ze}/' . s:scanEnd
if &l:synmaxcol
  " A wrapped name may have only its closing quote on this row.
  " A semicolon followed by // and an unmatched quote may itself be
  " inside a complete quoted name. Require paired quotes in that tail.
  " A closing quote in a complete list may precede a real // comment.
  let s:listEnds .= ' end=~\%#=1^\%(^' . s:HiddenTerminator('/', '\%(.*//\)\@=', 0) . '/\)\@!'
        \ . '\%([^"]*/[*/]\)\@![^"]*"' . s:RepeatBatches(s:items)
        \ . '\%>' . &l:synmaxcol . 'c;' . s:padding
        \ . '\%(//[^"]*' . s:RepeatBatches('"[^"]*"[^"]*') . '\)\=\n\)\@<=~'
endif
let s:listEnds .= ' contains=stilScanNameRows,stilInheritQuote,@stilNames'
execute 'syntax region stilNameList transparent matchgroup=stilInclude start=/\<' . s:user . '/'
      \ . ' matchgroup=stilProperty start=/\<Scan\%(Master\|Slave\)Clock\>/' . s:listEnds
let s:notes = '\%(A\%(nn\|NN\)\>' . s:gap . '{\*\%(\_[^*]\|\*\+\_[^*}]\)*\*\+}' . s:gap . '\)*'
" Batch complete list lines. A braced list can contain many terminated
" records, but a semicolon ends an IEEE list. Keep the sync rule stricter.
let s:record = '\%(!\s*\)\="[^"]*"\s*\%(\%("[^"]*"\|\h\w*\)\s*\)\=;'
" Leave a possible statement or leading comment to the enclosing region.
let s:names = '\%(' . s:field . '\|Ann\>\|ANN\>\|Include\>\|/\*\)\@!\%(' . s:items . '\)\{1,32}'
" A record may wrap between the cell and its type. Each quote or
" comment must still close on the same line to batch it safely.
let s:cellRow = '\%(' . s:record . '\|' . s:names . '\%(;\|$\)\)\s*'
call s:BatchRows('stilScanName', s:names, '@stilNames,stilOperator')
call s:BatchRows('stilScanRecord', '\%(\%(' . s:cellRow . '\)\@>\)\{1,32}', '@stilNames,stilOperator')
" Clauses 11 and 12 allow successive declarations. Replay up to 16
" complete lines, leaving split names and comments to stilNameList.
let s:decl = '\<' . s:user . s:RepeatBatches(s:items) . ';'
execute 'syntax match stilUserDecl transparent keepend ~\%#=1' . s:decl
      \ . '\%(\s*\%(//.*\)\=\n\s*' . s:decl . '\)\{0,15}~ contains=stilUserFields'
syntax match stilUserFields contained display transparent keepend /\%#=1.\+$/ contains=stilInclude,@stilNames,stilOperator
unlet s:decl s:cellRow s:names s:field

" A jump may resume at a vector in an earlier procedure, losing the list
" opener. A pattern statement inside the next block identifies a routine.
let s:extension = s:gap . '{\%(' . s:gap . s:notes . s:patternOpener . '\)\@!'
let s:domain = '\%(' . s:gap . s:name . '\)\=' . s:extension
" TestMAX conditional UserKeywords. Only recognize block introductions.
for s:block in ['ScanChainPartition', 'BistStructures', 'SeqCompressorStructures', 'SerializerStructures']
  execute 'syntax match stilBlock #\<' . s:block . '\>\ze' . s:domain . '#'
        \ . ' nextgroup=@stilReference skipwhite skipnl skipempty'
endfor
unlet s:block
execute 'syntax region stilScanGroups transparent matchgroup=stilBlock start=#\<ScanChainGroups\>\ze'
      \ . s:domain . '# matchgroup=NONE end=#\ze{# contains=@stilNames nextgroup=stilChainList'
syntax region stilChainList contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=stilChainList,@stilNames
execute 'syntax match stilProperty #\<InheritScanStructures\>\ze' . s:gap . s:name . s:gap . ';#'
      \ . ' nextgroup=@stilReference skipwhite skipnl skipempty'
" Require an operator before another pin. Semi-ATE can start ScanLength
" directly after the last operand without a semicolon.
execute 'syntax match stilProperty #\<ScanEnable\>\ze' . s:gap . '["A-Za-z_(~]#'
      \ . ' nextgroup=@stilEnable skipwhite skipnl skipempty'
let s:boundedName = s:QualifiedName(s:segment, s:boundedGap)
let s:operand = s:RepeatBatches('[(~]' . s:boundedGap) . s:segment
" A dot continues a name, a bracket or range introduces an index, and
" a logical operator starts another operand. Closing tokens stand alone.
let s:continuation = s:boundedGap . '\%([])]\|[.[&~|^]\+' . s:boundedGap
      \ . '\%(' . s:operand . '\|-\=\d\+\)\)'
execute 'syntax match stilEnable contained transparent !\%#=1' . s:operand
      \ . s:RepeatBatches(s:continuation) . '! contains=@stilNames,stilOperator'
unlet s:operand s:continuation
syntax match stilOperator contained display /[&~|^]/
execute 'syntax region stilActive transparent matchgroup=stilStatement start=#\<ActiveScanChains\>\ze'
      \ . s:gap . '["A-Za-z_;]# matchgroup=NONE end=#;# end=#\ze}# contains=@stilNames'
execute 'syntax match stilStatement #\<DontSimulate\>\ze' . s:gap . 'ATPGDRC\>#'
      \ . ' nextgroup=@stilSimOption skipwhite skipnl skipempty'
syntax match stilSimOption transparent contained /\<ATPGDRC\>/ contains=stilConstant
syntax keyword stilConstant contained ATPGDRC

execute 'syntax match stilBlock #\<PatSet\>\ze' . s:extension . '# nextgroup=@stilDeclarations skipwhite skipnl skipempty'
execute 'syntax match stilBlock #\<ParallelPatList\>\ze' . s:gap . '\%(SyncStart\|Independent\|LockStep\)\>#'
      \ . ' nextgroup=@stilParallelMode skipwhite skipnl skipempty'
syntax match stilParallelMode contained transparent /\<\%(SyncStart\|Independent\|LockStep\)\>/
      \ contains=stilConstant nextgroup=@stilDeclarations skipwhite skipnl skipempty
syntax keyword stilConstant contained SyncStart Independent LockStep
execute 'syntax match stilStatement contained containedin=stilAttributes #\<Extend\>\ze' . s:gap . ';#'
" Pattern conditions use the same expression syntax as list entries.
execute 'syntax match stilStatement #\<\%(If\|While\)\>\ze' . s:gap . '(#'
      \ . ' nextgroup=@stilFormula skipwhite skipnl skipempty'
execute 'syntax match stilStatement #\<Else\>\ze' . s:gap . '{#'
execute 'syntax match stilStatement #\<X\>\ze' . s:gap . '\%(' . s:name . '\|\d\+\|' . s:groupedInteger
      \ . '\)' . s:gap . ';# nextgroup=@stilCount skipwhite skipnl skipempty'
unlet s:groupedInteger
execute 'syntax region stilInterleave transparent matchgroup=stilStatement start=#\<AllowInterleave\>\ze'
      \ . s:gap . '["''A-Za-z_]# matchgroup=NONE end=#;# end=#\ze}#'
      \ . ' contains=@stilNames,stilExpression,stilOperator'

" IEEE 1450.1 section 9.1. InitialValue takes an expression for integers
" and vector data for signals. Both forms allow a bare declaration.
execute 'syntax match stilBlock #\<Variables\>\ze' . s:gap . s:name . s:gap . ';#'
      \ . ' nextgroup=@stilReference skipwhite skipnl skipempty'
execute 'syntax region stilVariables transparent matchgroup=stilBlock start=#\<Variables\>\ze'
      \ . s:domain . '# matchgroup=NONE end=#\ze{# contains=@stilNames nextgroup=stilVariableList'
syntax region stilVariableList contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilInteger,stilSignalVariable,stilWFCConstant,stilOperator
syntax region stilInteger contained transparent matchgroup=stilType start=/\<IntegerConstant\>/
      \ matchgroup=NONE end=/;/ end=/\ze}/ contains=@stilNames,stilOperator,stilExpression
syntax region stilInteger contained transparent matchgroup=stilType start=/\<Integer\>/
      \ matchgroup=NONE end=/;/ end=/\ze[{}]/ contains=@stilNames nextgroup=stilIntegerFields
syntax region stilIntegerFields contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilOperator,stilExpression
syntax keyword stilProperty contained containedin=stilIntegerFields Usage InitialValue
syntax keyword stilConstant contained containedin=stilIntegerFields Test
syntax region stilSignalVariable contained transparent matchgroup=stilType start=/\<SignalVariable\>/
      \ matchgroup=NONE end=/;/ end=/\ze[{}]/ contains=@stilNames,stilOperator nextgroup=stilSignalFields
syntax region stilSignalFields contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilBase,stilBaseLead,stilBaseTail,stilInitialData
syntax keyword stilProperty contained containedin=stilSignalFields Alignment
syntax keyword stilConstant contained containedin=stilSignalFields MSB LSB
syntax region stilInitialData contained transparent matchgroup=stilProperty start=/\<InitialValue\>/
      \ matchgroup=NONE end=/;/ end=/\ze}/ contains=@stilPayload
syntax region stilWFCConstant contained transparent matchgroup=stilType start=/\<WFCConstant\>/
      \ matchgroup=NONE end=/;/ end=/\ze}/ contains=@stilNames,stilWFCValue
syntax region stilWFCValue contained transparent matchgroup=stilOperator start=/=/
      \ matchgroup=NONE end=/\ze[;}]/ contains=stilWaveformChar,@stilTrivia
execute 'syntax match stilBlock #\<LoopData\>\ze' . s:extension . '#'
" Inside a known procedure or macro the first statement can itself be a
" vector. Outside it retain the guard against a routine named LoopData.
execute 'syntax match stilBlock contained containedin=@stilRoutineScopes #\<LoopData\>\ze' . s:gap . '{#'
syntax match stilOperator /:=/

" IEEE 1450.1 sections 18–20. A mapping or failure record contains names
" and strings, even when a name is also a keyword in the enclosing block.
for [s:block, s:body] in [['Environment', 'stilEnvironmentBody'], ['PatternFailReport', 'stilReportBody']]
  execute 'syntax region stilMetadata transparent matchgroup=stilBlock start=#\<' . s:block . '\>\ze'
        \ . s:domain . '# matchgroup=NONE end=#\ze{# contains=@stilNames nextgroup=' . s:body
endfor
unlet s:block s:body
syntax region stilEnvironmentBody contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilNameMaps,stilFileReference,stilCTLMode
syntax keyword stilProperty contained containedin=stilEnvironmentBody InheritEnvironment
      \ nextgroup=@stilReference skipwhite skipnl skipempty
syntax region stilNameMaps contained transparent matchgroup=stilBlock start=/\<NameMaps\>/
      \ matchgroup=NONE end=/\ze{/ contains=@stilNames nextgroup=stilNameMapBody
syntax region stilNameMapBody contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilNameMapBody,stilMapHeader,stilMapInheritance
syntax keyword stilProperty contained containedin=stilNameMapBody Prefix Separator
syntax region stilMapInheritance contained transparent matchgroup=stilProperty start=/\<InheritNameMap\>/
      \ matchgroup=NONE end=/;/ end=/\ze[{}]/ contains=@stilNames,stilOperator
syntax region stilMapHeader contained transparent matchgroup=stilBlock
      \ start=/\<\%(ScanCells\|Signals\|SignalGroups\|Variables\|AllNames\)\>/
      \ matchgroup=NONE end=/\ze[;{}]/ contains=@stilNames nextgroup=stilRecords
syntax region stilRecords contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilOperator
syntax region stilFileReference contained transparent matchgroup=stilBlock start=/\<FileReference\>/
      \ matchgroup=NONE end=/;/ end=/\ze{/ contains=@stilNames nextgroup=stilFileFields
syntax region stilFileFields contained transparent matchgroup=stilDelimiter start=/{/ end=/}/ contains=@stilNames
syntax keyword stilProperty contained containedin=stilFileFields Type Format Version
      \ nextgroup=@stilReference skipwhite skipnl skipempty

execute 'syntax match stilBlock #\<Pragma\>\ze' . s:gap . '\%(' . s:name . s:gap . '\)\={\*#'
      \ . ' containedin=@stilStatementBodies nextgroup=@stilReference skipwhite skipnl skipempty'
syntax region stilReportBody contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilReportBody,stilLogBound
syntax keyword stilBlock contained containedin=stilReportBody TestConditions Pattern PatternBurst PatternExec
      \ nextgroup=@stilReference skipwhite skipnl skipempty
syntax keyword stilBlock contained containedin=stilReportBody FailData nextgroup=@stilRecords skipwhite skipnl skipempty
syntax keyword stilProperty contained containedin=stilReportBody DeviceID
syntax region stilLogBound contained transparent matchgroup=stilProperty start=/\<Log\%(Start\|Stop\)\>/
      \ matchgroup=NONE end=/;/ end=/\ze}/ contains=@stilNames

" Synopsys SPF clock vocabulary is local to the ClockStructures tree.
execute 'syntax region stilClockDomain transparent matchgroup=stilBlock start=#\<ClockStructures\>\ze'
      \ . s:domain . '# matchgroup=NONE end=#\ze{# contains=@stilNames nextgroup=stilClockBody'
syntax region stilClockBody contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=stilClockBody,@stilNames,stilExpression,stilUnit,stilAssignment
syntax keyword stilBlock contained containedin=stilClockBody PLLStructures ClockController Clocks
      \ ClockTiming SynchronizedClocks Clock MultiCyclePath ClockConstraints InstructionRegister
syntax keyword stilProperty contained containedin=stilClockBody PLLCycles RefCycles MinSysCycles Latency
      \ OffState Offstate PLLSource Cycle Location Name Period Waveform From To UnspecifiedClockValue
syntax keyword stilConstant contained containedin=stilClockBody Reference PLL Internal External
      \ AlwaysOn AlwaysOff Start End
" Pins in a clocking procedure can share names with enclosing clock keywords.
syntax region stilClockProcedure contained transparent containedin=stilClockBody matchgroup=stilBlock
      \ start=/\<ClockingProcedure\>/ matchgroup=NONE end=/}/ contains=@stilNames,stilAssignment
syntax keyword stilProperty contained containedin=stilClockProcedure UnspecifiedClockValue
" STARC SSTAG 6.20 proposals. Match statement forms, leaving declarations,
" routine calls and labels free to use the same names. PDF 83 spells the
" loop differently in its declaration and example.
execute 'syntax match stilRepeat display ~\%#=1\<\%(Infiniti\=eLoop\|ADCMeasLoop\|PeriodCounterLoop\)\>\ze'
      \ . s:boundedGap . '{~'
execute 'syntax match stilStatement display #\<DACMeasPattern\>\ze' . s:gap . '{#'
execute 'syntax match stilStatement #\<Cap\>\ze' . s:gap . '{# nextgroup=@stilVector skipwhite skipnl skipempty'
execute 'syntax match stilStatement display #\<\%(Start\|Stop\)AnalogVoltage\>\ze' . s:gap . ';#'
let s:settingName = s:boundedGap . s:boundedName . s:boundedGap
execute 'syntax match stilProperty ~\%#=1\<TestType\>\ze' . s:settingName . ';~'
      \ . ' nextgroup=@stilReference skipwhite skipnl skipempty'
execute 'syntax region stilBranch transparent matchgroup=stilProperty start=~\%#=1\<ScanBranch\>\ze'
      \ . s:settingName . '\d\+~ matchgroup=NONE end=#;# end=#\ze}# contains=@stilNames'

" STARC PDF 97–129. A named block defines settings, a semicolon selects
" them and an anonymous block groups selected units for a measurement.
let s:settings = [
      \ ['ADCUnits\|DACUnits\|DoutCapUnits\|PeriodCounter', 'stilUnitFields'],
      \ ['VrefLevels', 'stilSupplies'], ['DCSets', 'stilDCSet'], ['MemoryBist', 'stilBistFields']]
for [s:block, s:body] in s:settings
  execute 'syntax region stilSettings transparent matchgroup=stilBlock start=~\%#=1\<\%(' . s:block
        \ . '\)\>\ze' . s:settingName . '{~ matchgroup=NONE end=#\ze{#'
        \ . ' contains=@stilNames nextgroup=' . s:body
endfor
execute 'syntax match stilStatement ~\%#=1\<\%(' . join(map(s:settings, 'v:val[0]'), '\|')
      \ . '\)\>\ze' . s:settingName . ';~ nextgroup=@stilReference skipwhite skipnl skipempty'
unlet s:block s:body s:settings s:settingName
syntax cluster stilStatementBodies add=stilUnitFields,stilSupplies,stilDCSet,stilMeasurement,stilUnitValues
syntax region stilDCSet contained transparent matchgroup=stilDelimiter start=/{/ end=/}/ contains=@stilNames
syntax keyword stilStatement contained containedin=stilDCSet ADCUnits DACUnits VrefLevels DoutCapUnits
      \ nextgroup=@stilReference skipwhite skipnl skipempty
execute 'syntax region stilSelection transparent matchgroup=stilStatement'
      \ . ' start=~\%#=1\<\%(ADCUnits\|DACUnits\|DoutCapUnits\)\>\ze' . s:boundedGap . '{~'
      \ . ' matchgroup=NONE end=#\ze{# contains=@stilTrivia nextgroup=stilMeasurement'
syntax region stilMeasurement contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilUnitList
syntax region stilUnitList contained transparent matchgroup=stilProperty
      \ start=/\<\%(Parallel\|Serial\)\%(Force\|Capture\|Mea\=sure\)\>/
      \ matchgroup=NONE end=/;/ end=/\ze}/ contains=@stilNames
syntax region stilSupplies contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilUnitFields
syntax region stilUnitFields contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilExpression,stilUnitValues
syntax region stilUnitValues contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilExpression
syntax keyword stilProperty contained containedin=stilUnitFields InheritADCUnits InheritDACUnits
      \ InheritPeriodCounter MeasureSignals ComparatorLevels DoutCapUnits
      \ nextgroup=@stilReference skipwhite skipnl skipempty
syntax keyword stilProperty contained containedin=stilUnitFields AinSignals ForceRange ZeroCode_Voltage
      \ FullCode_Voltage ADC_Bit_Number Ain_Resolution ADC_Resolution Limit OverDrive_Voltage
      \ DC_Offset_Voltage Gain_Ratio Slope Force_VRH Force_VRL Force_VRM IClamp DoutSignals
      \ DoutSignalsMapping CapMode Sampling_Count AoutSignals DcodeSignals DcodeAoutMapping
      \ MeasRange DAC_Bit_Number DAC_Resolution FullScaleLevelResio TestMode
syntax keyword stilConstant contained containedin=stilUnitFields Positive Negative MSB LSB BusNo
      \ Alpha BusNoAlpha AlphaBusNo Pararel Parallel Serial On Off Priod Period Freq

" STARC PDF 124–133. A marker in Pattern holds labels only. The corresponding
" MemoryBist field can specify a step for each pattern output.
execute 'syntax match stilStatement ~\%#=1\<\%(BistStart\|BiraStart\|BistPatternOut\|RepairPatternOut\)\>\ze'
      \ . s:boundedGap . '{~ nextgroup=@stilRecords skipwhite skipnl skipempty'
syntax cluster stilStatementBodies add=stilBistFields,stilBistOutput
syntax region stilBistFields contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilBistFields
syntax keyword stilBlock contained containedin=stilBistFields MacroName Instance
      \ nextgroup=@stilReference skipwhite skipnl skipempty
syntax keyword stilProperty contained containedin=stilBistFields BistIf BiraIf MacroNo BistBitLength RepairBitLength
syntax keyword stilConstant contained containedin=stilBistFields Serial Parallel
syntax keyword stilProperty contained containedin=stilBistFields BistFlagPin RepairFlagPin BistStart BiraStart MacroType
      \ nextgroup=@stilReference skipwhite skipnl skipempty
syntax keyword stilProperty contained containedin=stilBistFields BistDataPin RepairDataPin
      \ BistOutPin RepairOutPin BistBitNo RepairBitNo nextgroup=@stilRecords skipwhite skipnl skipempty
syntax keyword stilProperty contained containedin=stilBistFields BistPatternOut RepairPatternOut
      \ nextgroup=@stilBistOutput skipwhite skipnl skipempty
syntax region stilBistOutput contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilOperator,stilBistStep
execute 'syntax match stilBistStep contained transparent #\<\%(Increment\|Decrement\)\>\ze'
      \ . s:gap . '(# contains=stilProperty'
syntax keyword stilProperty contained Increment Decrement

" STARC PDF 81 and 135–140. CTL metadata is nested in Environment.
syntax cluster stilStatementBodies add=stilCTLBody,stilRelations,stilRelationPin,stilAccess,stilEdge
syntax region stilCTLMode contained transparent matchgroup=stilBlock
      \ start=/\<CTLMode\>/ matchgroup=NONE end=/\ze[{}]/ contains=@stilNames nextgroup=stilCTLBody
syntax region stilCTLBody contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilCTLBody,stilPurpose,stilRelationHeader
syntax keyword stilBlock contained containedin=stilCTLBody PatternInformation Internal Pattern PatternBurst
      \ nextgroup=@stilReference skipwhite skipnl skipempty
syntax region stilPurpose contained transparent matchgroup=stilProperty start=/\<Purpose\>/
      \ matchgroup=NONE end=/;/ end=/\ze}/ contains=@stilNames
syntax keyword stilProperty contained containedin=stilPurpose User TestType ScanLaunch Load Unload
syntax keyword stilConstant contained containedin=stilPurpose FC DC FCDC AC Shift Capture Mix Any
      \ Normal DeCompression Compression
syntax region stilRelationHeader contained transparent matchgroup=stilBlock start=/\<ClockRelations\>/
      \ matchgroup=NONE end=/\ze[{}]/ contains=@stilNames nextgroup=stilRelations
syntax region stilRelations contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilExpression,stilRelationPin
syntax region stilRelationPin contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilAccess
syntax keyword stilProperty contained containedin=stilRelationPin IsConnected
syntax keyword stilType contained containedin=stilRelationPin In
syntax region stilAccess contained transparent matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=@stilNames,stilExpression,stilEdge,stilOffset
syntax keyword stilProperty contained containedin=stilAccess TestAccess User StartDelay
      \ VectorCountToLaunch VectorCountToCaptue VectorCountToCapture
syntax keyword stilStatement contained containedin=stilAccess Macro Procedure
      \ nextgroup=@stilReference skipwhite skipnl skipempty
syntax keyword stilBlock contained containedin=stilAccess LaunchClock CaptureClock
      \ nextgroup=@stilReference skipwhite skipnl skipempty
" The optional offset and count precede the clock name (STARC PDF 138).
execute 'syntax region stilOffset contained transparent matchgroup=stilProperty start=#\<[Oo]ffset\>\ze'
      \ . s:gap . '\d# matchgroup=NONE end=#\ze[;{}]# contains=@stilNames'
syntax region stilEdge contained transparent matchgroup=stilDelimiter start=/{/ end=/}/ contains=@stilNames
syntax keyword stilProperty contained containedin=stilEdge LeadingEdge TrailingEdge TraillingEdge
syntax keyword stilProperty contained containedin=stilEdge StateAfterEvent nextgroup=@stilEvent skipwhite skipnl skipempty
" Page 139 omits the final semicolon. Start the line-end fallback only
" after reaching the first name so comments can precede the list.
execute 'syntax match stilStatement ~\%#=1\<\%(Relation\|ClockRelations\)\>\ze' . s:boundedGap . s:segment . '~'
      \ . ' nextgroup=@stilRelationList skipwhite skipnl skipempty'
syntax region stilRelationList contained transparent start=/["A-Za-z_]/ end=/;/ end=/$/ end=/\ze}/
      \ contains=@stilNames

" ScanCellType is also a legal base-language name. Look for the cell fields
" after any leading annotations and Include statements (clause 10).
let s:cellInclude = 'Include\>' . s:gap . '"\_[^"]*"' . s:gap
      \ . '\%(\.' . s:gap . '"\_[^"]*"' . s:gap . '\)*'
      \ . '\%(IfNeed\>' . s:gap . '\h\w*' . s:gap . '\)\=;'
let s:cellEnd = ' end=#}#' . s:braceEnd
      \ . ' contains=stilName,stilNumber,stilString,stilOperator,stilCellPins,stilCellComment,@stilTrivia'
execute 'syntax region stilCell transparent matchgroup=stilBlock start=#\<ScanCellType\>\ze'
      \ . s:gap . '\%(' . s:name . s:gap . '\)\={' . s:gap . s:notes
      \ . '\%(' . s:cellInclude . s:gap . s:notes . '\)*'
      \ . '\%(\%(CellIn\|CellOut\)\>\%(' . s:gap . '[.:]\)\@!\|[Ii]f\>' . s:gap . '(\)'
      \ . '# matchgroup=NONE' . s:cellEnd
unlet s:cellInclude
execute 'syntax match stilStatement contained containedin=stilCell #\<[Ii]f\>\ze' . s:gap . '(#'
      \ . ' nextgroup=@stilFormula skipwhite skipnl skipempty'
" A field introduces pin names through the semicolon (STARC PDF 143).
" A type named CellOut instead precedes the opening brace.
let s:pinEnd = s:braceEnd
if &l:synmaxcol
  " A continued quoted pin can end beyond the limit without an opening
  " quote on this line. Ignore apparent quotes in trailing comments.
  let s:pinEnd .= ' end=~\%#=1^\%(^[^"/]*"' . s:padding . '\%>' . &l:synmaxcol
        \ . 'c;' . s:padding . '\%(//.*\)\=\n\)\@<=~'
endif
unlet s:listEnd
execute 'syntax region stilEquivalent transparent matchgroup=stilStatement start=#\<E\%(quivalent\)\?\>\ze'
      \ . s:gap . '\%([A-Za-z_"'']\|\\m\)# matchgroup=NONE end=#;# end=#\ze}#'
      \ . ' contains=@stilNames,stilExpression,stilFlag,stilOperator'
" Tessent's mixed-case spelling is a legal IEEE identifier in references.
execute 'syntax match stilStatement #\<IddqTestPoint\>\ze' . s:gap . ';#'
" IEEE 1450-1999 section 22.10 also shows this as two words.
if get(g:, 'stil_version', 2023) ==# '1999'
  execute 'syntax match stilStatement #\<IDDQ\>' . s:gap . '\<TestPoint\>\ze' . s:gap . ';#'
        \ . ' contains=stilLineComment,stilBlockComment'
endif

" A V after a time expression is CompareValid. Elsewhere it can start a vector.
syntax keyword stilEvent ForceDown ForceUp ForceOff ForcePrior ForceUnknown
      \ CompareHigh CompareLow CompareValid CompareUnknown
      \ CompareHighWindow CompareLowWindow CompareValidWindow
      \ ExpectLow ExpectHigh ExpectOff Marker LogicLow LogicHigh LogicZ Unknown
      \ nextgroup=@stilEventSlash skipwhite skipnl skipempty
" A keyword always beats a label in Vim. Use matches for spellings absent
" from the selected reserved-word table so an explicit colon takes priority.
if get(g:, 'stil_version', 2023) ==# '1999'
  syntax match stilStatement /\<C\>/ nextgroup=@stilVector skipwhite skipnl skipempty
  syntax match stilEvent /\<CompareOff\%(Window\)\=\>/ nextgroup=@stilEventSlash skipwhite skipnl skipempty
else
  syntax keyword stilStatement C nextgroup=@stilVector skipwhite skipnl skipempty
  syntax keyword stilEvent CompareOff CompareOffWindow nextgroup=@stilEventSlash skipwhite skipnl skipempty
  syntax match stilProperty /\<\%(ScanClock\|Gated\|LeadingEdge\|TrailingEdge\)\>/
  syntax match stilProperty /\<OffState\>/ nextgroup=@stilEvent skipwhite skipnl skipempty
  " In Timing the operand before a brace, index or dot is a clock name.
  " Keep these searches local to the clock list during off-screen replay.
  let s:clockField = '\>\%(' . s:boundedGap . '[{[.]\)\@!~ contains=stilProperty'
  execute 'syntax match stilClockField contained transparent ~\<\%(Gated\|LeadingEdge\|TrailingEdge\)' . s:clockField
  execute 'syntax match stilClockField contained transparent ~\<OffState' . s:clockField
        \ . ' nextgroup=@stilEvent skipwhite skipnl skipempty'
  unlet s:clockField
  syntax match stilStatement /\<FreeRunningClock\%(Start\|Stop\)\>/
        \ nextgroup=@stilReference skipwhite skipnl skipempty
endif
" Use a match so a following colon can identify a label instead.
syntax match stilEvent contained /\<CompareSubstitute\%(Window\)\=\>/
      \ nextgroup=@stilEventSlash skipwhite skipnl skipempty
" STARC PDF 79 declares e and uses E. Keep both out of packed IEEE events.
syntax match stilEvent contained /\<[eE]\>/ nextgroup=@stilEventSlash skipwhite skipnl skipempty
let s:event = '[DUZPLHXxTVlhtvRGQMNABFSs]'
" A recovered Period can hand control to the event rule before a
" Tessent annotation. ANN alone can still be packed event data.
execute 'syntax match stilEvent contained ~\%#=1\<\%(ANN\>' . s:gap . '{\*\)\@!' . s:event . '\+\>\|?~'
      \ . ' nextgroup=@stilEventSlash skipwhite skipnl skipempty'
" Timing event lists require slashes. DATA can name a subwaveform here,
" while non-cyclized assignments can still contain packed event characters.
execute 'syntax match stilSubwaveRef contained transparent /\<' . s:event . '\{2,}\>/ contains=stilName'
unlet s:event
" Prefer an indexed or dotted label over an extension event. After
" an event separator only @stilEvent applies, as in S/s[0].
let s:substitute = '\<\%([SsEe]\|CompareSubstitute\%(Window\)\=\)\>'
execute 'syntax match stilSubwaveRef contained transparent ~\%#=1' . s:substitute . '\ze'
      \ . s:boundedGap . '[[.]~ contains=stilName'
" Only 1999 allows these unquoted names. Unlike a numeric event index,
" [#] identifies a subwaveform even when the repeat is out of view.
if get(g:, 'stil_version', 2023) ==# '1999'
  let s:legacy = '\<\%([Dhltvx]\|CompareOff\%(Window\)\=\)\>'
  execute 'syntax match stilSubwaveRef contained transparent ~\%#=1' . s:legacy . '\ze'
        \ . s:boundedGap . '\%(\.\|\[' . s:boundedGap . '#\)~ contains=stilName'
  let s:substitute = '\%(' . s:substitute . '\|' . s:legacy . '\)'
  unlet s:legacy
endif
let s:suffix = s:RepeatBatches(s:boundedGap . '\.' . s:boundedGap . s:segment)
let s:target = s:segment . s:suffix
" Begin in the gap when the first segment is hidden. The suffix may
" continue on a visible line and determine the following syntax.
let s:targetGap = &l:synmaxcol ? '\%(\s\@1<!\s\@=' . s:padding . '\%>' . &l:synmaxcol . 'c\)\=' : ''
" A domain, label or pin reference can share a spelling with an extension.
" STARC PDF 146 also puts Pseudo after a ScanOut pin.
execute 'syntax match stilReference contained transparent ~\%#=1' . s:targetGap . s:target . '\ze' . s:boundedGap . '\%([[;{]\|Pseudo\>\)~'
      \ . ' contains=stilName,stilString,stilInheritQuote,stilDelimiter,@stilTrivia'
" A complete unquoted name cannot resume a hidden string. Avoid
" scanning the previous line for quotes on this common path.
syntax match stilReference contained transparent /\%#=1\<\h\w*\>\ze\s*;/ contains=stilName
" Keep quoted segments inside the matched name even when the closing
" quote is hidden. A leading space run can expose a call past synmaxcol.
syntax region stilQuotedSegment contained transparent start=/"/ end=/"/ contains=NONE
execute 'syntax match stilFunction contained keepend ~\%#=1\%(\%(\s\@1<!\s\+\)\@>\)\=\zs'
      \ . s:target . '\ze' . s:boundedGap . '(~'
      \ . ' contains=stilQuotedSegment,stilDelimiter,stilLineComment,stilBlockComment'
" A simple call like max(...) needs no searches for nested syntax.
syntax match stilFunction contained /\%#=1\<[A-Za-z_]\w*\>\ze(/

" Only the preceding byte can be a dot. An unlimited lookbehind rescans
" the prefix for every possible label in a long list of names.
let s:label = '\%(\.\@1<!' . s:segment . '\)\@>' . s:suffix
execute 'syntax match stilLabel keepend ~\%#=1' . s:label . '\ze' . s:boundedGap . ':=\@!~'
      \ . ' contains=stilQuotedSegment,stilLineComment,stilBlockComment'
syntax match stilEventSlash contained +/\%([/*]\)\@!+ nextgroup=@stilEvent skipwhite skipnl skipempty
syntax cluster stilExprTokens contains=@stilNames,stilUnit,stilOperator,stilFunction,stilQualifier
let s:timeEnd = ''
if &l:synmaxcol
  " A continuation can start inside a name or comment. Reject a stray
  " closing quote or */ after a candidate apostrophe on that line.
  " Stop at */ or // without looking back at each division.
  let s:run = '\%([^"*/]*\)\@>'
  let s:prefix = '\%(' . s:run . s:RepeatBatches('[*/]/\@!' . s:run) . '\%("\|\*/\)\)\='
  let s:plain = '\%([^*/"{]*\)\@>'
  let s:after = s:plain . s:RepeatBatches('\%(' . s:protected . '\|/[*/]\@!\|\*/\@!\)' . s:plain)
  " Prefer complete tokens over a possible split name. Otherwise a
  " literal // in a quoted name can hide its closing quote.
  let s:continued = '\%(' . s:timeTerms . '\%($\|//\)\)\@!'
  let s:timeEnd = ' end=~\%#=1^\%(^' . s:continued . s:prefix . s:timeTerms . '\%>' . &l:synmaxcol . 'c'''
        \ . s:after . '\%(//.*\)\=\n\)\@<=~'
  unlet s:run s:prefix s:plain s:after s:continued
endif
execute "syntax region stilExpression matchgroup=stilDelimiter start=/'/ end=/'/" . s:timeEnd . s:exprEnd
      \ . ' contains=@stilExprTokens nextgroup=@stilEvent skipwhite skipnl skipempty'
" Let the Waveforms parent choose what follows the expression. A signal
" can have a waveform name, while a time can have an event or reference.
execute "syntax region stilWaveTime contained matchgroup=stilDelimiter start=/'/ end=/'/"
      \ . s:timeEnd . ' contains=@stilExprTokens'
" Vim cannot start an end match beyond synmaxcol. Scan the complete
" expression from its opener (lc=1) and color only the final apostrophe.
if &l:synmaxcol
  let s:quoted = ' keepend matchgroup=stilDelimiter start=~\%#=1''\ze' . s:timeTerms . '''~'
        \ . ' end=~\%#=1''' . s:timeTerms . '''~lc=1,re=e-1,hs=e-1 contains=@stilExprTokens'
  execute 'syntax region stilExpression' . s:quoted . ' nextgroup=@stilEvent skipwhite skipnl skipempty'
  execute 'syntax region stilWaveTime contained' . s:quoted
  " A skipped opening apostrophe leaves the next line inside a
  " signal or timing expression. Ignore complete expressions and
  " quoted or commented examples earlier on the same row.
  let s:piece = '\%([^;=''"/{}*]*\)\@>'
  let s:operator = '/[*/]\@!\|\*/\@!\|==\|[!<>]\@1<=='
  let s:openTerms = s:piece . s:RepeatBatches('\%("[^"]*"\|' . s:comment . '\|' . s:operator . '\)' . s:piece)
  let s:plain = '\%([^''"/{]*\)\@>'
  let s:boundary = '\%([;{}]\|\*/\|[!<>=]\@1<!=\%([=]\)\@!\)'
  " A visible closing apostrophe can belong to an earlier row.
  " A terminator or assignment separates it from a new hidden opener.
  let s:past = '\%(' . s:protected . '\|/[*/]\@!\|''' . s:openTerms . ''''
        \ . '\|\%<' . (&l:synmaxcol + 1) . 'c''' . s:openTerms . '[;=]\)'
  let s:exprPrefix = s:longRow . '\%(\%(''.*\n\)\@<=\)\@='
        \ . '\%(^' . s:plain . s:RepeatBatches(s:past . s:plain)
        \ . '\%>' . &l:synmaxcol . 'c''' . s:openTerms
  let s:exprComment = s:exprPrefix . '/\*\%(.*\*/\)\@!.*\n\)\@<='
  let s:exprQuote = s:exprPrefix . '"[^"]*\n\)\@<='
  let s:exprStart = s:exprPrefix . '\%(//.*\)\=\n\)\@<='
  " A parent can consume a leading } or statement before the expression
  " resumes. For a gap crossing the limit, enter the region on the
  " preceding line if a split literal starts with such text. Only
  " scan a comment run from its first token.
  let s:gapStart = ' start=~\%#=1\%(\%' . &l:synmaxcol . 'c\s\+\|\%(^\|[^/ \t]\)\zs\s*'
        \ . s:comment . s:comments . '\%>' . &l:synmaxcol . 'c\)''' . s:openTerms
        \ . '\%(/\*\%(.*\*/\)\@!.*\|"[^"]*\)\ze\n\%([;}]\|\h\w*;\)~ms=s,lc=1,rs=s'
  " A hidden closer can precede a wrapped terminator or waveform event.
  " Only test for those outside a continued name or block comment.
  " Skip intervening comments once. Check up to two plain rows
  " for a stray comment closer before treating prose as an operand.
  let s:stop = '\%(' . s:boundedGap . '\)\@>\%(' . s:piece . '\n\)\{0,2}' . s:openTerms . s:boundary
  let s:exprResume = s:gapStart . ' start=~\%#=1^' . s:exprPrefix . '\%(\%(//.*\)\=\%(\n' . s:stop . '\)\@!'
        \ . '\|/\*\%(.*\*/\)\@!.*\|"[^"]*\)\n\)\@<=\n*\_.~rs=e-1 matchgroup=stilDelimiter end=/''/' . s:timeEnd
  let s:exprClose = ' matchgroup=stilDelimiter start=~\%#=1^\%(''\)\@=' . s:exprStart . '''~ end=/\ze.\|$/'
  unlet s:boundary s:stop s:gapStart s:operator s:piece s:openTerms s:plain s:past s:exprPrefix
  unlet s:quoted
  " Keep a complete expression local even when attributes continue below.
  " Defer the individual pin lookups until Vim displays the expression.
  execute 'syntax match stilGroupValue contained transparent keepend ~\%#=1' . s:signals . '~ contains=stilGroupExpression'
  syntax match stilGroupExpression contained transparent display /'.*/ contains=stilExpression
endif
unlet s:signals s:timeEnd

" Give complete clause 17 rows priority over an expression at column one.
" If the row also closes the block, contain just the quoted expression.
syntax cluster stilTerminationTokens contains=@stilNames,stilExpression,stilOperator
let s:termEnd = ' matchgroup=stilDelimiter end=/}/' . s:braceEnd
      \ . ' contains=@stilTerminationTokens,stilTerminationValue,stilTerminationRows'
execute 'syntax region stilTermination contained transparent matchgroup=stilDelimiter start=/{/' . s:termEnd
if &l:synmaxcol
  execute 'syntax match stilTerminationValue contained transparent keepend'
        \ . ' ~\%#=1' . s:expression . '~ contains=stilExpression'
endif
let s:termValue = '\<Terminate\%(High\|Low\|Off\|Unknown\)\>'
let s:termRow = '\%(\%(' . s:entry . '\|' . s:expression . '\)' . s:comments
      \ . s:termValue . '\s*;\s*\)\{1,32}'
call s:BatchRows('stilTermination', s:termRow, '@stilTerminationTokens')
unlet s:braceEnd

" Waveforms nest signal, character and event levels. SubWaveforms omit one.
syntax keyword stilBlock Waveforms nextgroup=@stilWaves skipwhite skipnl skipempty
syntax keyword stilBlock SubWaveforms nextgroup=@stilSubwaves skipwhite skipnl skipempty
" Literal openers preserve the expected token even beyond synmaxcol.
for s:body in ['stilReference', 'stilDeclarations', 'stilSimOption', 'stilParallelMode',
      \ 'stilWaves', 'stilSubwaves', 'stilVector', 'stilCallTarget', 'stilEnable', 'stilClockList', 'stilClockFields',
      \ 'stilEvent', 'stilEventSlash', 'stilFormula', 'stilRecords', 'stilCount', 'stilTermination',
      \ 'stilBistOutput', 'stilRelationList']
  execute 'syntax cluster ' . s:body . ' contains=' . s:body . ',' . s:body . 'Gap'
  execute 'syntax region ' . s:body . 'Gap contained transparent keepend start=+//+ end=+$+ end=+^+'
        \ . ' contains=stilLineComment nextgroup=@' . s:body . ' skipwhite skipnl skipempty'
  execute 'syntax region ' . s:body . 'Gap contained transparent keepend start=+/\*+ end=+\*/+'
        \ . ' contains=stilBlockComment nextgroup=@' . s:body . ' skipwhite skipnl skipempty'
endfor
unlet s:body
if get(g:, 'stil_version', 2023) !=# '1999'
  " Replay complete clock definitions together, resolving names only on display.
  call s:BatchRows('stilClockPin', s:entry . s:fields . '\s*', '@stilClockPins')
endif
if &l:synmaxcol
  " Confine a flat nested block to its own brace. In 2023 the clock
  " keyword selects clock fields instead of ordinary attributes.
  execute 'syntax match stilAttributes contained transparent keepend containedin=stilAttributes'
        \ . ' ~\%#=1' . s:fields . '~ contains=TOP'
  " Keep the field terminator before a trailing comment or annotation
  " that continues on the next line, even when both begin out of view.
  let s:span = '{\_s*\%(' . s:clockItem . '\_s*' . s:comments . '\)\{1,5}}'
  execute 'syntax match stilFreeRunningSpan contained transparent keepend'
        \ . ' ~\%#=1' . s:boundedGap . s:span . '~ contains=stilFreeRunning'
  execute 'syntax match stilClockRow contained transparent keepend'
        \ . ' ~\%#=1' . s:span . '~ contains=stilClockLine'
  syntax match stilClockLine contained display transparent keepend /.\+$/ contains=@stilClockTokens,stilRoutineBrace
  unlet s:span
  syntax cluster stilClockList add=stilClockRow
  syntax cluster stilClockFields add=stilClockRow
endif
unlet s:fields s:clockItem
syntax cluster stilCount add=stilReference,stilFormula,stilNumber
syntax cluster stilWaveHeader contains=@stilNames,stilOperator,stilWaveTime,stilMapping
execute 'syntax region stilWaves contained transparent matchgroup=stilDelimiter start=/{/ end=/}/'
      \ . s:waveEnd . ' contains=@stilWaveHeader,stilMappingRows'
syntax cluster stilCharItems contains=stilWaveformChar,stilWaveInherit,stilEvents,@stilTrivia
" During synchronization a time and event distinguish a character
" block from a vector assignment or Termination with a quoted target.
let s:timeHead = '\%(\h\w*\s*:\s*\)\=''[^'';]*''\s*'
let s:repeatHead = s:timeHead . '\\r\d\+'
let s:eventHead = s:timeHead . '\%(\h\w*\|?\)\s*\%([;[]\|/[*/]\@!\)'
let s:charHead = '\%([A-Za-z0-9]\+\)\@>\s*{\s*' . s:timeHead
      \ . '\%(Terminate\%(Low\|High\|Off\|Unknown\)\>\)\@!\%(\h\|?\|\\r\d\+\)'
unlet s:timeHead
" Vim restores one parent. Re-enter the nested regions on the next row
" so each closing brace still returns to its own containing block.
let s:timeRow = s:repeatHead . '\|' . s:eventHead
let s:resume = ' start=~\%#=1^\ze\s*\%('
execute 'syntax region stilMapping contained transparent' . s:resume . s:charHead . '\|' . s:timeRow . '\)~'
      \ . ' matchgroup=stilDelimiter start=/{/ end=/}/'
      \ . s:mapEnd . ' contains=@stilCharItems,stilCharRows'
syntax match stilWaveformChar contained /[A-Za-z0-9]\+/
" A character list can follow a hidden event terminator.
" Ignore annotation openers such as Ann {*.
let s:eventEnd = s:mapEnd
if &l:synmaxcol
  let s:eventEnd .= ' end=~^\ze\s*[A-Za-z0-9]\+' . s:gap . '{\*\@!~'
endif
" Match complete inheritance clauses so a hidden semicolon cannot
" swallow the next time or annotation. Keep the line break with the
" next clause so the 33rd can start a new batch at column one.
syntax match stilInheritKey contained transparent /\<InheritWaveform\>/ contains=stilProperty
let s:lead = '~\%#=1\%(^\|[;{}/]\zs\|\<'
if &l:synmaxcol
  " A character list can hide both its brace and the first keyword.
  let s:lead .= '\|\%(^\|\>\|/\zs\)' . s:padding . '\%>' . &l:synmaxcol . 'c{\*\@!'
  " A split name may close before the next segment opens out of view.
  " Only skip complete dotted segments between the two quotes.
  let s:joined = '\%(^\%([^"]*\<InheritWaveform\>\)\@![^"]*"' . s:padding . '\.' . s:padding
        \ . s:RepeatBatches(s:rowSegment . s:padding . '\.' . s:padding)
        \ . '\%>' . &l:synmaxcol . 'c"[^"]*\n\)\@<='
endif
let s:lead .= '\)' . s:between
let s:inherit = 'InheritWaveform\>' . s:boundedGap
let s:path = s:RepeatBatches(s:segment . s:boundedGap . '\.' . s:boundedGap)
let s:tokens = '~ms=s,lc=1 contains=@stilNames,stilInheritKey,stilInheritQuote'
for [s:group, s:operand, s:extra] in [['stilWaveInherit', s:target, ''],
      \ ['stilCharInherit', s:path . '[A-Za-z0-9]\+', ',stilInheritedChar']]
  let s:clause = '\%(\n\s*\)\=' . s:inherit . s:operand . s:boundedGap . ';'
  execute 'syntax match ' . s:group . ' contained transparent ' . s:lead
        \ . '\%(' . s:clause . s:between . '\)\{1,32}' . s:tokens . s:extra
endfor
unlet s:between s:lead s:inherit s:path s:tokens s:group s:operand s:extra s:clause
" Inside a character block the inherited suffix can be a list, as in
" wft1.bbus_aliases.lh (1999 §18.3 and 2023 §18.4). Keep the waveform name
" in the outer InheritWaveform statement, even with the same spelling.
execute 'syntax match stilInheritedChar contained display transparent #\<[A-Za-z0-9]\+\ze'
      \ . s:gap . ';# contains=stilWaveformChar'
syntax cluster stilSubwaveItems contains=stilLabel,stilExpression,stilSubwaveEvents,@stilTrivia
execute 'syntax region stilSubwaves contained transparent matchgroup=stilDelimiter start=/{/ end=/}/'
      \ . s:subwaveEnd . ' contains=@stilSubwaveItems,stilSubwaveRows'
syntax cluster stilWaveItems contains=@stilNames,stilWaveTime,stilEvent,stilEventSlash,stilLabel,stilQualifier,stilFlag,
      \stilSubstitution,stilCharInherit,stilSubwaveRef,stilSubwaveRepeat
if &l:synmaxcol
  " Carry a hidden separator or repeat through comments to its operand.
  " Consume complete event pairs in batches, leaving the last slash.
  let s:space = '\%(' . s:boundedGap . '\)\@>'
  let s:stamp = '''' . s:timeTerms . ''''
  " Protect quoted comment openers during replay. Resolve the inner
  " expression only when Vim displays the line.
  execute 'syntax match stilLeadTime contained transparent keepend ~\%#=1' . s:stamp . '~ contains=stilLeadTimeFields'
  syntax match stilLeadTimeFields contained transparent display /'.*/ contains=stilWaveTime
  " lc=1 can see a preceding delimiter, including the end of a split
  " expression or comment. Keep the match at column one on a fresh line.
  let s:lead = '~\%#=1\%(^\|[/;:{'']\zs\)' . s:padding . '\%(' . s:stamp . s:space . '\)\='
  let s:code = '\%(\h\w*\|?\)' . s:space
  let s:slash = '/[*/]\@!'
  let s:codes = '\%(' . s:code . s:RepeatBatches(s:slash . s:space . s:code . '\%(' . s:slash . '\)\@=') . '\)\='
  let s:operand = '\%>' . &l:synmaxcol . 'c' . s:space . '\ze' . s:substitute
        \ . '~ms=s,lc=1 contains=stilLeadTime,stilEvent,stilEventSlash,stilFlag,@stilTrivia nextgroup='
  execute 'syntax match stilRepeatLead contained transparent '
        \ . s:lead . '\\r\d\+' . s:operand . 'stilName'
  execute 'syntax match stilEventLead contained transparent '
        \ . s:lead . s:codes . s:slash . s:operand . 'stilEvent'
  unlet s:stamp s:space s:lead s:code s:codes s:slash s:operand
endif
unlet s:timeTerms
" Try complete time clauses first, including labels and relative times.
" A comment can hide a semicolon. Leave trailing // to BatchRows.
let s:stamp = '''\%([^;]*/[*/]\)\@![][a-zA-Z0-9_ \t.,@()+*/?:=!<>-]*'''
let s:time = s:stamp . '[][a-zA-Z0-9_ \t.\\#?/]*;'
let s:times = '\%(\s*\%(\h\w*\s*:\s*\)\=' . s:time . '\)\{1,32}\s*'
call s:BatchRows('stilWave', s:times, '@stilWaveItems')
" SubWaveforms defines event sequences. Only Waveforms can invoke them.
syntax cluster stilSubwaveTokens contains=@stilNames,stilExpression,stilEvent,stilEventSlash,stilLabel
call s:BatchRows('stilSubwaveEvent', s:times, '@stilSubwaveTokens')
" Replay complete two-line clauses in batches. Restrict the split to
" an unambiguous separator or repeat count, so each display line has
" a single operand role. Leave comments between tokens to the regions.
let s:stamp .= '\s*'
let s:index = '\s*\%(\[\s*\d\+\s*\]\s*\)\=;\s*'
call s:BatchRows('stilEventPair', s:stamp . '[A-Za-z?]\s*/\s*\n\s*[A-Za-z?]' . s:index, '@stilSubwaveTokens')
call s:BatchRows('stilRepeatPair', s:stamp . '\\r\d\+\s*\n\s*' . s:substitute . '\s*\%(\[\s*#\s*\]\s*\)\=;\s*',
      \ '@stilNames,stilWaveTime,stilFlag,stilSubstitution')
unlet s:stamp s:index
" Keep braces inside complete strings, annotations and comments inert.
" Leave unfinished rows to the multiline regions.
let s:plain = '\%([^{}"''/]*\)\@>'
let s:token = '\%(' . s:expression . '\|"[^"]*"\|' . s:inlineNote . '\|' . s:comment . '\|/[*/]\@!\)'
let s:body = s:plain . s:RepeatBatches(s:token . s:plain)
let s:eventStart = ''
if &l:synmaxcol
  " If the brace is hidden, start at the character list. Skip complete
  " blocks before checking whether the last list continues below.
  let s:nextChar = s:body . '}' . s:padding . '[a-zA-Z0-9]\+' . s:padding . '{\*\@!'
  let s:eventStart = ' matchgroup=stilWaveformChar start=~\%#=1\<[a-zA-Z0-9]\+\>\ze' . s:boundedGap
        \ . '\%>' . &l:synmaxcol . 'c{\*\@!' . s:RepeatBatches(s:nextChar) . '\%(' . s:body . '}\)\@!~'
  " The preceding brace can be visible while the next list is hidden.
  " Skip only visible braces outside strings, annotations and comments.
  let s:prior = s:RepeatBatches(s:body . '\%<' . (&l:synmaxcol + 1) . 'c[{}]\*\@!')
  let s:eventStart .= ' matchgroup=NONE start=~\%#=1^\%(^\%(.*\%>' . &l:synmaxcol . 'c{\)\@='
        \ . s:prior . s:padding . '\%>' . &l:synmaxcol . 'c[A-Za-z0-9]\+' . s:padding
        \ . '{\*\@!' . s:body . '\%(//.*\)\=\n\)\@<=~'
  unlet s:prior
  unlet s:nextChar
endif
execute 'syntax region stilEvents contained transparent' . s:resume . s:timeRow . '\)~' . s:eventStart
      \ . ' matchgroup=stilDelimiter start=/{/ end=/}/'
      \ . s:eventEnd . ' contains=@stilWaveItems,stilWaveRows,stilEventPairRows,stilRepeatPairRows,stilRepeatLead,stilEventLead'
unlet s:eventStart s:timeRow
" A long Duration expression can hide the opener of a multiline definition.
" Require an unfinished body so a complete row never opens another region.
let s:subwaveStart = ''
if &l:synmaxcol
  " Skip complete tokens before the brace. A split time expression may
  " leave just its closing apostrophe and comments on this line.
  let s:subwaveStart = ' start=~\%#=1^\%(^\%(' . s:padding . 'SubWaveforms' . s:padding
        \ . '{\*\@!\)\=' . s:body . '\%(''' . s:padding . '\)\='
        \ . '\%>' . &l:synmaxcol . 'c{\*\@!' . s:body . '\%(//.*\)\=\n\)\@<=~'
  " A hidden closer may be followed by another opener or a multiline
  " annotation. A new Duration definition unambiguously ends the events.
  let s:subwaveEnd .= ' end=~\%#=1\ze\%(\<\h\|"\)\@=' . s:label . s:boundedGap . ':'
        \ . s:boundedGap . 'Duration\>~'
endif
execute 'syntax region stilSubwaveEvents contained transparent' . s:resume . s:eventHead . '\)~' . s:subwaveStart
      \ . ' matchgroup=stilDelimiter start=/{/ end=/}/' . s:subwaveEnd
      \ . ' contains=@stilSubwaveTokens,stilSubwaveEventRows'
unlet s:subwaveStart s:label s:resume
" BatchRows and the expression already consume trailing space. Only look
" for comments there to avoid rescanning a long gap on incomplete rows.
let s:definition = s:comments . s:destination . ':' . s:padding . 'Duration' . s:padding
      \ . s:expression . s:comments . '{\*\@!' . s:body . '}' . s:padding
unlet s:comments
let s:chars = '[a-zA-Z0-9]\+\s*{\*\@!\%(' . s:times . '}\|' . s:body . '}\)\@>\s*'
let s:blocks = '\%(' . s:chars . '\)\{1,32}'
call s:BatchRows('stilChar', s:blocks, '@stilCharItems')
let s:mapping = '\%(' . s:entry . '\|' . s:expression . '\)\%(' . s:rowName . '\)\={\s*' . s:blocks . '}\s*'
call s:BatchRows('stilMapping', s:mapping, '@stilWaveHeader')
if &l:synmaxcol
  " The last event, pin and Waveforms can all close past synmaxcol.
  execute 'syntax match stilWaveRow contained transparent keepend ~\%#=1{\s*' . s:mapping . '}~ contains=stilWaveRowFields'
  syntax match stilWaveRowFields contained display transparent keepend /\%#=1.\+$/ contains=stilWaves
  syntax cluster stilWaves add=stilWaveRow
endif
unlet s:blocks s:time s:plain s:token
unlet s:waveEnd s:mapEnd s:subwaveEnd s:eventEnd s:mapping s:chars

" Vector data can be assigned directly or supplied as a multi-bit block.
syntax keyword stilStatement V Vector Condition nextgroup=@stilVector skipwhite skipnl skipempty
execute 'syntax match stilStatement ~\%#=1\<\%(F\|Fixed\|ObserveValue\)\>\ze' . s:extension
      \ . '~ nextgroup=@stilVector skipwhite skipnl skipempty'
unlet s:extension
syntax keyword stilStatement Call Macro nextgroup=@stilCallTarget skipwhite skipnl skipempty
" Exclude dotted suffixes before trying a complete row or hidden brace.
" Search further back only when the entire window is whitespace.
let s:first = '\%(\%(\.\s*\%(' . s:comment . '\)*'
      \ . '\|\%(\.\s*\)\@<=\s\{64}\)\@64<!\%(\<\h\|"\)\)\@='
execute 'syntax match stilCallTarget contained transparent ~\%#=1' . s:targetGap . s:target . '~'
      \ . ' contains=stilName,stilString,stilInheritQuote,@stilTrivia nextgroup=@stilVector skipwhite skipnl skipempty'
" A complete unquoted target after a hidden closing quote and dot
" cannot be a continuation of the preceding quoted segment.
syntax match stilCallTarget contained transparent /\%#=1\<\h\w*\>\ze\s*[;{]/
      \ contains=stilName nextgroup=@stilVector skipwhite skipnl skipempty
" A missed closing brace leaves a region open at the next line. Inspect
" only the preceding line, ignoring braces in names, comments and notes.
let s:vectorEnd = ''
let s:recover = ''
let s:assignmentStart = ''
let s:pairEnd = ''
let s:timedStart = ''
let s:timedEnd = ''
let s:blockStart = ''
" Share the inline annotation rule with complete procedure and macro rows.
let s:gapOnLine = '\s*\%(' . s:comment . '\)\='
let s:note = 'A\%(nn\|NN\)\>' . s:gapOnLine . s:inlineNote
if &l:synmaxcol
  " Skip terminated fragments after the hidden brace. Commit each run
  " before testing the terminator so a wrapped '=LH' stays open.
  let s:plain = '\%([^";{}*/]*\)\@>'
  " Repeat and length operands can contain arithmetic and quoted names.
  " Only the statement scan may cross an opening brace.
  let s:token = '\%("[^"]*"\|' . s:comment . '\|/[*/]\@!\|\*[}/]\@!\)'
  let s:values = s:plain . s:RepeatBatches(s:token . s:plain)
  let s:trailer = s:plain . s:RepeatBatches('\%({\*\@!\|' . s:token . '\)' . s:plain)
        \ . '\%([;}]\|' . s:inlineNote . '\)'
  " Batch comments together with statements to stay within Vim's
  " counted-group limit when checking both sides of an inner brace.
  let s:space = '\%(\s*\)\@>'
  let s:prior = s:space . s:RepeatBatches('\%(' . s:comment . '\|' . s:trailer . s:space . '\)\@>')
  " Skip references and closed lists, leaving a final open list in place
  " even if its first entries also end on this row.
  let s:beforeList = '\%(' . s:comment . '\|' . s:values . '\%([;}]\|' . s:inlineNote
        \ . '\|{\*\@!' . s:body . '}\)' . s:space . '\)\@>'
  let s:burst = 'PatternBurst\>' . s:values . '{\*\@!' . s:space
  " For a timed block, skip earlier offsets only through a complete pair
  " or a closing brace. A semicolon inside the last block is not its end.
  let s:priorOffset = s:space . s:RepeatBatches('\%(' . s:comment . '\|@' . s:values
        \ . '\%(;\|{' . s:body . '}\)' . s:space . '\|@\@!' . s:trailer . s:space . '\)\@>')
  let s:closed = s:hiddenBrace . s:prior . '\%(//.*\)\=\n\)\@<='
  unlet s:plain s:trailer s:space
  " A long scan stream can outlive the 16 separators checked by stilTail.
  " Recover its hidden = from the preceding line, skipping complete
  " statements and protected text. Leave @ offsets and := to their rules.
  " Signal expressions can contain any number of quoted pin names.
  " Only double quotes and comments protect punctuation inside them.
  let s:plain = '\%([^";/@:=}{]*\)\@>'
  let s:left = s:plain . s:RepeatBatches('\%(' . s:protected . '\)\@>' . s:plain)
  let s:hidden = '\%>' . &l:synmaxcol . 'c'
  " A second pair, offset or Include can begin after an unseen semicolon.
  " Release the old value before choosing the new payload's role.
  let s:pairEnd = ' end=~\%#=1^' . s:HiddenTerminator(';', '\%(.*\%([@=]\|{\*\@!\|\<Include\>\)' . s:hidden . '\)\@=')
        \ . '.*\n\)\@<=~'
  " A fresh offset cannot continue the previous assignment. Check for
  " a hidden operator before splitting the preceding row into statements.
  let s:long = '\%(\s*@\)\@!\%(^\%(.*[={]' . s:hidden . '\)\@='
  let s:before = s:long . s:prior . s:left
  let s:payload = s:values . '\%(//.*\)\=\n\)\@<='
  let s:equal = s:before . s:hidden . '=' . s:payload
  " Start highlighting at column one, but search for ends after the
  " first character so the previous pair's terminator cannot fire twice.
  " Leave an immediate delimiter to nextgroup. Check the prefix first
  " to avoid searching ahead from every line in a run of empty lines.
  " Check the previous line break before scanning a possibly long prefix.
  " Include may straddle the limit and a comment closer can be short.
  function! s:Resume(prefix, guard = s:longRow) abort
    return ' start=~\%#=1^' . a:guard . '\%(' . a:prefix . '\)\@='
          \ . '\%(\n\{1,1024}.\|[^={};]\)\=~rs=s'
  endfunction
  " The Include keyword can straddle the limit. Skip complete statements
  " and block headers before checking the last, unterminated statement.
  let s:cut = '\%>' . max([0, &l:synmaxcol - len('Include')]) . 'c'
  let s:open = s:RepeatBatches(s:values . '{\*\@!' . s:padding)
  let s:part = '\%(' . s:comment . '\|"[^"]*"\s*\|\.\s*\|IfNeed\>\s*\)'
  " Bare Include rows need no statement scan, even for a long path.
  let s:prefix = '\%(\%(.*[;{}]\)\@=' . s:prior . s:open . '\|' . s:padding . '\)\@>'
  " A preceding string, comment or annotation can end on this row.
  " Stop at an opener so an embedded Include stays protected.
  let s:wrappedEnd = '\%([^";{*/]*\%(\*[/}]\|"\s*;\)\)\='
  let s:include = '\%(^\%(.*' . s:cut . '\<Include\>\)\@=' . s:wrappedEnd . s:prefix
        \ . s:cut . 'Include\>\%(' . s:boundedGap . '"\)\@=\s*' . s:RepeatBatches(s:part)
  " Resume after whitespace, a wrapped comment or a hidden opening quote.
  " Only the first */ can close a comment from the preceding row.
  " Check the next token and 128 bytes of nearby text before testing
  " the first close and then reading the previous row. A vector may
  " retry the expression for every assignment on this line.
  let s:firstClose = '\%(\%(\*/.\{0,128}\*/\)\@132<!\)\@='
        \ . '\%(\%(^\%(.\{-}\*/\)\@>\)\@<=\)\@='
  let s:commentClose = '/\*.*\n\%(.\{-}\*/\)\@>\)\@<=~lc=2'
  let s:quoteClose = '"[^"]*\n\)\@<=\)\@=[^"]*\%(\n[^"]*\)\{0,1024}"~'
  let s:resumeComment = '\%(\s*\%([".;/]\|IfNeed\>\|' . s:includeTypes . '\|$\)\)\@='
        \ . s:firstClose . s:include . s:commentClose
  let s:pairEnd .= ' end=~\%#=1\*/\ze' . s:resumeComment
  let s:includeStart = s:Resume(s:include . '\%(\h\w*\s*\)\=\%(//.*\)\=\n\)\@<=', '')
        \ . ' start=~\%#=1\*/' . s:resumeComment
        \ . ' matchgroup=stilString start=~\%#=1^\%(' . s:include . s:quoteClose
  " Clauses 11 and 12. An IfNeed operand cannot start a declaration.
  " Skip the statement scan when the row has no terminator.
  let s:beforeUser = '\%(\%(.*[;}]\)\@=' . s:prior . '\|' . s:padding . '\)\@>'
  let s:declaration = '\%(.*\<User' . s:hidden . '\)\@=' . s:wrappedEnd . s:beforeUser
        \ . s:hidden . s:user . s:RepeatBatches(s:items)
  let s:userStart = s:Resume('\%(^' . s:declaration . '\%(//.*\)\=\n\)\@<=')
        \ . ' start=~\%#=1\*/' . s:firstClose . '\%(^' . s:declaration . s:commentClose
        \ . ' matchgroup=stilString start=~\%#=1^\%(\%(^\%(.*"\)\@=' . s:declaration . s:quoteClose
  " A hidden opening brace can leave SignalGroups in its domain name
  " or drop the list after Signals and PatList. Require a block header.
  let s:blockHead = '\%(^\%(.*{' . s:hidden . '\)\@=' . s:wrappedEnd . '\%(\s*\)\@>'
  let s:blockOpen = s:hidden . '{\s*' . s:RepeatBatches('\%(' . s:comment . '\|' . s:values
        \ . '\%(;\|' . s:inlineNote . '\|{\*\@!' . s:body . '}\)\s*\)\@>')
        \ . '\%(//.*\)\='
  " Across a newline Vim still knows which list is expected. Check
  " only at column one or just after a wrapped comment, and commit
  " a complete gap once to avoid rescanning each suffix.
  let s:splitList = ''
  let s:splitGroup = ''
  let s:unfinished = '/\*\%(.*\*/\)\@!.*'
  let s:splitTerm = ' start=~\%#=1\%(\<Termination\>\)\@11<=\%(' . s:padding
        \ . s:blockOpen . '\%(' . s:unfinished . '\)\=$\)\@=.~rs=s'
  for [s:anchor, s:offset] in [['^', ''], ['\*/' . s:firstClose, ',lc=2']]
    let s:splitHead = ' start=~\%#=1' . s:anchor . '\%(' . s:padding
    let s:splitEnd = s:blockOpen . '$\)\@=.~rs=s' . s:offset
    let s:splitList .= s:splitHead . s:splitEnd
    let s:splitGroup .= s:splitHead . '\%(' . s:destination . '\)\=' . s:splitEnd
  endfor
  unlet s:splitHead s:splitEnd s:anchor s:offset
  let s:blockOpen .= '\n\)\@<='
  " Only PatList can occur inside PatternBurst. Omitting that opener
  " for group definitions keeps the domain below Vim's repetition limit.
  let s:declarationsStart = s:Resume(s:blockHead . s:RepeatBatches('\%(' . s:burst . '\|' . s:beforeList . '\)')
        \ . '\%(Signals\|PatList\)\>' . s:padding . s:blockOpen)
  let s:groupBodyStart = s:Resume(s:blockHead . s:RepeatBatches(s:beforeList)
        \ . 'SignalGroups\>' . s:padding . '\%(' . s:destination . '\)\=' . s:blockOpen)
  " Clause 17. A hidden keyword can follow a burst or an entry header.
  " Keep flat statements in a single batch so comments between names and
  " braces fit under Vim's counted-group limit.
  let s:flat = '\%(' . s:comment . '\|[^";{}*/]*\%("[^"]*"\s*;\|;\|' . s:inlineNote . '\)\s*\)\@>'
  let s:beforeTerm = s:RepeatBatches('\%(' . s:burst . '\|' . s:flat . '\)')
  let s:termList = 'PatList\>' . s:padding
  let s:termEntry = s:RepeatBatches(s:flat) . '\%(Termination\>\)\@!' . s:rowSegment
        \ . '\%(\s*\.\s*' . s:rowSegment . '\)\=' . s:padding
  let s:termOpen = s:RepeatBatches(s:flat) . 'Termination\>' . s:padding . s:hidden
  let s:termRows = '{\s*' . s:RepeatBatches(s:flat)
  let s:termEndLine = '\%(' . s:termRows . '\|\%(\%(//.*\)\=\n' . s:boundedGap . s:hidden . '{\)\@=\)'
        \ . '\%(//.*\)\=\n\)\@<='
  let s:termHead = '\%(^\%(.*\<Termination\>\)\@=' . s:wrappedEnd . '\%(\s*\)\@>' . s:beforeTerm
  let s:lostList = s:termHead . s:termList . s:hidden . '{\s*' . s:termEntry . '{\s*'
  let s:termHead .= '\%(' . s:termList . '{\s*\)\='
  let s:lostEntry = s:termHead . s:termEntry . s:hidden . '{\s*'
  let s:termStart = s:termHead . '\%(' . s:termEntry . '{\s*\)\='
  " Vim may have opened a trailing comment even if it missed the list.
  for s:scope in ['lostList', 'lostEntry', 'termStart']
    let s:prefix = s:{s:scope} . s:termOpen
    let s:afterComment = s:prefix . s:termRows . s:unfinished . '\n'
    let s:{s:scope} = s:Resume(s:prefix . s:termEndLine)
          \ . ' start=~\%#=1\*/' . s:firstClose . s:afterComment . '\%(.\{-}\*/\)\@>\)\@<=~lc=2'
          \ . s:Resume('\%(^\%(.*\*/\s*$\)\@=' . s:afterComment . '\)\@<=\%(.\{-}\*/\)\@>\s*\n\)\@<=', '')
  endfor
  unlet s:flat s:beforeTerm s:termList s:termEntry s:termHead s:termOpen s:termRows s:termEndLine s:scope
  unlet s:afterComment s:unfinished
  unlet s:beforeList s:burst s:blockHead s:blockOpen
  " Clauses 16, 17 and 22. A statement or its last dot can be hidden.
  " Reuse the pending group so a call still hands its arguments to V.
  " After a complete hidden target only the argument block may remain.
  syntax cluster stilCallTarget add=stilVector,stilFlatVector
  let s:verbs = 'W\|WaveformTable\|ScanChain\|Goto\|Start\|Stop'
        \ . '\|Category\|Selector\|Spec\|Timing\|Pattern\%(Exec\|Burst\)\=\|ScanStructures\|SignalGroups\|Procedures\|MacroDefs'
        \ . '\|Inherit\%(WaveformTable\|ScanStructures\)'
  if get(g:, 'stil_version', 2023) !=# '1999'
    let s:verbs .= '\|FreeRunningClock\%(Start\|Stop\)'
  endif
  let s:boundary = '\%(' . s:comment . '\|' . s:values . '\%([;}]\|' . s:inlineNote . '\|{\*\@!\)\s*\)\@>'
  " A wrapped pragma or comment can end after a path, quoted option or
  " semicolon. Skip paired quotes and stop before a fresh comment or Ann.
  let s:chunk = '\%([^"{*/]*\)\@>'
  let s:refEnd = '\%(\%(.*\*[}/]\)\@=' . s:chunk . s:RepeatBatches(s:token . s:chunk)
        \ . '\*[}/]\|' . s:wrappedEnd . '\)\@>'
  let s:refHead = s:refEnd . '\%(\s*\)\@>' . s:RepeatBatches(s:boundary)
        \ . '\%(' . s:destination . ':' . s:padding . '\)\='
  let s:refTail = '\>' . s:padding . '\%(' . s:destination . '\%(\.' . s:padding . '\)\=\)\='
  " Reject ordinary long rows before parsing their statement prefixes.
  let s:hasComment = s:longRow . '\%(\%(/\*.*\n\)\@<=\)\@='
  let s:hasQuote = s:longRow . '\%(\%("[^"]*\n\)\@<=\)\@='
  let s:refComment = '\%>' . &l:synmaxcol . 'c/\*\%(.*\*/\)\@!.*\n\)\@<='
  " A hidden ScanCellType needs evidence of a pin field or condition.
  " Batch comments with name and Include tokens to stay within Vim's
  " limit on counted groups. A dotted name or label is not a pin field.
  let s:cellName = s:RepeatBatches('\%(' . s:gapToken . '\|' . s:segment . '\_s*\|\.\_s*\)')
  let s:file = 'Include\>\_s*' . s:RepeatBatches('\%(' . s:gapToken . '\|"\_[^"]*"\_s*\|[.A-Za-z0-9_]\+\_s*\)') . ';'
  let s:cellNote = 'A\%(nn\|NN\)\>' . s:boundedGap . '\%({\*\_.\{-}\*}\)\@>'
  let s:cellOpen = '\_s*' . s:cellName . '{\_s*'
  let s:cellHead = s:cellOpen
        \ . s:RepeatBatches('\%(' . s:gapToken . '\|' . s:cellNote . '\|' . s:file . '\)\_s*')
        \ . '\%(\%(CellIn\|CellOut\)\>\%(' . s:boundedGap . '[.:]\)\@!\|[Ii]f\>' . s:boundedGap . '(\)'
  " Skip complete definitions before the unfinished one. Only an
  " unquoted closing brace outside comments and annotations ends it.
  let s:cellPlain = '\%([^}"/{]*\)\@>'
  let s:cellBody = s:cellPlain . s:RepeatBatches('\%(' . s:protected . '\|/[*/]\@!\)' . s:cellPlain)
  let s:cellType = 'ScanCellType\>'
  let s:cellPrior = s:RepeatBatches('\%(' . s:cellType . s:cellBody . '}\s*'
        \ . '\|\%(' . s:cellType . '\)\@!' . s:boundary . '\)')
  " Visiting synmaxcol can discard even a visible header. On long
  " rows, check both forms and commit the indentation only once.
  let s:hasCell = '\%(\%(\<ScanCellType\>.*\n\)\@<=\)\@='
  let s:cellPrefix = '\%(^' . s:wrappedEnd
        \ . '\%(\s*\)\@>' . s:cellPrior
  " A field still needs its pin if no unquoted semicolon followed it.
  " Leave an immediate } to the outer block unless it is in a string.
  " If Vim discarded the cell while drawing the long field, also
  " accept a header immediately above it. Keep this check local so
  " ordinary identifiers named CellIn do not activate a cell.
  let s:pinPrefix = '\%(\%(\<Cell\%(In\|Out\)\>.*\n\)\@<=\)\@=\%('
        \ . s:cellPrefix . s:cellType . '\%(' . s:cellOpen . '\)\@='
        \ . '\|^\%(^\%(\s*\)\@>' . s:cellType . s:cellOpen . '\n\)\@<=\)' . s:cellBody
        \ . '\%(\<Cell\%(In\|Out\)\>\%(' . s:boundedGap . '[.:]\)\@!' . s:values . '\)\@<='
  let s:cellPrefix = s:hasCell . s:cellPrefix . '\%>' . &l:synmaxcol . 'c' . s:cellType
        \ . '\%(' . s:cellHead . '\)\@=' . s:cellBody
  let s:cellTail = '\%(\%(//.*\)\=\n}\@!\|"[^"]*\n\)\)\@<=\_.~rs=s'
  let s:cellStart = ' start=~\%#=1^' . s:longRow . s:cellPrefix . s:cellTail
  let s:pinStart = ' start=~\%#=1^' . s:longRow . s:pinPrefix . s:cellTail
  call add(s:commentTargets, [s:cellPrefix, 'stilCell'])
  call add(s:commentTargets, [s:pinPrefix, 'stilPinResume'])
  " A visible cell can lose just the field keyword or its opening quote.
  " Skip earlier definitions and ignore examples in strings and comments.
  " A hidden semicolon before this field belongs to the previous pin.
  let s:insidePin = s:longRow . '\%(\%(\<Cell\%(In\|Out\)\>.*\n\)\@<=\)\@='
        \ . '\%(^' . s:wrappedEnd . s:RepeatBatches(s:cellBody . '}') . s:cellBody
        \ . '\%(\<Cell\%(In\|Out\)\>' . s:values . '\)\@<='
  let s:pinEnd .= ' end=~\%#=1^\%(' . s:insidePin . '\%(//.*\)\=\n\)\@<=\)\@!' . s:listClose
  unlet s:listClose
  let s:innerPin = ' start=~\%#=1^' . s:insidePin . s:cellTail
  let s:pinComment = s:insidePin . s:refComment
  let s:pinQuote = s:insidePin . '\%>' . &l:synmaxcol . 'c"[^"]*\n\)\@<='
  unlet s:cellTail s:cellOpen s:insidePin
  call add(s:noteTargets, [s:hasNote . s:cellPrefix . s:openNote, 'stilCell'])
  unlet s:hasNote s:openNote
  unlet s:cellType s:cellPrior s:cellBody s:cellPlain s:cellName s:cellNote s:cellHead s:file
  unlet s:boundary s:chunk s:refEnd
  unlet s:commentClose s:quoteClose s:beforeUser s:declaration
  unlet s:wrappedEnd s:prefix s:cut s:open s:part s:include s:resumeComment s:includeTypes
  let s:assignmentStart = s:Resume(s:equal)
  " If a repeat, length or decimal expression wraps, the first token is
  " still an operand. Skip complete pairs inside the outer parentheses.
  let s:part = '\%([^";{}*/()]*\)\@>'
  let s:term = s:part . s:RepeatBatches(s:token . s:part)
  let s:formulaStart = '~\%#=1^' . s:before . s:hidden . '=' . s:padding
        \ . '\\\%([rl]\|d[A-Za-z0-9]*\)' . s:padding
        \ . '(' . s:term . s:RepeatBatches('(' . s:term . ')' . s:term) . '\%(//.*\)\=\n\)\@<=~'
  unlet s:part s:term s:token
  " An offset can precede a single pair or open a block past the limit.
  " Restore an unfinished offset before its time, pin, = or opening brace.
  " Unlike the statement prefix, the unfinished pin cannot cross a brace.
  let s:pin = s:plain . s:RepeatBatches('\%("[^"]*"\|' . s:comment . '\)' . s:plain)
  let s:timedStart = s:Resume('\%(^\%(.*@' . s:hidden . '\)\@=' . s:prior
        \ . s:left . s:hidden . '@' . s:pin . '\%(//.*\)\=\n\)\@<=')
  let s:offset = s:long . s:priorOffset . s:left . '@' . s:padding . '\d\+' . s:padding
  let s:single = s:offset . s:left . s:hidden . '=' . s:payload
  let s:open = s:hidden . '{\*\@!' . s:body . '\%(//.*\)\=\n\)\@<='
  " A vector may contain several multi-bit assignments. Ignore complete
  " fields, but keep semicolons inside the unfinished block with its data.
  let s:verb = '\%([VCF]\|Vector\|Condition\|Fixed\|Cap\|ObserveValue\|Call\|Macro\)\>'
  let s:label = '\%(' . s:rowName . ':\s*\)\='
  let s:head = s:label . s:verb . s:pin
  let s:done = s:values . '\%(;\|{\*\@!' . s:body . '}\|' . s:inlineNote . '\)'
  let s:earlier = s:RepeatBatches('\%(' . s:done . '\|}\)')
  " Share one bounded repeat for leading comments and flat vectors.
  let s:multi = s:long . '\%(\s*\)\@>'
        \ . s:RepeatBatches('\%(' . s:comment . '\|[^"{}/]*{\*\@![^"{}/]*}\s*\)')
        \ . '\%(' . s:head . '{\*\@!\|\%(' . s:verb . '\)\@!\)'
        \ . s:RepeatBatches(s:done) . s:padding . '\%(\h\|["'']\)\@=' . s:pin . s:open
  " A complete vector and the next opener can share a long line.
  let s:nextVector = '\%(^\%(.*' . s:hidden . '{\)\@=' . s:earlier
        \ . s:padding . s:head . s:open
  " Design 2005 flags can start after visible or hidden equals signs.
  let s:chunk = '\%([^";/\\{}]*\)\@>'
  let s:prefix = '\%(^\%(.*' . s:hidden . '\\[CDESUWe]\)\@=' . s:prior . s:label . s:left . '='
        \ . s:chunk . s:RepeatBatches('\%("[^"]*"\|' . s:comment . '\|\\[wmjrlhd]\)' . s:chunk)
  let s:edge = '\s\%(\%' . (&l:synmaxcol + 1) . 'c\s*\|\%' . &l:synmaxcol . 'c=\@=\)'
  let s:assignmentStart .= ' start=~\%#=1' . s:edge . '=\ze\s*\%(\\m\)\=\\[CDESUW]~rs=s'
  let s:prefix .= s:hidden . '\\'
  let s:readStart = s:prefix . '[CDESUW]' . s:padding . '\%(' . s:rowName . '\.' . s:padding . '\)\='
        \ . '\%(//.*\)\=\n\)\@<='
  let s:rawStart = s:prefix . 'e' . s:padding . '\%(//.*\)\=\n\)\@<='
  unlet s:chunk s:prefix
  " A visible call target may already span the gap up to its vector.
  " Only recover an inner opener here when a literal note can hide it.
  let s:multiGap = ' start=~\%#=1\s\%' . (&l:synmaxcol + 1) . 'c\%(^\s*' . s:verb
        \ . '[^{};]*\)\@<!\s*{\*\@!\ze[^{}"]*\%(/\*\|{\*\)~'
  unlet s:head s:done s:verb s:earlier s:label
  let s:timedOpen = s:offset . s:open
  " The offset may already have selected stilTimed on an earlier line.
  let s:splitOpen = s:long . s:padding . s:open
  let s:blockStart = ' start=~\%#=1^' . s:splitOpen . '~'
  let s:timedEnd = s:pairEnd
  for s:end in [s:single, s:timedOpen, s:equal, s:splitOpen]
    let s:timedEnd .= ' end=~\%#=1^' . s:end . '~'
  endfor
  unlet s:end
  unlet s:plain s:left s:before s:hidden s:payload s:offset s:long s:equal s:open s:splitOpen
  " Leave the inner block before a new pin or offset, even if an
  " annotation intervenes or the equals sign wraps. Braces in a quoted
  " pin or a comment on either side of the equals sign are inert.
  let s:recover = ' end=~\%#=1^' . s:hiddenBrace . s:priorOffset . '\%(@.*\|' . s:pin
        \ . '\%([={]' . s:values . '\)\=\)\%(//.*\)\=\n\)\@<=~'
  unlet s:pin s:values
  " A hidden brace ends the inner data. A following pin still belongs to
  " the vector. Check the whole name so lib.pin: can start a statement.
  let s:statement = '\%([VCF]\|Vector\|Condition\|Fixed\|Cap\|ObserveValue\|Shift\|ShiftMultiple\|BreakPoint\|LoopData\)\>'
  " Batch comments and dotted segments together to fit the counted-group
  " limit without building a backtracking frame per comment.
  let s:part = s:segment . '\_s*'
  let s:pin = '\%(' . s:statement . s:boundedGap . '{\)\@!' . s:part
        \ . s:RepeatBatches('\%(' . s:gapToken . '\|\.' . s:boundedGap . s:part . '\)')
        \ . '\%([=[]\|:=\|{\*\@!\)'
  " If this row only closed its own inner block, the next visible brace
  " must still close the vector, not an enclosing procedure.
  let s:inner = '\%(^\s*\%(@\s*\d\+\s*\|\%(' . s:statement . '\)\@!' . s:entry
        \ . '\){\*\@!' . s:body . '}' . s:body . '\%(//.*\)\=\n\)\@<!'
  " Force the lookbehind first. Otherwise each line in a run of comments
  " looks ahead through all remaining comments before checking the brace.
  let s:vectorEnd = ' end=~\%#=1^\%(' . s:closed . '\)\@=' . s:inner
        \ . '\%(' . s:boundedGap . s:notes . '\%([@'']\|' . s:pin . '\)\)\@!~'
  unlet s:prior s:priorOffset s:hiddenBrace s:closed s:statement s:part s:pin s:inner
endif
unlet s:body
syntax cluster stilVectorTokens contains=stilName,stilString,stilNumber,stilExpression,stilAssignment,
      \stilIntegerAssignment,stilMultiData,stilTimed,stilTail,@stilTrivia
execute 'syntax region stilVector contained transparent matchgroup=stilDelimiter start=/{/ end=/}/'
      \ . s:vectorEnd . ' contains=@stilVectorTokens'
if &l:synmaxcol
  execute 'syntax region stilVector contained transparent matchgroup=stilDelimiter'
        \ . ' start=~\%#=1\s\@1<!\s\+\%>' . &l:synmaxcol . 'c{\*\@!~hs=e-1 end=/}/'
        \ . s:vectorEnd . ' contains=@stilVectorTokens'
  " A call target can also bridge a hidden opening brace. Keep the name
  " and dots visible, then use the normal vector rules for its arguments.
  syntax cluster stilCallTarget add=stilCallBody
  execute 'syntax region stilCallBody contained transparent start=~\%#=1' . s:first . s:target
        \ . s:boundedGap . '\%>' . &l:synmaxcol . 'c{\*\@!~ matchgroup=stilDelimiter end=/}/'
        \ . s:vectorEnd . ' contains=@stilVectorTokens'
endif
unlet s:user s:items
unlet s:targetGap s:target s:destination s:expression s:gapOnLine
" Match the complete row from the opening brace. keepend prevents inner
" assignments from leaking past a closing brace beyond 'synmaxcol'.
" Only displayed rows need individual assignment matches.
syntax cluster stilVector add=stilFlatVector
" Consume each run once, including on unfinished vectors. Braces and
" comment markers inside a quoted signal name are ordinary characters.
let s:run = '\%([][A-Za-z0-9_=; \t.#%-]*\)\@>'
" Only accept quotes introducing a pin so Include keeps its IfNeed context.
" Readbacks and event overrides need the complete assignment across rows.
let s:row = s:run . s:RepeatBatches('\%(\\[wmjrlhd]\|"[^"]*"\%(\s*\%(\n\s*\)\=[.=[]\)\@=\)' . s:run)
" Match the same separators in a complete vector and a data continuation.
" Calls grouped by line can only cross inline block comments.
function! s:Wrapped(run, separator) abort
  return a:run . '\%(' . a:separator . a:run . '\)\{0,16}'
endfunction
let s:separator = '\%(\%(//.*\)\=\n\|' . s:comment . '\)'
" Stop at the first complete call even if another statement follows.
" Requiring $ made each target search the remainder of a dense line.
syntax cluster stilCallTarget add=stilCallRows
let s:args = '\%(' . s:Wrapped(s:row, s:comment) . '\|[][A-Za-z0-9_=; \t.#%@-]*\)'
let s:call = '\%(' . s:callName . '\%(;\|\%(\n\s*\)\={' . s:args . '}\)\s*\%(//.*\)\=\)\@>'
execute 'syntax match stilCallRows contained transparent keepend ~\%#=1' . s:first . s:call
      \ . '\%(\n\s*\%(Call\|Macro\)\>\s*' . s:call . '\)\{0,15}~ contains=stilCallFields'
" A standalone target also ends the displayed fields at its semicolon.
execute 'syntax match stilCallFields contained display transparent keepend ~\%#=1'
      \ . s:rowName . ';\s*\|.\+$~ contains=stilCallTarget,stilCallHead,stilLineComment,stilDelimiter,stilVector'
syntax match stilCallHead contained display transparent /^\s*\%(Call\|Macro\)\>/ contains=stilStatement
unlet s:call s:first s:callName s:args
" Match complete references, vectors and scan shifts inside routine bodies.
let s:routineRef = '\%(W\%(aveformTable\)\=\|Call\|Macro\)\>\s*' . s:rowName . ';\s*'
let s:step = '\%([VC]\|Vector\|Condition\)\s*{'
let s:flat = s:step . s:row . '}\s*'
let s:scanStep = '\%(\h\w*\s*:\s*\)\=' . s:flat
" Finish dense single-line shifts and routines in chunks without a statement cutoff.
let s:scan = s:shift . '\s*{\s*' . s:RepeatBatches(s:scanStep) . '}\s*'
let s:item = '\%(' . s:flat . '\|' . s:scan . '\|' . s:routineRef . '\|' . s:comment . '\|' . s:note . '\s*\)\@>'
let s:routine = s:rowName . '{\s*' . s:RepeatBatches(s:item) . '}\s*'
call s:BatchRows('stilRoutine', s:routine, '@stilNames,stilRoutineBody')
" Routine bodies contain TOP, so attach scan rows to those scopes directly.
call s:BatchRows('stilScan', '\%(' . s:scan . '\|' . s:routineRef . '\)', 'TOP', '@stilRoutineScopes')
" A complete multiline body ends at its own brace even beyond synmaxcol.
" Limit lookahead to 16 items and 32 rows in each multiline shift.
let s:break = '\%(//.*\)\=\n\s*'
let s:wrap = '\%(' . s:break . '\)\='
let s:scanSpan = '\%(' . s:shift . '\s*{\s*' . s:break
      \ . '\%(' . s:scanStep . s:wrap . '\)\{1,32}}\s*\)\@>'
execute 'syntax match stilRoutineSpan contained transparent keepend ~\%#=1{\s*' . s:break
      \ . '\%(\%(' . s:item . '\|' . s:scanSpan . '\)' . s:wrap . '\)\{1,16}}~ contains=stilScanFields,stilFlatComment'
" Color unmatched braces on displayed lines without adding braces to @stilNames.
syntax region stilRoutineBrace contained display transparent matchgroup=stilDelimiter
      \ start=/[{}]/ end=/\ze.\|$/ containedin=stilRoutineSpan,stilScanFields,stilFlatVector
unlet s:routine s:routineRef s:step s:shift s:scan s:flat s:scanStep
unlet s:note s:break s:wrap s:scanSpan s:item
" Try ordinary vectors first. Integer operations and raw events are
" also safe when the entire unquoted vector fits on one line.
let s:inline = '\%([][A-Za-z0-9_=; \t.\\#%():+*?&|^<>~-]*\)\@>'
" Batch up to 32 vectors on replay. A hidden brace must end the batch
" so keepend resets the visible assignment before the next statement.
let s:visible = &l:synmaxcol ? '\%<' . &l:synmaxcol . 'c' : ''
" Keep /* inside a trailing line comment inert even beyond synmaxcol.
let s:rowEnd = '}\s*\%(//.*\)\='
" Leave line-leading or hidden semicolons to the full assignment rule.
" A split just after = is safe even beyond the limit. The next line
" still starts with data and stilTail can find its terminator.
let s:wrapLimit = &l:synmaxcol
      \ ? '\%(\%(//.*\)\=' . s:visible . '\n\|=\@1<=\n\|' . s:visible . s:comment . '\)'
      \ : s:separator
" A final complete offset is safe to replay with its outer vector.
" Require both closing braces for a block and use the timed row grammar.
let s:pair = '\h\w*\s*=[A-Za-z? \t]\+;\s*'
let s:offset = '@\s*\d\+\s*\%(' . s:pair . '\|{\s*\%(' . s:pair . '\)\{1,32}}\s*\)'
let s:rows = s:Wrapped(s:row, s:wrapLimit . '\%(\s*;\)\@!')
" Commit each wrapped vector so earlier rows do not stay on the
" regex stack while matching the rest of a full batch.
let s:next = s:visible . s:rowEnd . '\n\s*\%([VC]\|Vector\|Condition\)\s*{\%(' . s:rows . '\)\@>'
execute 'syntax match stilFlatVector contained transparent keepend `\%#=1{\%('
      \ . s:rows . '\%(' . s:offset . '\)\=\|' . s:inline . '\)\%(' . s:next . '\)\{0,31}' . s:rowEnd . '`'
      \ . ' contains=stilFlatContents,stilFlatHead,stilVectorStart,stilFlatComment'
unlet s:rows s:wrapLimit
" Keep DAC captures separate so ordinary vectors do not search for Cap.
syntax keyword stilStatement contained Cap
let s:next = s:visible . s:rowEnd . '\n\s*Cap\>\s*{' . s:row
execute 'syntax match stilCapture transparent keepend ~\%#=1\<Cap\>\s*{' . s:row
      \ . '\%(' . s:next . '\)\{0,15}' . s:rowEnd . '~'
      \ . ' contains=stilCaptureStart,stilFlatContents,stilFlatComment nextgroup=stilCapture skipwhite skipnl skipempty'
unlet s:next s:visible s:rowEnd
syntax match stilFlatComment contained display transparent +\%#=1//.*+ contains=stilLineComment
" End before a line containing just the closing brace and any trailer.
" Do not start an empty continuation at a column-one brace.
syntax region stilFlatContents contained display transparent start=/^\ze[^{}]/ end=/\ze\n\s*}/
      \ matchgroup=stilDelimiter start=/{/ end=/}/
      \ contains=stilName,stilString,stilNumber,stilDelimiter,stilAssignment,stilIntegerAssignment,stilTail,stilTimed,stilBlockComment,stilLineComment
syntax match stilVectorStart contained display transparent /^\s*\%([VC]\|Vector\|Condition\)\ze\s*{/ contains=stilStatement
syntax match stilCaptureStart contained display transparent /\s*\<Cap\>\ze\s*{/ contains=stilStatement
" End the first row's visible state even if Vim skipped an assignment
" operator or semicolon. The next row can begin with data or a new pin.
execute 'syntax match stilFlatHead contained display transparent keepend ~\%#=1{'
      \ . s:row . '$~ contains=stilFlatContents'
unlet s:run s:row s:inline
syntax cluster stilPayload contains=stilData,stilFlag,stilSubstitution,stilLineComment,stilBlockComment,
      \stilReadback,stilRawEvents,stilFormula
" Parentheses in pattern data delimit integer expressions. A nested pair
" must close before adjacent alphanumeric characters become data again.
syntax cluster stilFormulaTokens contains=@stilNames,stilOperator,stilFormula,stilSubstitution,
      \stilReadback,stilRawEvents,stilWFCLiteral,stilUnit,stilFunction,stilExpression
syntax match stilWFCLiteral contained transparent /\\w\s*[A-Za-z0-9]\+/ contains=stilFlag,stilData
execute 'syntax region stilFormula contained transparent matchgroup=stilOperator start=/(/ end=/)/ end=/\ze[;{}]/'
      \ . s:vectorEnd . ' contains=@stilFormulaTokens'
execute 'syntax region stilIntegerAssignment contained transparent matchgroup=stilOperator start=/:=/ end=/\ze[;}]/'
      \ . s:vectorEnd . ' contains=@stilFormulaTokens'
execute 'syntax region stilMultiData contained transparent matchgroup=stilDelimiter start=/{/ end=/}/' . s:recover
      \ . ' contains=@stilPayload,stilAnnotation,stilMultiRows'
" A new assignment, Ann or Include cannot be part of the preceding data.
" Check the punctuation after the name, skipping comments. Consume long
" alphanumeric data once when the previous semicolon was beyond synmaxcol.
" lc=2 also checks just after the */ of a multiline comment.
let s:restart = '\%(["''@]\|\h\%(\w*\)\@>' . s:boundedGap . '\%([.=[{"]\|:=\)\)~'
let s:afterComment = &l:synmaxcol ? ' end=~\%#=1\*/\ze\s*' . s:restart . 'lc=2' : ''
" A readback reference can itself start with a quote or include an index.
let s:restartAt = &l:synmaxcol ? '\%(' . s:readStart . '\)\@!' : ''
let s:assignmentEnd = ' end=~\%#=1^\ze' . s:restartAt . s:padding . s:restart . s:afterComment . s:pairEnd
unlet s:restartAt s:restart s:afterComment s:pairEnd
" Skip complete scan rows during replay. Keep operators, readbacks and
" the terminating semicolon in the surrounding assignment.
" Multi-bit values also allow internal semicolons. Leave a trailing
" Ann or ANN to the regular rule if its opener might follow below.
for [s:group, s:separatorChar] in [['stilPayload', ''], ['stilMulti', ';']]
  let s:bits = '\%([A-Za-z0-9#% \t' . s:separatorChar . ']*\)\@>'
  let s:scan = '\%([A-Za-z0-9#%\\]\)\@=' . s:bits . s:RepeatBatches('\\[wmjrlhd]' . s:bits)
  if s:group ==# 'stilMulti'
    let s:scan = '\%(.*\<A\%(nn\|NN\)\s*\%(//.*\)\=$\)\@!' . s:scan
  endif
  call s:BatchRows(s:group, s:scan, '@stilPayload')
endfor
unlet s:group s:separatorChar s:bits s:scan
" Only the visible lines need individual data and substitution matches.
syntax match stilData contained display /\%#=1[A-Za-z0-9]\+/
syntax match stilFlag contained display /\\\%([wmj]\|[rl]\d\+\)/
" A timing repeat takes a name. Vector repeats continue to take data.
execute 'syntax match stilSubwaveRepeat contained transparent ~\%#=1\\r\d\+'
      \ . s:boundedGap . s:substitute . '~ contains=stilFlag,@stilNames'
unlet s:substitute
execute 'syntax match stilFlag contained display #\\[rl]\ze' . s:gap . '(#'
" Only adjacent characters define the local base mapping (clause 21).
syntax match stilFlag contained display /\\[hd]/ nextgroup=stilWaveformChar
" A readback takes one name, including any selector, before data resumes.
" Consume the whole reference so a quoted semicolon cannot end the assignment.
syntax match stilFlag contained display /\\[CDESUWe]/
" The first name can touch its flag, so there is no word boundary there.
syntax region stilAttached contained transparent oneline matchgroup=stilFlag start=/\\[CDESUW]\ze\h/
      \ matchgroup=stilName end=/\h\w*/
let s:readName = '\%(\h\w*\|"\_[^"]*"\)' . s:suffix
let s:index = s:boundedGap . '-\=\d\+' . s:boundedGap
let s:readName .= '\%(' . s:boundedGap . '\[' . s:index . '\%(\.\.' . s:index . '\)\=]\)\='
execute 'syntax match stilReadback contained transparent !\%#=1\\[CDESUW]' . s:boundedGap . s:readName
      \ . '! contains=stilFlag,stilAttached,@stilNames,stilOperator'
if &l:synmaxcol
  execute 'syntax match stilReadback contained transparent ~\%#=1^' . s:readStart
        \ . '~ nextgroup=stilReadName skipwhite skipnl skipempty'
  execute 'syntax match stilReadName contained transparent !\%#=1' . s:boundedGap . s:readName
        \ . '! contains=@stilNames,stilOperator'
  execute 'syntax match stilReadback contained transparent ~\%#=1' . s:edge . '\%(=\s*\)\=\%(\\m\)\=\\[CDESUW]'
        \ . s:boundedGap . s:readName . '~ contains=@stilNames,stilOperator'
  unlet s:edge s:readStart
endif
unlet s:index s:readName s:boundedName s:suffix
" IEEE 1450.1 Table 13. Only the first contiguous event list is raw.
let s:raw = '[UDZNHhLlTtXxSs?]'
execute 'syntax match stilRawEvents contained transparent #\\e' . s:gap . s:raw . '\+#'
      \ . ' contains=stilFlag,stilEvent,stilLineComment,stilBlockComment'
execute 'syntax match stilEvent contained display #\%(\\e\)\@<=' . s:raw . '\+#'
syntax match stilSubstitution contained display /[#%]/
" A following operand distinguishes modulus from a parameter placeholder.
execute 'syntax match stilOperator contained display #%\ze' . s:gap . '["''(A-Za-z_0-9+-]#'
" Keep Ann below recovered scan regions in the match priority order.
syntax match stilStatement /\<Ann\>/ containedin=@stilStatementBodies,stilNestedInclude
      \ nextgroup=@stilAnnotations skipwhite skipnl skipempty
" Ann can also be three literal waveform characters.
execute 'syntax match stilStatement contained containedin=@stilCharacterBodies #\<Ann\>\ze' . s:gap . '{\*#'
      \ . ' nextgroup=@stilAnnotations skipwhite skipnl skipempty'
execute 'syntax match stilStatement #\<ANN\>\ze' . s:gap . '{\*#'
      \ . ' containedin=@stilStatementBodies,@stilCharacterBodies nextgroup=@stilAnnotations skipwhite skipnl skipempty'

" In IfNeed these words are block types and do not open their usual regions.
syntax keyword stilBlock contained SignalGroups Procedures MacroDefs Spec Selector
syntax keyword stilInclude contained UserKeywords UserFunctions
unlet s:name s:segment s:domain

syntax keyword stilTodo contained TODO FIXME XXX NOTE
" Beyond synmaxcol Vim can still find a literal /* but miss //.*.
" Catch the literal // there. Prefer the stateless match on visible text.
if &l:synmaxcol
  syntax region stilLineComment start=+//+ end=+$+ end=+^+ contains=stilTodo,@Spell
endif
syntax match stilLineComment +\%#=1//.*+ contains=stilTodo,@Spell
if &l:synmaxcol
  " Hand a hidden reference comment to the matching continuation below.
  " A literal opener can survive synmaxcol even when its keyword did not.
  " After that first line, protect pasted examples until the real closer.
  syntax region stilCommentTail contained transparent start=+^\%(\*/\)\@!\_.+ end=+\*/+me=s-1 contains=stilTodo,@Spell
  let s:refStart = '\%(^' . s:refHead . '\%(' . s:verbs . '\|Call\|Macro\)' . s:refTail
  " If whitespace crosses the limit, match a complete segment from
  " the last visible column. This also protects literal /* and {*.
  " Clause 6 includes both quotes in the 1024 character limit.
  let s:field = '\%(Title\|Source\)'
  let s:metaTail = '\_[^"]\{0,1022}"\%(' . s:boundedGap . '[.;]\)\@='
  " Require a pending field or dot. A hidden closing quote followed by
  " Source "../tool" can otherwise look like a new segment ending in a dot.
  let s:pending = '\%(\%(\<' . s:field . '\>\|\.\)\_s*\)\@<='
  let s:byGap = '~\%#=1\%' . &l:synmaxcol . 'c\%(\s\+\)\@>\zs'
        \ . '\%(\%(Header\s*{\s*\)\=' . s:field . '\>\|' . s:pending . '\|\%(\*/\s*\)\@<=\)'
        \ . s:padding . '"' . s:metaTail . '~'
  let s:leadComment = s:comment . s:padding . '\%(\.' . s:padding . '\)\=\%>' . &l:synmaxcol . 'c'
  let s:byComment = '~\%#=1\%(/\*\)\@=\%(' . s:pending . '\|\%("\_s*\)\@<=\)\@='
        \ . s:leadComment . '"' . s:metaTail . '~'
  unlet s:pending
  " Otherwise check for the field before parsing earlier statements.
  " Date has no embedded newline in either edition.
  let s:pieces = s:RepeatBatches('\%(' . s:comment . '\|"[^"]*"\s*\|\.\s*\)')
  let s:head = '\%(\%(\<' . s:field . '\>.*\n\)\@<=\)\@=\%(^' . s:refHead
        \ . s:field . '\>\s*' . s:pieces
  let s:quote = '\%>' . &l:synmaxcol . 'c"[^"]*'
  " The field and hidden quote can share a row. On separate rows,
  " distinguish a pending segment from an already open string.
  let s:segments = [s:head . s:quote . '\n\)\@<=',
        \ '\%(^' . s:head . '\%(//.*\)\=\n\)\@<=\s*' . s:pieces . s:quote . '\n\)\@<=',
        \ '\%(^' . s:head . '/\*\%(.*\*/\)\@!.*\n\)\@<=\%(.\{-}\*/\s*\)\@>' . s:pieces . s:quote . '\n\)\@<=',
        \ '\%(^' . s:head . '"[^"]*\n\)\@<=[^"]*\%("\s*' . s:pieces . s:quote . '\)\=\n\)\@<=']
  unlet s:field s:head s:quote s:pieces
  " A hidden quote can also turn a literal comment marker into name text.
  let s:metaEnds = ''
  let s:metadata = []
  for s:metaPart in s:segments
    let s:prefix = '~\%#=1^' . s:longRow . '\%(' . s:metaPart . '\)\@='
    let s:metaEnds .= ' end=' . s:prefix . '\%(' . s:metaTail . '\)\@=~'
    call add(s:metadata, s:prefix . s:metaTail . '~')
  endfor
  unlet s:segments s:metaPart s:metaTail
  let s:ends = s:metaEnds
  for s:prefix in [s:refStart] + map(copy(s:commentTargets), 'v:val[0]')
    let s:ends .= ' end=~\%#=1^' . s:hasComment . s:prefix . s:refComment . '~'
  endfor
  for s:prefix in [s:refStart, s:scanQuote, s:cellPrefix, s:pinPrefix]
    let s:ends .= ' end=~\%#=1^' . s:hasQuote . s:prefix . '\%>' . &l:synmaxcol . 'c"[^"]*\n\)\@<=~'
  endfor
  let s:ends .= ' end=~\%#=1^' . s:exprComment . '~ end=~\%#=1^' . s:exprQuote . '~'
  execute 'syntax region stilBlockComment matchgroup=stilBlockComment start=+/\*+ end=+\*/+'
        \ . s:ends . ' contains=stilTodo,@Spell,stilCommentTail'
  unlet s:refStart s:prefix s:ends s:scanQuote s:cellPrefix s:pinPrefix
  " Inside a cell, a hidden field may own the comment or a quoted /*.
  " Hand off on the first newline. Define this before stilNestedInclude
  " so a leading comment after IfNeed still belongs to the Include.
  execute 'syntax region stilCellComment contained transparent keepend start=+/\*+ end=+\*/+'
        \ . ' end=~\%#=1^' . s:pinComment . '~ end=~\%#=1^' . s:pinQuote . '~ contains=stilBlockComment'
  " For visible openers let the ordinary comment span all pasted text.
  execute 'syntax match stilCellComment contained transparent +\%<' . (&l:synmaxcol+1) . 'c/\*+ contains=stilBlockComment'
else
  syntax region stilBlockComment start=+/\*+ end=+\*/+ contains=stilTodo,@Spell
endif
" Adjacent block comments create false // candidates at each boundary.
" Commit the first terminator of each comment and cap the regex stack.
syntax match stilBlockComment +\%#=1\%(\%(/\*.\{-}\*/\)\@>\)\{2,128}+ contains=stilTodo,@Spell

if &l:synmaxcol
  " Win ties with standalone comments. Only the leading gap can contain
  " real comments. A literal /* on a continuation line is string text.
  execute 'syntax match stilString ' . s:byGap
  unlet s:byGap
  execute 'syntax match stilHeaderGap contained keepend ~\%#=1' . s:leadComment
        \ . '\ze"~ contains=stilBlockComment,stilDelimiter'
  execute 'syntax match stilString keepend ' . s:byComment . ' contains=stilHeaderGap'
  unlet s:byComment s:leadComment
endif

" A comment in column one can be the first token after a raw-event flag.
if &l:synmaxcol
  " Test the preceding line for a hidden \e before scanning comments.
  execute 'syntax match stilRawEvents contained transparent ~\%#=1^\%(' . s:rawStart . '\)\@='
        \ . s:boundedGap . s:raw . '\+~'
        \ . ' contains=stilEvent,stilLineComment,stilBlockComment'
  unlet s:rawStart
endif
unlet s:raw

" Start before the gap so a hidden radix still selects waveform characters.
" Keep the terminator ahead of any following multiline comment or Ann.
syntax keyword stilProperty Base containedin=stilSignalFields nextgroup=stilBaseMapping skipnl skipempty
let s:characters = s:RepeatBatches('\%([A-Za-z0-9]\+\)\@>' . s:boundedGap) . ';'
let s:base = s:boundedGap . '\%(Hex\|Dec\)\>' . s:boundedGap . s:characters
let s:baseTokens = '~ contains=stilRadix,stilBaseComment,stilBaseLine'
execute 'syntax match stilBaseMapping contained transparent keepend ~\%#=1' . s:base . s:baseTokens
if &l:synmaxcol
  " A comment can hide Base itself. Check the previous byte before
  " scanning the prefix and prefer this match over a standalone comment.
  execute 'syntax match stilBaseLead transparent keepend ~\%#=1\%(^\|[;{]\@1<=\)\@='
        \ . s:padding . '\<Base\>\%>' . &l:synmaxcol . 'c' . s:base . s:baseTokens . ',stilProperty'
  " A preceding event or reference can skip whitespace past the start
  " of Base. Recover the list only after a radix outside quoted text.
  let s:prior = s:HiddenTerminator('B', '\%(.*\<Base\>\)\@=', max([0, &l:synmaxcol - len('Base')]))
        \ . '\%(\<B\)\@1<=ase\>' . s:padding . '\%(Hex\|Dec\)\>' . s:padding
        \ . '[ A-Za-z0-9\t]*\%(//.*\)\=\n\)\@<='
  " Test the preceding line before following a long run of words.
  execute 'syntax match stilBaseTail transparent keepend ~\%#=1^\%(\s*[A-Za-z0-9]\)\@='
        \ . '\%(' . s:prior . '\)\@=\s*' . s:characters . '~ contains=stilWaveformChar,stilBaseComment,stilBaseLine'
  unlet s:prior
endif
" A complete mapping with optional alignment needs no label or block searches.
syntax cluster stilDeclarationTokens add=stilBaseAttributes
syntax cluster stilGroupTokens add=stilBaseAttributes
execute 'syntax match stilBaseAttributes contained transparent keepend ~\%#=1{\s*Base\>'
      \ . s:base . '\_s*\%(Alignment\s\+\%(MSB\|LSB\)\s*;\s*\)\=}~'
      \ . ' contains=stilProperty,stilConstant,stilBaseLead'
unlet s:base s:baseTokens s:characters
" Bound split comments separately so they cannot inherit the mapping's end.
let s:baseComment = '\%(\s*/\*\_.\{-}\*/\)\@>'
execute 'syntax match stilBaseComment contained transparent keepend ~\%#=1\%(\s\@1<!\)\@='
      \ . s:baseComment . s:RepeatBatches(s:baseComment) . '~ contains=stilBlockComment'
unlet s:baseComment
syntax match stilBaseLine contained transparent keepend +\%#=1//.*+ contains=stilLineComment
syntax region stilRadix contained transparent matchgroup=stilConstant start=/Hex/ start=/Dec/
      \ matchgroup=NONE end=/;/ contains=stilWaveformChar,stilBaseComment,stilBaseLine

" Match the extension declaration together. The version or either brace
" may be beyond synmaxcol. Skip braces in comments, strings and Ann.
syntax match stilBlock /\<STIL\>/
let s:plain = '\%(\_[^/{}"]*\)\@>'
let s:fields = s:plain . s:RepeatBatches('\%(' . s:gapToken . '\|"\_[^"]*"\|{\*\_.\{-}\*}\)' . s:plain)
let s:version = 'STIL\>' . s:boundedGap . '\d\+\.\d\+' . s:boundedGap . '{' . s:fields . '}\='
" A leading comment may hide STIL itself. Only check such prefixes when
" a column limit is in force. Define after comments to win at column one.
let s:lead = '\<'
if &l:synmaxcol
  let s:lead = '\%(\<\|^\%(\s*\)\@>' . s:RepeatBatches('\%(/\*\_.\{-}\*/\s*\)\@>') . '\)'
  " A hidden quote can close an earlier value. If recovery would cross
  " a brace, require a complete list suffix after the apparent string.
  let s:prior = s:HiddenTerminator('"', '', 0) . '[^"]*\n\)\@<!'
  let s:hidden = s:HiddenTerminator('"', s:prior) . '[^"]*\n\)\@<='
  execute 'syntax region stilExtensionQuote contained transparent matchgroup=stilString'
        \ . ' start=~\%#=1^' . s:hidden . '\_[^"}]*\%("\|}[^"{]*"\ze' . s:fields . '}\)~ end=/\ze.\|$/'
  " A new statement can immediately follow the closing half of another
  " wrapped reference. Its hidden quote still starts a new segment.
  let s:reference = '\%(\s*\%(W\|WaveformTable\|ScanChain\|Goto\|Call\|Macro\)\>\)\@='
  let s:joined .= '\|' . s:HiddenTerminator('"', s:reference) . '[^"]*\n\)\@<='
  unlet s:reference
  execute 'syntax region stilInheritQuote contained transparent matchgroup=stilString'
        \ . ' start=~\%#=1^\%(' . s:hidden . '\|' . s:joined . '\)\@=\_[^"]*"~ end=/\ze.\|$/'
  unlet s:prior s:hidden s:joined
endif
execute 'syntax match stilExtensions transparent ~\%#=1' . s:lead . s:version
      \ . '~ contains=stilNumber,stilName,stilRevision,stilRoutineBrace,stilString,stilExtensionQuote,@stilTrivia'
syntax keyword stilBlock contained containedin=stilExtensions STIL
syntax keyword stilProperty contained containedin=stilExtensions Extension Design TRC DCLevels CTL CTLMode AMD
syntax match stilRevision contained /\<P\%(7\|\d\{4}\%(\.\d\+\)\=\)\>/
unlet s:lead s:version s:plain s:fields s:gapToken

" A complete subwaveform can also begin with a comment at column one.
call s:BatchRows('stilSubwave', s:definition, '@stilSubwaveItems')
unlet s:definition
" Define after comments so a continuation can begin with /* at column one.
" Only the literal = gets an operator group. A recovered start must
" leave the first byte for the payload, even without indentation.
execute 'syntax region stilAssignment contained transparent' . s:assignmentStart
      \ . ' matchgroup=stilOperator start=/=/ end=/;/ end=/\ze{/ end=/\ze}/'
      \ . s:assignmentEnd . s:vectorEnd . ' contains=@stilPayload,stilPayloadRows,stilFormulaTail'
if &l:synmaxcol
  execute 'syntax region stilFormulaTail contained transparent start=' . s:formulaStart
        \ . ' matchgroup=stilOperator end=/)/ end=/\ze[;{}]/ contains=@stilFormulaTokens'
  unlet s:formulaStart
endif
let s:blockEnd = ' end=/}/' . s:recover . ' contains=@stilNames,stilExpression,stilTimedValue,stilTimedTail'
let s:valueEnd = ' end=/;/ end=/\ze}/' . s:assignmentEnd . ' contains=stilEvent,stilEventSlash,@stilTrivia'
execute 'syntax region stilTimedValue contained transparent' . s:assignmentStart
      \ . ' matchgroup=stilOperator start=/=/' . s:recover . s:valueEnd
" Define after stilAssignment so a column-one = after a hidden offset
" selects events. Comments and whitespace may separate @ from its time.
execute 'syntax region stilTimed contained transparent' . s:timedStart
      \ . ' matchgroup=stilOperator start=/@/ matchgroup=NONE end=/\ze[={};]/'
      \ . s:recover . s:timedEnd . ' contains=@stilNames,stilExpression nextgroup=stilTimedBlock,stilTimedValue,stilTimedWrap'
unlet s:timedStart s:timedEnd
" When both { and = were hidden, restore the block around its value.
execute 'syntax region stilTimedBlock contained transparent' . s:blockStart . ' matchgroup=stilDelimiter start=/{/' . s:blockEnd
unlet s:assignmentStart s:assignmentEnd s:blockStart
" Defer complete offset rows during replay, including @ in column one.
call s:BatchRows('stilTimed', s:offset, 'stilTimed,stilLineComment')
syntax cluster stilVectorTokens add=stilTimedRows
unlet s:pair s:offset
" Match through the semicolon once, even when it starts the next line.
let s:dataRun = '\%([ \tA-Za-z0-9\\%#]*\)\@>'
execute 'syntax match stilTail contained transparent keepend ~\%#=1^'
      \ . s:Wrapped(s:dataRun, s:separator) . ';~ contains=@stilPayload,stilTailEnd'
syntax region stilTailEnd contained display transparent matchgroup=stilOperator start=/;/ end=/\ze.\|$/
" Take priority over stilTail when the operand starts a data-like row.
" Clause 10 allows Include at statement positions inside other blocks.
" Require a filename so Include can still be literal waveform characters.
execute 'syntax region stilNestedInclude transparent' . s:includeStart . ' matchgroup=stilInclude'
      \ . ' start=#\<Include\>\ze' . s:gap . '"# matchgroup=NONE end=#;#' . s:includeEnd
      \ . ' containedin=@stilStatementBodies,@stilCharacterBodies'
      \ . ' contains=stilString,stilDelimiter,stilInclude,stilBlock,stilLineComment,stilBlockComment'
unlet s:includeStart s:includeEnd
" Restore the list before a comment at column one can take priority.
if &l:synmaxcol
  execute 'syntax region stilNameList transparent' . s:userStart . s:userGap . s:listEnds
  execute 'syntax region stilDeclarations contained transparent' . s:splitList
        \ . ' matchgroup=stilDelimiter' . s:declarationsEnd
  execute 'syntax region stilGroupBody contained transparent' . s:splitGroup
        \ . ' matchgroup=stilDelimiter' . s:groupBodyEnd
  execute 'syntax region stilDeclarations transparent' . s:declarationsStart
        \ . ' matchgroup=stilDelimiter' . s:declarationsEnd
  execute 'syntax region stilGroupBody transparent' . s:groupBodyStart
        \ . ' matchgroup=stilDelimiter' . s:groupBodyEnd
  " Restore pending names before a comment starting at column one.
  for s:pending in ['stilReference', 'stilCallTarget']
    execute 'syntax match ' . s:pending . ' contained transparent /\./ contains=stilDelimiter'
          \ . ' nextgroup=@' . s:pending . ' skipwhite skipnl skipempty'
  endfor
  " A split domain can introduce a definition. Reuse its normal header
  " and leave a leading terminator or Selector body to the correct rule.
  execute 'syntax region stilSpecResume contained transparent start=/[^;{]/rs=s' . s:specTail
  execute 'syntax region stilGroupsResume contained transparent start=/[^;]/rs=s' . s:groupsTail
  execute 'syntax region stilRoutinesResume contained transparent start=/[^;]/rs=s' . s:routinesTail
  for [s:verb, s:pending] in [[s:verbs, '@stilReference'], ['Call\|Macro', '@stilCallTarget'],
        \ ['Selector\|Spec', 'stilSpecResume,stilSpecBody'], ['SignalGroups', 'stilGroupsResume'],
        \ ['Procedures\|MacroDefs', 'stilRoutinesResume']]
    let s:next = ' nextgroup=' . s:pending . ' skipwhite skipnl skipempty'
    " A complete name followed by a semicolon needs only @stilReference.
    let s:guard = s:pending[0] ==# '@' ? '' : '\%(\s*\h\w*\s*;\)\@!'
    " Reject rows without this keyword before replaying earlier statements.
    let s:hint = '\%(\%(\<\%(' . s:verb . '\)\>.*\n\)\@<=\)\@='
    let s:ref = s:refHead . '\%(' . s:verb . '\)' . s:refTail
    let s:match = 'syntax match stilPending transparent ~\%#=1'
    execute s:match . '^' . s:longRow . s:guard . s:hint . '\%(^' . s:ref . '\%(//.*\)\=\n\)\@<=~' . s:next
    " A hidden opening quote can leave an apparent statement or a
    " semicolon on the next line. Resume after its closing quote.
    " Only restore the enclosing domain if the keyword was hidden too.
    " A visible header already owns the closing brace or semicolon.
    let s:keyword = empty(s:guard) ? '' : '\%>' . &l:synmaxcol . 'c'
    let s:prefix = s:hint . '\%(^' . s:refHead . s:keyword . '\%(' . s:verb . '\)' . s:refTail
    " Test the opener before searching up to one quoted segment ahead.
    " Include a hidden trailing dot so nextgroup can reach its suffix.
    execute 'syntax match stilString ~\%#=1^' . s:hasQuote . '\%(' . s:prefix
          \ . '\%>' . &l:synmaxcol . 'c"[^"]*\n\)\@<=\)\@=\_[^"]\{0,1023}'
          \ . '\%(\%>' . &l:synmaxcol . 'c"\s*\.\s*\n\|"\)~' . s:next
    call add(s:commentTargets, [s:prefix, s:pending])
  endfor
  for [s:prefix, s:pending] in s:commentTargets
    let s:next = ' nextgroup=' . s:pending . ' skipwhite skipnl skipempty'
    " Carry the pending group to the first closer, however many rows away.
    " A closer in column one overlaps the region start and needs a match.
    let s:open = s:hasComment . s:prefix . s:refComment
    execute 'syntax region stilBlockComment start=~\%#=1^' . s:open
          \ . '\%(\*/\)\@!\_.~ end=+\*/+ contains=stilTodo,@Spell' . s:next
    execute 'syntax match stilBlockComment ~\%#=1^\%(\*/\)\@=' . s:open . '\*/~' . s:next
  endfor
  unlet s:commentTargets s:firstClose s:refComment s:ref s:refHead s:refTail s:verbs s:verb s:pending s:guard s:keyword s:hint
  unlet s:next s:match s:prefix s:open s:hasComment s:hasQuote
  execute 'syntax region stilTermination contained transparent' . s:splitList . s:splitTerm . s:termEnd
  execute 'syntax region stilTermination transparent' . s:termStart . s:termEnd
  execute 'syntax region stilAttributes contained transparent' . s:lostEntry . s:attributeEnd
  " Vim can retain nextgroup even when it missed the surrounding PatList.
  syntax cluster stilTermination add=stilTermList
  execute 'syntax region stilTermList transparent' . s:lostList . ' matchgroup=stilDelimiter' . s:declarationsEnd
  unlet s:splitList s:splitGroup s:splitTerm s:termStart s:lostEntry s:lostList
  unlet s:declarationsStart s:groupBodyStart
  unlet s:userStart s:userGap
endif
unlet s:listEnds s:groupBodyEnd s:attributeEnd
" Multi-bit and timed continuations take priority over a single data row.
if &l:synmaxcol
  execute 'syntax region stilMultiData contained transparent' . s:Resume(s:multi)
        \ . s:multiGap . ' matchgroup=stilDelimiter end=/}/' . s:recover . ' contains=@stilPayload,stilAnnotation,stilMultiRows'
  unlet s:multi s:multiGap
  execute 'syntax region stilTimedTail contained transparent' . s:Resume(s:single)
        \ . ' matchgroup=stilOperator' . s:valueEnd
  execute 'syntax region stilTimedWrap contained transparent' . s:Resume(s:timedOpen)
        \ . ' matchgroup=stilDelimiter' . s:blockEnd
  syntax cluster stilVectorTokens add=stilTimedTail,stilTimedWrap
  unlet s:single s:timedOpen
endif
unlet s:separator s:blockEnd s:valueEnd s:groupsTail s:specTail s:routinesTail
if &l:synmaxcol
  " A literal opener past the limit can outlive its scan header. Hand
  " off once on the next row. Shield examples in an existing annotation.
  syntax region stilNoteTail contained transparent extend start=+^\%(\*}\)\@!\_.+ end=+\*}+me=s-1 contains=stilTodo,@Spell
  let s:ends = s:metaEnds
  unlet s:metaEnds
  let s:fields = ' contains=stilTodo,@Spell,stilPragmaTail'
  for [s:open, s:pending] in s:noteTargets
    let s:ends .= ' end=~\%#=1^' . s:open . '~'
  endfor
  execute 'syntax region stilAnnotation keepend start=/{\*/ end=/\*}/' . s:ends . s:fields . ',stilNoteTail'
  for [s:open, s:pending] in s:noteTargets
    let s:next = ' nextgroup=' . s:pending . ' skipwhite skipnl skipempty'
    execute 'syntax region stilAnnotation keepend start=~\%#=1^' . s:open
          \ . '\%(\*}\)\@!\_.~ end=/\*}/' . s:fields . s:next
    execute 'syntax match stilAnnotation ~\%#=1^\%(\*}\)\@=' . s:open . '\*}~' . s:next
  endfor
  unlet s:open s:pending s:next s:noteTargets s:ends s:fields
else
  syntax region stilAnnotation keepend start=/{\*/ end=/\*}/ contains=stilTodo,@Spell
endif
syntax cluster stilPragmaFields contains=stilPragma,stilPragmaOption,stilPragmaString
syntax region stilAnnotation keepend start=/{\*\ze\_s*TESSENT_PRAGMA\>/ end=/\*}/ contains=@stilPragmaFields
syntax cluster stilAfterPragma contains=stilPragmaKind
let s:kind = '\<\%(annotation\|bit_annotation\|variable\|bit_variable\|pattern_set\|vector_set'
      \ . '\|icl_checksum\|boundary_scan\|boundary_scan_bit\|ssn_mapping\|procedure\|simulation_only\)\>'
let s:option = '\%(^\|\s\@<=\)-\h\w*'
syntax match stilPragma contained /\<TESSENT_PRAGMA\>/ nextgroup=@stilAfterPragma skipwhite skipnl skipempty
execute 'syntax match stilPragmaKind contained ~' . s:kind . '~'
execute 'syntax match stilPragmaOption contained display ~' . s:option . '~'
" Replay only complete option rows. An asterisk may end the annotation
" and an unmatched quote changes the meaning of the following line.
let s:run = '\%([^"*]*\)\@>'
let s:optionRow = '-\h' . s:run . '\%("[^"*]*"' . s:run . '\)\{0,16}\%($\)\@='
call s:BatchRows('stilOption', s:optionRow, 'stilPragma,stilPragmaOption,stilPragmaString')
syntax cluster stilPragmaFields add=stilOptionRows
unlet s:run s:optionRow
if &l:synmaxcol
  " Vim can find a hidden literal {* but miss the marker lookahead.
  " Recover only in ordinary annotation text, after an unclosed opener.
  let s:open = '~\%#=1^\%(' . s:HiddenTerminator('{', '\%(.*{\*\)\@=') . '\*\s*'
  execute 'syntax region stilPragmaTail contained transparent keepend'
        \ . ' start=' . s:open . 'TESSENT_PRAGMA\>.*\n\)\@<=\)\@=~'
        \ . ' start=' . s:open . '\n\)\@<=\)\@=\ze\_s*TESSENT_PRAGMA\>~'
        \ . ' end=/\*}/ contains=@stilPragmaFields,stilPragmaHidden'
  " A marker after long indentation can be invisible even when {* is
  " visible. Pass the next line to the same rules as a visible marker.
  " Option rows cannot start a kind. Skip the lookbehind there.
  execute 'syntax match stilPragmaHead contained transparent ~\%#=1^\%(\s*-\)\@!\%(\%(^\|{\*\)\s*\%>'
        \ . &l:synmaxcol . 'cTESSENT_PRAGMA\s*\n\)\@<=~'
        \ . ' nextgroup=@stilAfterPragma skipwhite skipnl skipempty'
  " synmaxcol counts bytes. The last byte may fall inside a character.
  let s:edge = '\%#=1\%<' . (&l:synmaxcol + 1) . 'c\%(.\%>' . &l:synmaxcol . 'c\)\@='
  " Count the last column with the hidden suffix. Complete pairs leave
  " the current state unchanged. One extra quote starts or ends a value.
  let s:run = '\%([^"]*\)\@>'
  let s:odd = s:run . s:RepeatBatches('"' . s:run . '"' . s:run) . '"' . s:run
  let s:quote = '~\%#=1\%<' . &l:synmaxcol . 'c"~'
  let s:toggle = '~' . s:edge . s:odd . '$~'
  execute 'syntax region stilPragmaString contained transparent start=' . s:quote
        \ . ' end=' . s:quote . ' start=' . s:toggle . ' end=' . s:toggle . ' contains=NONE'
  " Define this after stilOptionRows so an open value takes precedence
  " over a batch of option-like text. Count from the original marker.
  execute 'syntax region stilPragmaHidden contained transparent'
        \ . ' start=' . s:open . 'TESSENT_PRAGMA\>' . s:odd . '\n\)\@<=\)\@=~'
        \ . ' end=' . s:quote . ' end=' . s:toggle . ' contains=NONE'
  " If a field spans the last column, Vim skips the toggle at that
  " column. Keep the field's color and start the value immediately
  " after it, but only for an odd number of quotes in the suffix.
  syntax cluster stilPragmaFields add=stilPragmaHead,stilPragmaWrap
  syntax cluster stilAfterPragma add=stilPragmaString,stilPragmaKindWrap,stilPragmaWrap
  for [s:group, s:token] in [['stilPragma', '\<TESSENT_PRAGMA\>'], ['stilPragmaKind', s:kind],
        \ ['stilPragmaOption', s:option]]
    let s:wrap = s:group ==# 'stilPragmaKind' ? 'stilPragmaKindWrap' : 'stilPragmaWrap'
    execute 'syntax region ' . s:wrap . ' contained transparent matchgroup=' . s:group
          \ . ' start=~\%#=1' . s:token . '\%>' . &l:synmaxcol . 'c\ze' . s:odd . '$~'
          \ . ' matchgroup=NONE end=' . s:quote . ' end=' . s:toggle . ' contains=NONE'
  endfor
  unlet s:edge s:quote s:run s:toggle s:open s:odd s:group s:token s:wrap
else
  syntax region stilPragmaString contained transparent start=/"/ end=/"/ contains=NONE
endif
unlet s:kind s:option
" Keep ordinary annotation regions active across short records so
" a quoted option on the first line still protects the second.
syntax cluster stilAnnotations contains=stilAnnotation,stilAnnotationRun,stilWrappedRun
let s:wrapped = '{\*[^*]*\%(\n[^*]*\)\{1,3}\*}'
let s:nextNote = '\%(\s*\n\s*A\%(nn\|NN\)\s*'
execute 'syntax match stilWrappedRun contained transparent ~\%#=1' . s:wrapped
      \ . s:nextNote . s:wrapped . '\)\{1,31}~ contains=stilAnnHead,stilAnnotation'
syntax match stilAnnHead contained display transparent /^\s*A\%(nn\|NN\)\>/ contains=stilStatement
" Commit the first *} of each single-line record, including those with
" asterisks in the text. Only displayed lines need their individual roles.
execute 'syntax match stilAnnotationRun contained transparent keepend ~\%#=1' . s:inlineNote
      \ . s:nextNote . s:inlineNote . '\)\{1,63}~ contains=stilAnnotationLine'
syntax match stilAnnotationLine contained display transparent keepend /.\+$/ contains=stilStatement,stilAnnotation
unlet s:wrapped s:nextNote
execute 'syntax region stilCellPins contained transparent matchgroup=stilProperty'
      \ . ' start=#\<Cell\%(In\|Out\)\>\ze' . s:gap . '[!"A-Za-z_]#'
      \ . ' matchgroup=NONE end=/;/ end=/\ze}/' . s:pinEnd
      \ . ' contains=@stilNames,stilOperator,stilCellComment,stilInheritQuote'
" A comment or annotation in column one can be the first visible part
" of a second vector. Establish its parent before matching that text.
if &l:synmaxcol
  execute 'syntax region stilVector transparent' . s:Resume(s:nextVector)
        \ . ' matchgroup=stilDelimiter end=/}/' . s:vectorEnd . ' contains=@stilVectorTokens'
  unlet s:nextVector
  " Restore directly after a hidden header or via nextgroup after a
  " multiline comment or annotation. Both use the normal pin rules.
  execute 'syntax region stilCell transparent' . s:cellStart . s:cellEnd . ',stilInheritQuote'
  execute 'syntax region stilCell contained transparent start=/[^}]/rs=s' . s:cellEnd
  " Resume the pin before its comment and count a column-one */
  " as the entire remaining comment.
  execute 'syntax region stilBlockComment contained start=~\%#=1^' . s:pinComment
        \ . '\%(\*/\)\@!\_.~ end=+\*/+ contains=stilTodo,@Spell'
  execute 'syntax match stilBlockComment contained ~\%#=1^\%(\*/\)\@=' . s:pinComment . '\*/~'
  execute 'syntax region stilCellPins contained transparent' . s:innerPin
        \ . ' start=~\%#=1^' . s:pinComment . '\_.~rs=s'
        \ . ' end=/;/ end=/\ze}/' . s:pinEnd . ' contains=@stilNames,stilOperator,stilInheritQuote'
  unlet s:innerPin s:pinComment s:pinQuote
  let s:pinEnd = ' end=/;/ end=/\ze}/' . s:pinEnd
        \ . ' contains=@stilNames,stilOperator,stilInheritQuote nextgroup=stilCell skipwhite skipnl skipempty'
  execute 'syntax region stilPinResume transparent' . s:pinStart . s:pinEnd
  execute 'syntax region stilPinResume contained transparent start=/[^}]/rs=s' . s:pinEnd
  " Displaying a line up to synmaxcol can discard an outer comment,
  " annotation or quote. A bare closer after sample pin rows identifies it.
  let s:part = '\%([^*"{}/;]*\)\@>'
  let s:sample = '~\%#=1^' . s:longRow . '\%(\s*Cell[IO]\)\@=' . s:hasCell
        \ . '\%(\%(\s*Cell\%(In\|Out\)\>' . s:part . s:RepeatBatches('"[^"]*"' . s:part)
        \ . ';\s*\n\)\@>\)\{1,1024}\s*'
  execute 'syntax match stilBlockComment ' . s:sample . '\*/~ contains=stilTodo,@Spell'
  execute 'syntax match stilAnnotation ' . s:sample . '\*}~ contains=stilTodo,@Spell'
  execute 'syntax match stilString ' . s:sample . '"\ze\s*;~'
  " A standalone block after the closer cannot belong to a pin
  " definition. Prefer the end of a pasted example to a pending pin.
  let s:sample = '~\%#=1^' . s:longRow . '\%(\s*\*\)\@=' . s:hasCell . '\s*\zs'
  execute 'syntax match stilBlockComment ' . s:sample . '\*/\ze[^{}"]*{\*\@!~'
  execute 'syntax match stilAnnotation ' . s:sample . '\*}\ze[^{}"]*{\*\@!~'
  unlet s:hasCell s:part s:sample s:longRow s:cellStart s:pinStart
endif
unlet s:cellEnd s:pinEnd

if &l:synmaxcol
  " Resume before a leading comment can take precedence. A hidden /*
  " can be a comment opener or part of an unfinished quoted name.
  execute 'syntax region stilBlockComment contained start=~\%#=1^' . s:exprComment
        \ . '\%(\*/\)\@!\_.~ end=+\*/+ contains=stilTodo,@Spell'
  execute 'syntax match stilBlockComment contained ~\%#=1^\%(\*/\)\@=' . s:exprComment . '\*/~'
  " After Vim discards the parent at the column limit, a hidden
  " closer can still select an event or the next assignment.
  execute 'syntax match stilExprTail transparent ~\%#=1^\%(' . s:exprStart . '\)\@=\ze'
        \ . s:boundedGap . '\%([A-Za-z?][A-Za-z? \t/]*;\|==\@!\)~ nextgroup=@stilEvent,stilAssignment skipwhite skipnl skipempty'
  syntax match stilExprTail transparent /'\zs\ze==\@!/ms=s,lc=1 nextgroup=stilAssignment
  execute 'syntax match stilBlockComment ~\%#=1^\%(\*/\)\@=' . s:exprStart . '\*/~'
  execute 'syntax region stilExpression' . s:exprResume . s:exprEnd
        \ . ' contains=@stilExprTokens,stilInheritQuote nextgroup=@stilEvent skipwhite skipnl skipempty'
  execute 'syntax region stilWaveTime contained' . s:exprResume . ' contains=@stilExprTokens,stilInheritQuote'
  " A closing apostrophe in column one is the entire visible region.
  execute 'syntax region stilExpression' . s:exprClose . ' nextgroup=@stilEvent skipwhite skipnl skipempty'
  execute 'syntax region stilWaveTime contained' . s:exprClose
  " A contraction inside the string must outrank expression recovery.
  for s:pattern in s:metadata
    execute 'syntax match stilString ' . s:pattern
  endfor
  unlet s:metadata s:pattern
  unlet s:exprClose s:exprResume s:exprStart s:exprComment s:exprQuote
endif
unlet s:exprEnd
" A cell at column one can look like IddqTestPoint or ScanEnable.
" Give the previous line's scan keyword priority over those extensions.
execute 'syntax region stilCells transparent' . s:scanStart . ' matchgroup=stilProperty start=/\<ScanCells\>/'
      \ . ' matchgroup=NONE end=/[;}]/ end=/\ze\<Pseudo\>/' . s:scanEnd
      \ . ' contains=stilScanNameRows,stilInheritQuote,@stilNames'
" A restart inside a distant comment or incomplete pattern has no parent
" list. Release it at a stray comment end or a new block such as V {.
execute 'syntax region stilCellList transparent' . s:recordStart . ' matchgroup=stilProperty start=~\<ScanCells\>\ze'
      \ . s:gap . s:notes . '{\*\@!~ matchgroup=NONE end=/}/'
      \ . ' end=~^\ze\s*\%(\*/\|\h\w*\s*{\*\@!\)~'
      \ . s:recordEnd . ' contains=stilScanRecordRows,stilInheritQuote,@stilNames'
if &l:synmaxcol
  " After a hidden comment, let a brace (possibly after ANN) take
  " priority over an ordinary list. A braced list ends only at }.
  execute 'syntax region stilScanResume contained transparent start=/\%(Pseudo\>\)\@![^;{}[:space:]]/rs=s end=/[;}]/ end=/\ze\<Pseudo\>/'
        \ . s:scanEnd . ' contains=stilScanNameRows,stilInheritQuote,stilOperator,@stilNames'
  syntax cluster stilStatementBodies add=stilScanBrace,stilRecordResume
  " Keep long annotation text off the regex stack and stop at the first *}.
  let s:scanNotes = s:RepeatBatches('A\%(nn\|NN\)\>' . s:boundedGap . '\%({\*\_.\{-}\*}\)\@>' . s:boundedGap)
  " Look ahead to the brace but start on this row, even if the gap wraps.
  for [s:group, s:start] in [['stilScanBrace', '\%(' . s:boundedGap . s:scanNotes . '{\*\@!\)\@=.'], ['stilRecordResume', '[^}]']]
    execute 'syntax region ' . s:group . ' contained transparent start=~\%#=1' . s:start . '~rs=s end=/}/'
          \ . s:recordEnd . ' contains=stilScanRecordRows,stilInheritQuote,stilOperator,@stilNames'
  endfor
  unlet s:group s:start s:scanNotes
endif
unlet s:boundedGap s:notes s:scanStart s:recordStart s:scanEnd s:recordEnd

" Replay the whole opening line. Require an assignment or a nested block
" because a keyword alone can be data or the name of a waveform mapping.
" A standalone code example can occur inside Ann, /* ... */ or a quoted
" signal. Require a preceding statement or block boundary as corroboration.
" Consume the line once, then check its tail without retrying every suffix.
syntax sync minlines=2 maxlines=1024
" A sample may itself follow a semicolon. If the next run of plain
" lines ends at a comment, annotation or quoted pin, keep looking back.
" Stop at another block, assignment, quote or comment opener.
let s:text = '\%([^"{=*/]*\)\@>'
let s:text .= s:RepeatBatches('\%(/[*/]\@!\|\*[}/]\@!\)' . s:text)
" Tessent option values can contain quotes, paths and braced lists.
let s:option = '\s*-\h[^*]*' . s:RepeatBatches('\*[}/]\@![^*]*')
let s:text = '\%(' . s:option . '\|' . s:text . '\)\@>'
unlet s:option
" Commit whole lines so punctuation on earlier lines releases its stack.
let s:line = '\%(\%(' . s:text . '\n\)\@>\)'
let s:closer = s:text . '\%(\*[}/]\|"' . s:padding . '\%(\%(//.*\)\=\n\s*\)\='
      \ . '\%(In\|Out\|InOut\|Supply\|Pseudo\)\>\)'
let s:textEnd = '\%(\%(.*\)\@>\n\%(' . s:line . '\{0,1023}\)\@>' . s:closer . '\)\@!'
" A sample inside Ann or a comment can alternate quoted and plain rows.
" Share one lookahead budget and release the stack after each row.
" Rows without an asterisk have no closer. Otherwise skip whole records
" and their own trailing comments, leaving an outer */ or *} visible.
let s:row = '\%(\%([^*]*\)\@>$\|' . s:RepeatBatches(s:record . '\s*')
      \ . '\%(\%(!\s*\)\="[^"]*"\|CT\w\+\s*;\)\=' . s:padding . '\%(//\%(.*\*[}/]\)\@!.*\)\=\)'
" The closing marker may follow another ScanChain or vector.
let s:text = '\%([^"{*/]*\)\@>'
let s:text .= s:RepeatBatches('\%({\*\@!\|"[^"]*"\|/[*/]\@!\|\*[}/]\@!\)' . s:text)
let s:moreRows = '\%(\%(\n\%(\%([^*]*\)\@>$\|\s*\%(\%(!\s*\)\="\|CT\w\+\s*;\)\@=' . s:row
      \ . '\|' . s:text . '\)\)\@>\)'
" Most lists have no possible closer in the window.
let s:marker = '\%(\%([^*]*\%(\n[^*]*\)\{0,1023}\)\@>\*\)\@='
let s:recordEnd = '\%(' . s:marker . '\%(' . s:moreRows . '\{0,1023}\)\@>' . s:text . '\%(//.*\)\=\*[}/]\)\@!'
unlet s:text s:line s:closer s:moreRows s:marker
" A Spec variable can look like a Fixed vector. A time expression or
" Min/Typ/Max/Meas field identifies the Spec and requires earlier context.
" An offset on the next line can corroborate a bare vector opener.
" Check for an enclosing comment or annotation after the offset row.
let s:restart = '\%([;{}]\s*\)\@64<=\n\s*\%('
      \ . '\%([VC]\|Vector\|Condition\|Macro\|Call\|SignalGroups\|Waveforms\|SubWaveforms\)\>[^{};]*{[^{};=]*[={]'
      \ . '\|\%([VC]\|Vector\|Condition\)\s*{\s*\n\s*@\s*\d\+\s*\%({\|\h\w*\s*=\)'
      \ . '\|\%(F\|Fixed\|ObserveValue\)\>[^{};]*{[^{};=]*[={]'
      \ . '\%(' . s:gap . '\%(''\|\%(Min\|Typ\|Max\|Meas\)\>\)\)\@!\)'
" ScanLength is the first field of a ScanChain. Requiring its opening
" brace also avoids repeatedly scanning consecutive sample length lines.
let s:restart .= '\|\%({\s*\)\@64<=\n\s*ScanLength\s\+\d\+\s*;\s*$'
execute 'syntax sync match stilRestart grouphere NONE ~\%#=1^\%(.*\)\@>\%(\%('
      \ . s:restart . '\)' . s:textEnd . '\)\@=~'
" Synchronization restores one parent. Re-enter the inner data region
" on the next complete row so the following pin stays in the vector.
execute 'syntax region stilVectorResume contained transparent matchgroup=stilDelimiter start=/{/ end=/}/'
      \ . s:vectorEnd . ' contains=@stilVectorTokens,stilMultiResume'
" A // in example text cannot hide the enclosing marker. Check every
" line comment, including those before the confirming assignment.
" A quote may also finish a Header string, a filename or a cell list.
let s:closer = '\%(\*[}/]\|"\s*\%(\n\s*\)\=\%(;\|' . s:direction . '\)\)'
let s:lineComment = '\%(//\%(.*' . s:closer . '\)\@!.*\)\='
" A single data row also looks like pattern names. Require a run of
" complete values ending just before a new vector assignment or offset.
let s:values = '\%([A-Za-z0-9#%\\][A-Za-z0-9#%\\ ;\t]*;\s*\)\@>'
let s:dataRow = '\%(' . s:padding . s:values . s:RepeatBatches(s:comment . '\%(' . s:values . '\)\=')
      \ . s:lineComment . '$\)\@>'
" Check the previous row to avoid taking over a later wrapped assignment.
execute 'syntax region stilMultiResume contained transparent start=~\%#=1^\%(^' . s:dataRow
      \ . '\n\)\@<=\ze' . s:dataRow . '~ matchgroup=stilDelimiter end=/}/' . s:recover
      \ . ' contains=@stilPayload,stilAnnotation,stilMultiRows'
" An embedded example may have more assignments or a path before
" the closing marker. Confirm a trailing block comment with the next
" vector field or brace. A // inside a block comment can precede */.
let s:plain = '\%([^"{*/]*\)\@>'
let s:field = '\%(}\|@\s*\d\|' . s:rowSegment . '\s*[.=[]\|A\%(nn\|NN\)\>\s*{\*\)'
let s:trailing = s:comment . '\%(\S\|\n\s*' . s:field . '\)\@='
" Follow consecutive vector blocks and complete inline annotations.
let s:brace = '{\%(\*\@!\|\%(\*.\{-}\*}\)\@>\)'
function! s:SampleEnd(comment, closer) abort
  let text = s:plain . s:RepeatBatches('\%(' . s:brace . '\|\*[}/]\@!\|"[^"]*"\|'
        \ . a:comment . '\|/\*\@!\)' . s:plain)
  " Rows without an asterisk or quote cannot close the enclosing text.
  let line = '\%(\%([^*"]*\n\|' . text . '\n\)\@>\)'
  return '\%(\%(' . line . '\{0,1023}\)\@>' . text . '\%(' . a:closer . '\|/\*\)\)\@!'
endfunction
let s:sampleEnd = s:SampleEnd(s:trailing, s:closer)
" Only complete timing rows confirm a restart. An unmatched quote can
" end a string before a comment or belong to surrounding annotation text.
let s:textClose = '\%(\*[}/]\|"[^"]*$\)'
let s:timingEnd = s:SampleEnd(s:comment, s:textClose)
" A multiline annotation in a sample can hide the surrounding comment
" or string terminator. Only trust complete inline annotations here.
let s:pinEnd = s:SampleEnd(s:comment, s:textClose . '\|{\*')
unlet s:brace s:textClose
" A jump can start inside a timing table long after its opening brace.
" Require two complete rows. A repeat identifies a subwaveform reference,
" while ordinary event rows can also occur inside a Duration definition.
let s:pin = '\%(' . s:entry . '\|''[^'';]*''\s*\)\%(' . s:rowName . '\)\={\s*'
let s:charTime = s:charHead . '[^{};=]*;[^{}]*}\s*'
let s:duration = s:rowName . ':\s*Duration\s*''[^'']*''\s*{[^{}]*}\s*'
" A plain event list needs the next character or Duration definition
" to distinguish an indexed subwaveform reference from an event index.
let s:afterEvents = '\s*}\s*\%(\n\s*\)\='
for [s:parent, s:check, s:timing, s:next] in [
      \ ['stilWaves', '["''A-Za-z_][^;={}]*{\s*[A-Za-z0-9]\+\s*{', s:pin . '\%(' . s:charTime . '\)\{1,32}}\s*', ''],
      \ ['stilSubwaves', '["A-Za-z_][^;={}]*:\s*Duration\>', s:duration, ''],
      \ ['stilWaves', s:charHead, s:charTime, ''],
      \ ['stilWaves', s:repeatHead, s:times, ''],
      \ ['stilWaves', s:eventHead, s:times, s:charHead],
      \ ['stilSubwaves', s:eventHead, s:times, s:duration]]
  let s:pair = '\%(\%(\%(\s*\)\@>\%(' . s:check . '\)\@=\%(' . s:timing . '\)\@>'
        \ . s:padding . s:lineComment . '\n\)\@>\)'
  let s:pair .= empty(s:next) ? '\{2}' : '\{2,8}\%(' . s:afterEvents . s:next . '\)\@='
  " Reject distant event rows before checking individual time clauses.
  let s:near = empty(s:next) ? '' : '\%(\%(\%(\s*\)\@>' . s:eventHead
        \ . '\)\@=\%(\%(.*\)\@>\n\)\{2,8}\s*}\)\@='
  execute 'syntax sync match stilRestart grouphere ' . s:parent . ' ~\%#=1^' . s:near
        \ . '\%(' . s:pair . s:timingEnd . '\)\@=.*$~'
endfor
" A run of names and directions could also be multi-bit data. Require
" the list end and EOF, a new top-level keyword or a vector assignment.
let s:near = '\%(\%(\s*\)\@>["A-Za-z_][^;={}]*' . s:direction . '\)\@='
      \ . '\%(\%(\%(.*\)\@>\n\)\{2,8}\s*}\)\@='
let s:pinRow = '\%(' . s:entry . s:direction . '\%(;\|{[^{}]*}\)\s*\)\{1,32}'
let s:pair = '\%(\%(\s*' . s:pinRow . s:lineComment . '\n\)\@>\)\{2,8}'
" Include and Ann can also follow a multi-bit value inside a vector.
let s:gapAfter = '\s*\%(\%(//.*\)\=\n\s*\)\='
let s:after = '\s*}' . s:gapAfter . '\%(\%(A\%(nn\|NN\)\>\s*' . s:inlineNote
      \ . '\|Include\>\s*"[^"]*"\s*;\)' . s:gapAfter . '\)\{0,3}'
      \ . '\%(\%$\|\%(' . s:top . '\)\>\%(\s*=\)\@!\|\%(V\|Vector\)\s*{[^{};]*=\)'
execute 'syntax sync match stilRestart grouphere stilDeclarations ~\%#=1^' . s:near
      \ . '\%(' . s:pair . '\%(' . s:after . '\)\@=' . s:pinEnd . '\)\@=.*$~'
" Clause 17 rows can also be multi-bit data. Check for a nearby list exit
" before matching signal expressions, then rule out embedded examples.
let s:hasValue = '\%([^;]*' . s:termValue . '\)\@='
" Prefer replay while the file start is reachable. Beyond that, a numeric
" vector field after PatList or a single pattern close is insufficient.
let s:near = '\%>1024l' . s:hasValue . '\%(\%(\%(.*\)\@>\n\)\{2,8}\s*}\)\@='
let s:pair = '\%(\%(' . s:padding . '\%(A\%(nn\|NN\)\>\s*' . s:inlineNote . '\s*\)\='
      \ . s:termRow . s:lineComment . '\n\)\@>\)\{2,8}'
" Inside PatList, consume the entry close and resume the enclosing list.
let s:resume = ' contained transparent start=~\%#=1^' . s:hasValue . '.~rs=s'
execute 'syntax region stilTermResume' . s:resume . s:termEnd
execute 'syntax region stilPatEntry' . s:resume . ' end=/}/ contains=stilTermResume'
execute 'syntax region stilPatResume contained transparent start=/{/ matchgroup=stilDelimiter'
      \ . s:declarationsEnd . ',stilPatEntry'
unlet s:resume
" A procedure ending in IddqTestPoint can have the same final braces.
" Require a following block or annotation to corroborate the burst exit.
let s:patExit = '}' . s:gapAfter . s:rowName . ';' . s:gapAfter . '}' . s:gapAfter . '}'
      \ . s:gapAfter . '\%(' . s:top . '\|ANN\)\>'
for [s:parent, s:after] in [['stilTermination', 'PatList\>\s*{' . s:gapAfter . '["A-Za-z_]'],
      \ ['stilPatResume', s:patExit]]
  execute 'syntax sync match stilRestart grouphere ' . s:parent . ' ~\%#=1^' . s:near
        \ . '\%(' . s:pair . '\%(\s*}' . s:gapAfter . s:after . '\)\@=' . s:pinEnd . '\)\@=.*$~'
endfor
unlet s:patExit s:termValue s:hasValue s:termRow s:termEnd s:declarationsEnd
unlet s:pinEnd s:after s:pinRow s:headers s:top s:gapAfter s:inlineNote
unlet s:parent s:check s:timing s:timingEnd s:pair s:pin s:duration s:charTime s:repeatHead s:charHead
unlet s:rowName s:times s:eventHead s:afterEvents s:next s:near
" Only search short gaps around the continuation. A group definition
" instead starts with a quoted signal expression.
let s:short = '.\{-}\%(\n.\{-}\)\=\%(\n.\{-}\)\='
let s:break = '\%(' . s:lineComment . '\n\|/\*' . s:short . '\*/\)\s*'
let s:note = 'A\%(nn\|NN\)\>\s*{\*' . s:short . '\*}\s*'
" Expand the optional steps to stay under Vim's counted-group limit.
" Batch any additional same-line comments before the pin or value.
let s:between = '\%(\s*' . repeat('\%(' . s:break . '\)\=', 3) . '\)\@>'
let s:notes = '\%(\s*' . repeat('\%(' . s:break . '\|' . s:note . '\)\=', 4) . '\)\@>'
let s:nextField = s:notes . s:padding . '\%(' . s:entry . s:between . '='
      \ . s:between . s:padding . '[A-Za-z0-9#%\\(]\|@\s*\d\+\s*{\=\)\@>'
let s:afterData = s:between . '}' . s:nextField
" Reject distant candidates before tokenizing each row in the window.
let s:near = '\%(\%(\%(.*\)\@>\n\)\{2,8}\s*\%([}/]\|$\)\)\@='
execute 'syntax sync match stilRestart grouphere stilVectorResume ~\%#=1^' . s:near . '\%(\%(' . s:dataRow
      \ . '\n\)\{2,8}' . s:afterData . s:sampleEnd . '\)\@=.*$~'
" Wrapped scan values lack semicolons until the end of the assignment.
" Restore the vector and let stilTail consume just the remaining data.
" Letters alone can be non-cyclized events (LH or DU) or cell names.
let s:serial = '\s*\%([0-9#%]\|\\[lhrdw]\)'
let s:chunk = s:dataRun . '\%(' . s:comment . s:dataRun . '\)\='
let s:stream = s:chunk . s:lineComment
let s:following = '\%(' . s:patternOpener . '\|ScanChain\>\|I\%(DDQ\|ddq\)TestPoint\>\)'
let s:last = s:chunk . ';\%(' . s:nextField . '\|' . s:between . '}' . s:notes . s:following . '\)'
let s:terminator = '\%(\%(\%(.*\)\@>\n\)\{2,8}\%([^;]*\)\@>;\)\@='
let s:wrapped = '\%#=1^' . s:serial . s:terminator . s:stream
      \ . '\%(\%(\%(\n\s*[A-Za-z0-9#%\\]' . s:stream . '\)\@>\)\{1,7}\n'
execute 'syntax sync match stilRestart grouphere stilVector ~' . s:wrapped
      \ . s:last . s:sampleEnd . '\)\@=~'
" A pin after the brace identifies a wrapped multi-bit value. Two
" closing braces alone can also end a call and the enclosing pattern.
execute 'syntax sync match stilRestart grouphere stilVectorResume ~' . s:wrapped
      \ . s:chunk . ';' . s:afterData . s:sampleEnd . '\)\@=~'
execute 'syntax region stilMultiResume contained transparent start=~\%#=1^\%(^' . s:serial
      \ . s:stream . '\n\)\@<=\ze\s*[A-Za-z0-9#%\\]~ matchgroup=stilDelimiter end=/}/' . s:recover
      \ . ' contains=@stilPayload,stilAnnotation,stilMultiRows'
unlet s:wrapped s:terminator
unlet s:dataRun s:chunk s:following s:serial s:stream s:last s:nextField s:patternOpener
unlet s:recover s:vectorEnd s:entry s:values s:dataRow s:afterData s:sampleEnd s:direction
unlet s:closer s:lineComment s:short s:note s:near s:plain s:trailing s:field s:rowSegment
unlet s:break s:between s:notes s:gap s:restart s:textEnd
" A direction identifies a signal row. Plain quoted names alone could
" instead be pattern entries or subwaveform references.
execute 'syntax sync match stilRestart grouphere stilDeclarations ~\%#=1^\s*\%("[^"]*"\s\+'
      \ . '\%(In\|Out\|InOut\|Supply\|Pseudo\)\s*;[^{}]*;\s*$\)\@=' . s:row . s:recordEnd . '$~'
" Tessent emits CT-prefixed types and dense runs of escaped indexed cells.
" One apparent record may be the last two names in an IEEE list. Require
" another typed row, and never restart across an actual closing brace.
" The type can follow the quoted cell on the next line. Keep the
" continuation explicit so one record cannot skip an arbitrary gap.
let s:typed = '\s*\%(!\s*\)\="[^"]*"\%(\s\+\|\s*\%(' . s:comment
      \ . '\)\=\%(//.*\)\=\n\s*\)CT\w\+\s*;'
execute 'syntax sync match stilRestart grouphere stilCellList ~\%#=1^' . s:typed
      \ . s:RepeatBatches('\s*' . s:record) . '\%(' . s:typed . '\)\='
      \ . s:padding . '\%(//.*\)\=\%(\n' . s:typed . '\)\@='
      \ . s:recordEnd . '~'
" An inversion before a quoted cell distinguishes a typed record
" from a signal declaration even when its type has no CT prefix.
let s:inverted = '\s*!\s*"[^"]*"\s*\h\w*\s*;'
execute 'syntax sync match stilRestart grouphere stilCellList ~\%#=1^' . s:inverted
      \ . s:padding . '\%(//.*\)\=\%(\n' . s:inverted . '\)\@=' . s:recordEnd . '~'
" Otherwise require a scan field just beyond the list. Two names
" and a semicolon alone could be signal declarations or selections.
let s:cells = '\s*"[^"]*"\s\+\h\w*\s*;\s*\%(//.*\)\=\n'
execute 'syntax sync match stilRestart grouphere stilCellList ~\%#=1^\%(\%(' . s:cells
      \ . '\)\{2,8}\s*}\s*\%(\n\s*\)\=' . s:scanField . '\)\@=\%(.*\)\@>' . s:recordEnd . '$~'
unlet s:inverted s:cells s:scanField
" Expand the pair at load time to stay below Vim's counted-group limit.
let s:indexed = repeat('"\\[^"]*\] "\s*;\s*', 2)
execute 'syntax sync match stilRestart grouphere stilCellList ~\%#=1^\s*\%(' . s:indexed
      \ . '"\\[^{}]*;\s*$\)\@=' . s:row . s:recordEnd . '$~'
unlet s:padding s:comment s:record s:typed s:row s:recordEnd s:indexed

highlight default link stilBlock Structure
highlight default link stilInclude Include
highlight default link stilType Type
highlight default link stilProperty Keyword
highlight default link stilConstant Constant
highlight default link stilStatement Statement
highlight default link stilRepeat Repeat
highlight default link stilName Identifier
highlight default link stilFunction Function
highlight default link stilWaveformChar Character
highlight default link stilLabel Label
highlight default link stilOperator Operator
highlight default link stilNumber Number
highlight default link stilRevision stilNumber
highlight default link stilUnit Number
highlight default link stilString String
highlight default link stilEvent Constant
highlight default link stilEventSlash Operator
highlight default link stilDelimiter Delimiter
highlight default link stilData String
highlight default link stilFlag Special
highlight default link stilSubstitution SpecialChar
highlight default link stilTodo Todo
highlight default link stilLineComment Comment
highlight default link stilBlockComment Comment
highlight default link stilAnnotation SpecialComment
highlight default link stilPragma PreProc
highlight default link stilPragmaKind Keyword
highlight default link stilPragmaOption Identifier

let b:current_syntax = 'stil'
finally
  let &cpo = s:save_cpo
  unlet s:save_cpo
endtry
