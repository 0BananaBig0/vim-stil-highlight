" Vim syntax file for IEEE 1450 STIL
if exists('b:current_syntax')
  finish
endif
let s:save_cpo = &cpo
set cpo&vim
syntax case match

syntax keyword stilBlock STIL Header History Signals SignalGroups PatternExec
      \ PatternBurst PatList Timing WaveformTable Waveforms SubWaveforms Spec
      \ Category Selector ScanStructures ScanChain Pattern Procedures MacroDefs
syntax keyword stilInclude Include IfNeed UserKeywords UserFunctions
syntax keyword stilType In Out InOut Supply Pseudo
syntax keyword stilProperty Title Date Source Termination Base Alignment DataBitCount
      \ ScanIn ScanOut ScanLength ScanOutLength ScanInversion ScanCells ScanMasterClock
      \ ScanSlaveClock Period Duration InheritWaveformTable InheritWaveform TimeUnit
      \ Variable Meas Min Typ Max
syntax keyword stilProperty DefaultState nextgroup=@stilNextEvent skipwhite skipnl skipempty
syntax keyword stilConstant TerminateHigh TerminateLow TerminateOff TerminateUnknown
      \ Hex Dec MSB LSB Infinite
syntax keyword stilStatement V Vector W C Condition Call Macro Start Stop Shift
      \ Goto BreakPoint IDDQTestPoint Ann
syntax keyword stilRepeat Loop MatchLoop

" IEEE 1450-2023 Annex F.1. The vimrc selection also applies to included files.
if get(g:, 'stil_version', 2023) !=# '1999'
  syntax keyword stilProperty ScanClock FreeRunningClock LeadingEdge TrailingEdge Gated
  syntax keyword stilProperty OffState nextgroup=@stilNextEvent skipwhite skipnl skipempty
  syntax keyword stilStatement FreeRunningClockStart FreeRunningClockStop ShiftMultiple
else
  syntax keyword stilEvent CompareZ CompareZWindow nextgroup=@stilNextSlash skipwhite skipnl skipempty
endif

syntax match stilName /\<[A-Za-z_]\w*\>/
syntax match stilLabel /\<[A-Za-z_]\w*\>\ze\s*:/
syntax match stilOperator #\.\.\|[-+*/!@()|&<>]#
syntax match stilNumber /\<\d\+\%(\.\d\+\)\?\%([eE][+-]\?\d\+\)\?\>/
syntax match stilUnit /\<\d\+\%(\.\d\+\)\?\%([eE][+-]\?\d\+\)\?[EPTGMkmunpfa]\?\%(Hz\|Ohm\|Cel\|[AFHmsWV]\)\>/
syntax region stilString start=/"/ skip=/\\\\\|\\"/ end=/"/
syntax match stilLabel /"\%([^"\\]\|\\.\)*"\ze\s*:/

" A V after a time expression is CompareValid. Elsewhere it can start a vector.
syntax keyword stilEvent ForceDown ForceUp ForceOff ForcePrior ForceUnknown
      \ CompareHigh CompareLow CompareOff CompareValid CompareUnknown
      \ CompareHighWindow CompareLowWindow CompareOffWindow CompareValidWindow
      \ ExpectLow ExpectHigh ExpectOff Marker LogicLow LogicHigh LogicZ Unknown
      \ nextgroup=@stilNextSlash skipwhite skipnl skipempty
syntax match stilEvent contained /\<[DUZPLHXxTVlhtvRGQMNABF]\>\|?/
      \ nextgroup=@stilNextSlash skipwhite skipnl skipempty
" Comments can separate either side of a slash. Stream unfinished block comments.
syntax cluster stilNextEvent contains=stilEvent,stilEventGap
syntax cluster stilNextSlash contains=stilEventSlash,stilEventGap
syntax match stilEventGap contained transparent +//.*+ contains=stilLineComment
      \ nextgroup=@stilNextEvent,stilEventSlash skipwhite skipnl skipempty
syntax region stilEventGap contained transparent keepend start=+/\*+ end=+\*/+
      \ contains=stilBlockComment nextgroup=@stilNextEvent,stilEventSlash skipwhite skipnl skipempty
syntax match stilEventSlash contained +/\%([/*]\)\@!+ nextgroup=@stilNextEvent skipwhite skipnl skipempty
syntax region stilExpression matchgroup=stilDelimiter start=/'/ end=/'/
      \ contains=stilName,stilNumber,stilUnit,stilOperator,stilString,stilLineComment,stilBlockComment
      \ nextgroup=@stilNextEvent skipwhite skipnl skipempty

" Assignment data may span lines and contain any alphanumeric WaveformChars.
syntax region stilAssignment transparent matchgroup=stilOperator start=/=/ end=/;/ end=/\ze[{}]/
      \ contains=stilExpression,stilString,stilData,stilFlag,stilSubstitution,stilLineComment,stilBlockComment
syntax match stilData contained /[A-Za-z0-9]\+/
syntax match stilFlag contained /\\\%([whd]\|[rl]\d*\)/
syntax match stilSubstitution contained /[#%]/

syntax keyword stilTodo contained TODO FIXME XXX NOTE
syntax match stilLineComment +//.*+ contains=stilTodo,@Spell
syntax region stilBlockComment start=+/\*+ end=+\*/+ contains=stilTodo,@Spell
syntax region stilAnnotation start=/{\*/ end=/\*}/ contains=stilTodo,@Spell
syntax sync ccomment stilBlockComment minlines=100 maxlines=200

highlight default link stilBlock Structure
highlight default link stilInclude Include
highlight default link stilType Type
highlight default link stilProperty Keyword
highlight default link stilConstant Constant
highlight default link stilStatement Statement
highlight default link stilRepeat Repeat
highlight default link stilName Identifier
highlight default link stilLabel Label
highlight default link stilOperator Operator
highlight default link stilNumber Number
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

let b:current_syntax = 'stil'
let &cpo = s:save_cpo
unlet s:save_cpo
