; extends

; assets (VWCE, DOT, ...): every commodity but the default currency
((commodity) @ledger.asset
  (#not-eq? @ledger.asset "EUR"))

; minus sign, same color as the amount
(amount
  "-" @number)

; "PAYEE | description"
; pipe-side! is defined in lua/plugins/ledger.lua
(plain_xact
  (payee) @ledger.payee
  (#pipe-side! @ledger.payee "before"))

(plain_xact
  (payee) @ledger.description
  (#lua-match? @ledger.description "|")
  (#pipe-side! @ledger.description "after"))
