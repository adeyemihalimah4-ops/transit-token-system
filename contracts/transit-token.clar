
;; Transit Token Contract
;; Municipal transportation token system for fare payments across transit modes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-not-authorized (err u103))

;; Data Variables
(define-data-var token-name (string-ascii 32) "Transit Token")
(define-data-var token-symbol (string-ascii 10) "TT")
(define-data-var total-supply uint u0)
(define-data-var mint-enabled bool true)

;; Data Maps
(define-map balances principal uint)
(define-map authorized-minters principal bool)
(define-map transit-operators principal bool)

;; Public Functions

;; Initialize contract and set up initial operators
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-minters contract-owner true)
    (ok true)
  )
)

;; Add authorized minter (for transit agencies)
(define-public (add-minter (minter principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-minters minter true))
  )
)

;; Add transit operator
(define-public (add-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set transit-operators operator true))
  )
)

;; Mint tokens (for loading fare value)
(define-public (mint (recipient principal) (amount uint))
  (let ((current-balance (get-balance recipient))
        (new-supply (+ (var-get total-supply) amount)))
    (asserts! (var-get mint-enabled) err-not-authorized)
    (asserts! (default-to false (map-get? authorized-minters tx-sender)) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (var-set total-supply new-supply)
    (map-set balances recipient (+ current-balance amount))
    (ok amount)
  )
)

;; Transfer tokens between users
(define-public (transfer (amount uint) (from principal) (to principal))
  (let ((from-balance (get-balance from)))
    (asserts! (>= from-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (or (is-eq tx-sender from) 
                  (default-to false (map-get? transit-operators tx-sender))) 
              err-not-authorized)
    (map-set balances from (- from-balance amount))
    (map-set balances to (+ (get-balance to) amount))
    (ok amount)
  )
)

;; Burn tokens (fare consumption)
(define-public (burn (user principal) (amount uint))
  (let ((user-balance (get-balance user)))
    (asserts! (default-to false (map-get? transit-operators tx-sender)) err-not-authorized)
    (asserts! (>= user-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set balances user (- user-balance amount))
    (var-set total-supply (- (var-get total-supply) amount))
    (ok amount)
  )
)

;; Read Only Functions

;; Get token balance
(define-read-only (get-balance (user principal))
  (default-to u0 (map-get? balances user))
)

;; Get total supply
(define-read-only (get-total-supply)
  (var-get total-supply)
)

;; Check if principal is authorized minter
(define-read-only (is-minter (principal principal))
  (default-to false (map-get? authorized-minters principal))
)

;; Check if principal is transit operator
(define-read-only (is-operator (principal principal))
  (default-to false (map-get? transit-operators principal))
)

;; Get token info
(define-read-only (get-token-info)
  {
    name: (var-get token-name),
    symbol: (var-get token-symbol),
    total-supply: (var-get total-supply),
    mint-enabled: (var-get mint-enabled)
  }
)

