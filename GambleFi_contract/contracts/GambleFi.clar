;; title: GambleFi
;; version: 1.0.0
;; summary: A hybrid protocol combining gambling mechanics with liquidity provision rewards
;; description: GambleFi allows users to participate in gambling games while liquidity providers
;;              earn rewards from the house edge. Features include coin flip gambling, liquidity
;;              pool management, and reward distribution mechanisms.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-insufficient-liquidity (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-bet-too-high (err u104))
(define-constant err-already-initialized (err u105))
(define-constant err-not-initialized (err u106))
(define-constant err-invalid-choice (err u107))

;; House edge: 2% (represented as 200 basis points)
(define-constant house-edge-bps u200)
(define-constant bps-denominator u10000)

;; Maximum bet is 5% of total liquidity pool
(define-constant max-bet-percentage u5)
(define-constant percentage-denominator u100)

;; Data Variables
(define-data-var total-liquidity uint u0)
(define-data-var total-bets-placed uint u0)
(define-data-var total-volume uint u0)
(define-data-var protocol-fees uint u0)
(define-data-var is-initialized bool false)

;; Data Maps
;; Track liquidity provider positions
(define-map liquidity-positions
    principal
    {
        amount: uint,
        shares: uint,
        rewards-claimed: uint,
        deposit-block: uint
    }
)

;; Track user gambling stats
(define-map user-stats
    principal
    {
        total-wagered: uint,
        total-won: uint,
        total-lost: uint,
        bets-placed: uint
    }
)

;; Track total shares for proportional reward distribution
(define-data-var total-shares uint u0)

;; Read-Only Functions

(define-read-only (get-total-liquidity)
    (ok (var-get total-liquidity))
)

(define-read-only (get-protocol-stats)
    (ok {
        total-liquidity: (var-get total-liquidity),
        total-bets: (var-get total-bets-placed),
        total-volume: (var-get total-volume),
        protocol-fees: (var-get protocol-fees),
        total-shares: (var-get total-shares)
    })
)

(define-read-only (get-liquidity-position (provider principal))
    (ok (default-to
        {amount: u0, shares: u0, rewards-claimed: u0, deposit-block: u0}
        (map-get? liquidity-positions provider)
    ))
)

(define-read-only (get-user-stats (user principal))
    (ok (default-to
        {total-wagered: u0, total-won: u0, total-lost: u0, bets-placed: u0}
        (map-get? user-stats user)
    ))
)

(define-read-only (calculate-max-bet)
    (ok (/ (* (var-get total-liquidity) max-bet-percentage) percentage-denominator))
)

(define-read-only (get-pending-rewards (provider principal))
    (let (
        (position (unwrap! (map-get? liquidity-positions provider) (ok u0)))
        (user-shares (get shares position))
        (total-shares-count (var-get total-shares))
        (total-fees (var-get protocol-fees))
        (user-share-of-fees (if (> total-shares-count u0)
            (/ (* total-fees user-shares) total-shares-count)
            u0))
        (already-claimed (get rewards-claimed position))
    )
        (ok (if (> user-share-of-fees already-claimed)
            (- user-share-of-fees already-claimed)
            u0))
    )
)

(define-read-only (is-contract-initialized)
    (ok (var-get is-initialized))
)

;; Public Functions

;; Initialize the contract with initial liquidity (owner only)
(define-public (initialize (initial-liquidity uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (var-get is-initialized)) err-already-initialized)
        (asserts! (> initial-liquidity u0) err-invalid-amount)

        ;; Transfer initial liquidity from owner
        (try! (stx-transfer? initial-liquidity tx-sender (as-contract tx-sender)))

        ;; Set up owner's initial position
        (map-set liquidity-positions contract-owner {
            amount: initial-liquidity,
            shares: initial-liquidity,
            rewards-claimed: u0,
            deposit-block: stacks-block-height
        })

        (var-set total-liquidity initial-liquidity)
        (var-set total-shares initial-liquidity)
        (var-set is-initialized true)

        (ok true)
    )
)

;; Add liquidity to the pool
(define-public (add-liquidity (amount uint))
    (let (
        (current-position (default-to
            {amount: u0, shares: u0, rewards-claimed: u0, deposit-block: u0}
            (map-get? liquidity-positions tx-sender)))
        (current-total-liquidity (var-get total-liquidity))
        (current-total-shares (var-get total-shares))
        ;; Calculate shares proportional to liquidity added
        (new-shares (if (> current-total-liquidity u0)
            (/ (* amount current-total-shares) current-total-liquidity)
            amount))
    )
        (asserts! (var-get is-initialized) err-not-initialized)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update provider's position
        (map-set liquidity-positions tx-sender {
            amount: (+ (get amount current-position) amount),
            shares: (+ (get shares current-position) new-shares),
            rewards-claimed: (get rewards-claimed current-position),
            deposit-block: stacks-block-height
        })

        ;; Update totals
        (var-set total-liquidity (+ current-total-liquidity amount))
        (var-set total-shares (+ current-total-shares new-shares))

        (ok {shares: new-shares, total-shares: (var-get total-shares)})
    )
)

;; Remove liquidity from the pool
(define-public (remove-liquidity (shares-to-remove uint))
    (let (
        (position (unwrap! (map-get? liquidity-positions tx-sender) err-insufficient-balance))
        (user-shares (get shares position))
        (current-total-shares (var-get total-shares))
        (current-total-liquidity (var-get total-liquidity))
        ;; Calculate amount to withdraw based on shares
        (amount-to-withdraw (/ (* shares-to-remove current-total-liquidity) current-total-shares))
    )
        (asserts! (>= user-shares shares-to-remove) err-insufficient-balance)
        (asserts! (> shares-to-remove u0) err-invalid-amount)
        (asserts! (>= current-total-liquidity amount-to-withdraw) err-insufficient-liquidity)

        ;; Transfer STX back to provider
        (try! (as-contract (stx-transfer? amount-to-withdraw tx-sender tx-sender)))

        ;; Update provider's position
        (if (is-eq user-shares shares-to-remove)
            ;; Remove entire position
            (map-delete liquidity-positions tx-sender)
            ;; Partial withdrawal
            (map-set liquidity-positions tx-sender {
                amount: (- (get amount position) amount-to-withdraw),
                shares: (- user-shares shares-to-remove),
                rewards-claimed: (get rewards-claimed position),
                deposit-block: (get deposit-block position)
            })
        )

        ;; Update totals
        (var-set total-liquidity (- current-total-liquidity amount-to-withdraw))
        (var-set total-shares (- current-total-shares shares-to-remove))

        (ok {amount: amount-to-withdraw, remaining-shares: (- user-shares shares-to-remove)})
    )
)

;; Claim accumulated rewards
(define-public (claim-rewards)
    (let (
        (position (unwrap! (map-get? liquidity-positions tx-sender) err-insufficient-balance))
        (pending-rewards (unwrap! (get-pending-rewards tx-sender) err-insufficient-balance))
    )
        (asserts! (> pending-rewards u0) err-insufficient-balance)

        ;; Transfer rewards
        (try! (as-contract (stx-transfer? pending-rewards tx-sender tx-sender)))

        ;; Update claimed rewards
        (map-set liquidity-positions tx-sender
            (merge position {rewards-claimed: (+ (get rewards-claimed position) pending-rewards)})
        )

        (ok pending-rewards)
    )
)

;; Place a coin flip bet
;; choice: u0 = heads, u1 = tails
(define-public (place-bet (amount uint) (choice uint))
    (let (
        (max-bet (unwrap! (calculate-max-bet) err-insufficient-liquidity))
        (current-liquidity (var-get total-liquidity))
        ;; Use pseudo-random value from block height, sender, and total bets
        (random-value (generate-random-outcome))
        (is-winner (is-eq random-value choice))
        (house-fee (/ (* amount house-edge-bps) bps-denominator))
        (net-amount (- amount house-fee))
        (payout (if is-winner (* net-amount u2) u0))
        (current-stats (default-to
            {total-wagered: u0, total-won: u0, total-lost: u0, bets-placed: u0}
            (map-get? user-stats tx-sender)))
    )
        (asserts! (var-get is-initialized) err-not-initialized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount max-bet) err-bet-too-high)
        (asserts! (or (is-eq choice u0) (is-eq choice u1)) err-invalid-choice)
        (asserts! (>= current-liquidity payout) err-insufficient-liquidity)

        ;; Transfer bet amount to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update protocol fees
        (var-set protocol-fees (+ (var-get protocol-fees) house-fee))

        ;; Process win/loss
        (if is-winner
            (begin
                ;; Pay out winnings
                (try! (as-contract (stx-transfer? payout tx-sender tx-sender)))
                ;; Update liquidity (subtract payout, add house fee)
                (var-set total-liquidity (+ (- current-liquidity payout) house-fee))
                ;; Update user stats
                (map-set user-stats tx-sender {
                    total-wagered: (+ (get total-wagered current-stats) amount),
                    total-won: (+ (get total-won current-stats) payout),
                    total-lost: (get total-lost current-stats),
                    bets-placed: (+ (get bets-placed current-stats) u1)
                })
            )
            (begin
                ;; House wins - add net amount to liquidity
                (var-set total-liquidity (+ current-liquidity net-amount house-fee))
                ;; Update user stats
                (map-set user-stats tx-sender {
                    total-wagered: (+ (get total-wagered current-stats) amount),
                    total-won: (get total-won current-stats),
                    total-lost: (+ (get total-lost current-stats) amount),
                    bets-placed: (+ (get bets-placed current-stats) u1)
                })
            )
        )

        ;; Update global stats
        (var-set total-bets-placed (+ (var-get total-bets-placed) u1))
        (var-set total-volume (+ (var-get total-volume) amount))

        (ok {
            won: is-winner,
            payout: payout,
            random-value: random-value,
            choice: choice
        })
    )
)

;; Private helper function to generate pseudo-random outcome (0 or 1)
;; Note: This uses block-height and other on-chain data for pseudo-randomness
;; For production use, consider using VRF (Verifiable Random Function) or Chainlink VRF
(define-private (generate-random-outcome)
    (let (
        (hash-input (concat
            (unwrap-panic (to-consensus-buff? stacks-block-height))
            (unwrap-panic (to-consensus-buff? tx-sender))
        ))
        (hash-output (sha256 hash-input))
    )
        ;; Take first byte and mod 2 to get 0 or 1
        (mod (buff-to-uint-simple hash-output) u2)
    )
)

;; Helper to convert buffer to uint by taking first byte
(define-private (buff-to-uint-simple (buffer (buff 32)))
    (match (element-at? buffer u0)
        byte-val (unwrap-panic (from-consensus-buff? uint (concat 0x000000000000000f byte-val)))
        u0
    )
)
