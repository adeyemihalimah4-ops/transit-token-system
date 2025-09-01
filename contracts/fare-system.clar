
;; Fare System Contract
;; Manages fare pricing and usage analytics for transit modes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-fare (err u201))
(define-constant err-mode-not-found (err u202))
(define-constant err-insufficient-tokens (err u203))

;; Transit Mode IDs
(define-constant mode-bus u1)
(define-constant mode-train u2)
(define-constant mode-bike u3)

;; Data Variables
(define-data-var analytics-enabled bool true)
(define-data-var total-trips uint u0)

;; Data Maps
(define-map fare-prices uint uint) ;; mode-id -> fare-amount
(define-map mode-names uint (string-ascii 20)) ;; mode-id -> name
(define-map user-trips principal uint) ;; user -> total-trips
(define-map mode-usage uint uint) ;; mode-id -> trip-count
(define-map daily-revenue uint uint) ;; day -> total-revenue
(define-map user-mode-usage {user: principal, mode: uint} uint) ;; user+mode -> count

;; Public Functions

;; Initialize fare system with default pricing
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Set default fares (in token units)
    (map-set fare-prices mode-bus u250)     ;; $2.50
    (map-set fare-prices mode-train u350)   ;; $3.50
    (map-set fare-prices mode-bike u150)    ;; $1.50
    ;; Set mode names
    (map-set mode-names mode-bus "Bus")
    (map-set mode-names mode-train "Train")
    (map-set mode-names mode-bike "Bike Share")
    (ok true)
  )
)

;; Process fare payment and record trip
(define-public (pay-fare (user principal) (mode-id uint))
  (let ((fare-amount (unwrap! (map-get? fare-prices mode-id) err-mode-not-found))
        (current-day (/ stacks-block-height u144))) ;; Approximate daily blocks
    ;; Record trip analytics
    (map-set user-trips user (+ (get-user-trips user) u1))
    (map-set mode-usage mode-id (+ (get-mode-usage mode-id) u1))
    (map-set daily-revenue current-day (+ (get-daily-revenue current-day) fare-amount))
    (map-set user-mode-usage {user: user, mode: mode-id} 
             (+ (get-user-mode-usage user mode-id) u1))
    (var-set total-trips (+ (var-get total-trips) u1))
    (ok fare-amount)
  )
)

;; Update fare price for a transit mode
(define-public (set-fare (mode-id uint) (new-fare uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-fare u0) err-invalid-fare)
    (ok (map-set fare-prices mode-id new-fare))
  )
)

;; Toggle analytics collection
(define-public (toggle-analytics)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set analytics-enabled (not (var-get analytics-enabled)))
    (ok (var-get analytics-enabled))
  )
)

;; Read Only Functions

;; Get fare for transit mode
(define-read-only (get-fare (mode-id uint))
  (map-get? fare-prices mode-id)
)

;; Get mode name
(define-read-only (get-mode-name (mode-id uint))
  (map-get? mode-names mode-id)
)

;; Get user's total trip count
(define-read-only (get-user-trips (user principal))
  (default-to u0 (map-get? user-trips user))
)

;; Get mode usage statistics
(define-read-only (get-mode-usage (mode-id uint))
  (default-to u0 (map-get? mode-usage mode-id))
)

;; Get daily revenue
(define-read-only (get-daily-revenue (day uint))
  (default-to u0 (map-get? daily-revenue day))
)

;; Get user's usage for specific mode
(define-read-only (get-user-mode-usage (user principal) (mode-id uint))
  (default-to u0 (map-get? user-mode-usage {user: user, mode: mode-id}))
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-trips: (var-get total-trips),
    analytics-enabled: (var-get analytics-enabled),
    bus-trips: (get-mode-usage mode-bus),
    train-trips: (get-mode-usage mode-train),
    bike-trips: (get-mode-usage mode-bike)
  }
)

;; Get all fare prices
(define-read-only (get-all-fares)
  {
    bus: (unwrap-panic (get-fare mode-bus)),
    train: (unwrap-panic (get-fare mode-train)),
    bike: (unwrap-panic (get-fare mode-bike))
  }
)

