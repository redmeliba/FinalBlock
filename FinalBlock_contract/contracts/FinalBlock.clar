;; title: FinalBlock
;; version: 1.0.0
;; summary: A last-man-standing game with dynamic entry costs
;; description: Players compete to be the last person to enter before a block deadline.
;;              Entry costs decrease as the deadline approaches, creating strategic timing decisions.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-game-not-started (err u101))
(define-constant err-game-already-started (err u102))
(define-constant err-game-ended (err u103))
(define-constant err-insufficient-payment (err u104))
(define-constant err-no-winner (err u105))
(define-constant err-already-claimed (err u106))
(define-constant err-not-winner (err u107))
(define-constant err-invalid-parameters (err u108))

;; data vars
(define-data-var game-active bool false)
(define-data-var deadline-block uint u0)
(define-data-var initial-entry-cost uint u1000000) ;; 1 STX in microSTX
(define-data-var minimum-entry-cost uint u100000)  ;; 0.1 STX in microSTX
(define-data-var last-player (optional principal) none)
(define-data-var prize-pool uint u0)
(define-data-var winner-claimed bool false)
(define-data-var total-blocks-duration uint u144) ;; ~24 hours (10 min blocks)

;; data maps
(define-map player-entries principal uint)

;; read only functions

;; Get current game status
(define-read-only (get-game-status)
  {
    active: (var-get game-active),
    deadline-block: (var-get deadline-block),
    current-block: stacks-block-height,
    last-player: (var-get last-player),
    prize-pool: (var-get prize-pool),
    winner-claimed: (var-get winner-claimed)
  }
)

;; Calculate current entry cost based on blocks remaining
(define-read-only (get-current-entry-cost)
  (let
    (
      (deadline (var-get deadline-block))
      (current-block stacks-block-height)
      (initial-cost (var-get initial-entry-cost))
      (minimum-cost (var-get minimum-entry-cost))
      (total-duration (var-get total-blocks-duration))
    )
    (if (>= current-block deadline)
      u0  ;; Game ended, no entry allowed
      (let
        (
          (blocks-remaining (- deadline current-block))
          (cost-range (- initial-cost minimum-cost))
          ;; Calculate decreasing cost: initial-cost - (progress * cost-range)
          (progress-ratio (/ (* (- total-duration blocks-remaining) u100) total-duration))
          (cost-reduction (/ (* cost-range progress-ratio) u100))
          (calculated-cost (- initial-cost cost-reduction))
        )
        ;; Ensure cost doesn't go below minimum
        (if (< calculated-cost minimum-cost)
          minimum-cost
          calculated-cost
        )
      )
    )
  )
)

;; Get player's total entries
(define-read-only (get-player-entries (player principal))
  (default-to u0 (map-get? player-entries player))
)

;; Check if current player can claim prize
(define-read-only (can-claim-prize (player principal))
  (and
    (not (var-get game-active))
    (>= stacks-block-height (var-get deadline-block))
    (is-eq (some player) (var-get last-player))
    (not (var-get winner-claimed))
  )
)

;; public functions

;; Start a new game (owner only)
(define-public (start-game (blocks-until-deadline uint) (initial-cost uint) (min-cost uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get game-active)) err-game-already-started)
    (asserts! (and (> blocks-until-deadline u0)
                   (> initial-cost min-cost)
                   (> min-cost u0)) err-invalid-parameters)

    ;; Reset game state
    (var-set game-active true)
    (var-set deadline-block (+ stacks-block-height blocks-until-deadline))
    (var-set initial-entry-cost initial-cost)
    (var-set minimum-entry-cost min-cost)
    (var-set total-blocks-duration blocks-until-deadline)
    (var-set last-player none)
    (var-set prize-pool u0)
    (var-set winner-claimed false)

    (ok true)
  )
)

;; Enter the game
(define-public (enter-game)
  (let
    (
      (entry-cost (get-current-entry-cost))
      (current-entries (get-player-entries tx-sender))
    )
    (asserts! (var-get game-active) err-game-not-started)
    (asserts! (< stacks-block-height (var-get deadline-block)) err-game-ended)
    (asserts! (> entry-cost u0) err-game-ended)

    ;; Transfer entry fee to contract
    (try! (stx-transfer? entry-cost tx-sender (as-contract tx-sender)))

    ;; Update game state
    (var-set last-player (some tx-sender))
    (var-set prize-pool (+ (var-get prize-pool) entry-cost))
    (map-set player-entries tx-sender (+ current-entries u1))

    (ok {
      entry-cost: entry-cost,
      new-deadline: (var-get deadline-block),
      prize-pool: (var-get prize-pool)
    })
  )
)

;; Claim prize (winner only, after deadline)
(define-public (claim-prize)
  (let
    (
      (prize (var-get prize-pool))
    )
    (asserts! (>= stacks-block-height (var-get deadline-block)) err-game-not-started)
    (asserts! (is-eq (some tx-sender) (var-get last-player)) err-not-winner)
    (asserts! (not (var-get winner-claimed)) err-already-claimed)

    ;; Mark prize as claimed and game as inactive
    (var-set winner-claimed true)
    (var-set game-active false)

    ;; Transfer prize to winner
    (try! (as-contract (stx-transfer? prize tx-sender tx-sender)))

    (ok prize)
  )
)

;; End game early (owner only) - refunds not included to maintain simplicity
(define-public (end-game)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (var-get game-active) err-game-not-started)

    (var-set game-active false)

    (ok true)
  )
)

;; private functions
;; (none needed for this implementation)
