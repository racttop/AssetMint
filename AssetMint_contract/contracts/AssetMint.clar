;; AssetMint - Cross-chain AMM for minting and tokenizing assets backed by sBTC
;; Version: 1.0.0
;; Summary: Primary AMM for creating tokenized real-world or digital assets with sBTC collateral
;; Description: Facilitates the creation, management, and trading of tokenized assets backed by sBTC on Stacks

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ASSET-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-COLLATERAL (err u102))
(define-constant ERR-ASSET-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-ASSET-PAUSED (err u105))
(define-constant ERR-INSUFFICIENT-BALANCE (err u106))
(define-constant ERR-COLLATERAL-RATIO-TOO-LOW (err u107))
(define-constant ERR-INVALID-PARAMETERS (err u108))

;; Minimum collateralization ratio (150% = 15000 basis points)
(define-constant MIN-COLLATERAL-RATIO u15000)
(define-constant BASIS-POINTS u10000)

;; Data Variables
(define-data-var asset-nonce uint u0)
(define-data-var protocol-fee-rate uint u50) ;; 0.5% fee in basis points
(define-data-var protocol-treasury principal CONTRACT-OWNER)
(define-data-var paused bool false)

;; Data Maps

;; Asset registry - stores metadata for each tokenized asset
(define-map assets
    { asset-id: uint }
    {
        creator: principal,
        name: (string-ascii 64),
        symbol: (string-ascii 10),
        total-supply: uint,
        collateral-locked: uint,
        collateral-ratio: uint,
        is-active: bool,
        created-at: uint
    }
)

;; User balances for each asset
(define-map asset-balances
    { asset-id: uint, owner: principal }
    { balance: uint }
)

;; Collateral deposits per user per asset
(define-map collateral-deposits
    { asset-id: uint, depositor: principal }
    { amount: uint }
)

;; Asset allowances for transfers
(define-map allowances
    { asset-id: uint, owner: principal, spender: principal }
    { amount: uint }
)

;; Private Functions

;; Calculate required collateral based on asset amount and ratio
(define-private (calculate-required-collateral (asset-amount uint) (collateral-ratio uint))
    (/ (* asset-amount collateral-ratio) BASIS-POINTS)
)

;; Calculate protocol fee
(define-private (calculate-fee (amount uint))
    (/ (* amount (var-get protocol-fee-rate)) BASIS-POINTS)
)

;; Read-Only Functions

;; Get asset details
(define-read-only (get-asset (asset-id uint))
    (map-get? assets { asset-id: asset-id })
)

;; Get user balance for a specific asset
(define-read-only (get-balance (asset-id uint) (owner principal))
    (default-to
        { balance: u0 }
        (map-get? asset-balances { asset-id: asset-id, owner: owner })
    )
)

;; Get collateral deposit amount
(define-read-only (get-collateral (asset-id uint) (depositor principal))
    (default-to
        { amount: u0 }
        (map-get? collateral-deposits { asset-id: asset-id, depositor: depositor })
    )
)

;; Get allowance
(define-read-only (get-allowance (asset-id uint) (owner principal) (spender principal))
    (default-to
        { amount: u0 }
        (map-get? allowances { asset-id: asset-id, owner: owner, spender: spender })
    )
)

;; Get current asset nonce
(define-read-only (get-asset-nonce)
    (ok (var-get asset-nonce))
)

;; Get protocol fee rate
(define-read-only (get-protocol-fee-rate)
    (ok (var-get protocol-fee-rate))
)

;; Check if contract is paused
(define-read-only (is-paused)
    (ok (var-get paused))
)

;; Calculate health ratio for an asset (current collateral vs required)
(define-read-only (get-health-ratio (asset-id uint))
    (match (map-get? assets { asset-id: asset-id })
        asset-data
        (let
            (
                (total-supply (get total-supply asset-data))
                (collateral (get collateral-locked asset-data))
                (ratio (get collateral-ratio asset-data))
            )
            (if (is-eq total-supply u0)
                (ok u0)
                (ok (/ (* collateral BASIS-POINTS) (* total-supply ratio)))
            )
        )
        ERR-ASSET-NOT-FOUND
    )
)

;; Public Functions

;; Create a new tokenized asset backed by sBTC
(define-public (create-asset
    (name (string-ascii 64))
    (symbol (string-ascii 10))
    (initial-supply uint)
    (collateral-ratio uint)
    (collateral-amount uint)
)
    (let
        (
            (new-asset-id (+ (var-get asset-nonce) u1))
            (required-collateral (calculate-required-collateral initial-supply collateral-ratio))
        )
        ;; Validations
        (asserts! (not (var-get paused)) ERR-ASSET-PAUSED)
        (asserts! (> initial-supply u0) ERR-INVALID-AMOUNT)
        (asserts! (>= collateral-ratio MIN-COLLATERAL-RATIO) ERR-COLLATERAL-RATIO-TOO-LOW)
        (asserts! (>= collateral-amount required-collateral) ERR-INSUFFICIENT-COLLATERAL)

        ;; In a real implementation, this would transfer sBTC from the user
        ;; For now, we'll simulate the collateral deposit
        ;; (try! (stx-transfer? collateral-amount tx-sender (as-contract tx-sender)))

        ;; Create the asset
        (map-set assets
            { asset-id: new-asset-id }
            {
                creator: tx-sender,
                name: name,
                symbol: symbol,
                total-supply: initial-supply,
                collateral-locked: collateral-amount,
                collateral-ratio: collateral-ratio,
                is-active: true,
                created-at: stacks-block-height
            }
        )

        ;; Mint initial supply to creator
        (map-set asset-balances
            { asset-id: new-asset-id, owner: tx-sender }
            { balance: initial-supply }
        )

        ;; Record collateral deposit
        (map-set collateral-deposits
            { asset-id: new-asset-id, depositor: tx-sender }
            { amount: collateral-amount }
        )

        ;; Increment nonce
        (var-set asset-nonce new-asset-id)

        (ok new-asset-id)
    )
)

;; Mint additional tokens for an existing asset (requires additional collateral)
(define-public (mint-tokens (asset-id uint) (amount uint) (collateral-amount uint))
    (let
        (
            (asset-data (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
            (current-balance (get balance (get-balance asset-id tx-sender)))
            (current-collateral (get amount (get-collateral asset-id tx-sender)))
            (required-collateral (calculate-required-collateral amount (get collateral-ratio asset-data)))
        )
        ;; Validations
        (asserts! (not (var-get paused)) ERR-ASSET-PAUSED)
        (asserts! (get is-active asset-data) ERR-ASSET-PAUSED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= collateral-amount required-collateral) ERR-INSUFFICIENT-COLLATERAL)

        ;; Update asset data
        (map-set assets
            { asset-id: asset-id }
            (merge asset-data {
                total-supply: (+ (get total-supply asset-data) amount),
                collateral-locked: (+ (get collateral-locked asset-data) collateral-amount)
            })
        )

        ;; Update user balance
        (map-set asset-balances
            { asset-id: asset-id, owner: tx-sender }
            { balance: (+ current-balance amount) }
        )

        ;; Update collateral deposit
        (map-set collateral-deposits
            { asset-id: asset-id, depositor: tx-sender }
            { amount: (+ current-collateral collateral-amount) }
        )

        (ok true)
    )
)

;; Burn tokens and reclaim collateral
(define-public (burn-tokens (asset-id uint) (amount uint))
    (let
        (
            (asset-data (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
            (current-balance (get balance (get-balance asset-id tx-sender)))
            (current-collateral (get amount (get-collateral asset-id tx-sender)))
            (collateral-to-return (calculate-required-collateral amount (get collateral-ratio asset-data)))
        )
        ;; Validations
        (asserts! (not (var-get paused)) ERR-ASSET-PAUSED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= current-balance amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (>= current-collateral collateral-to-return) ERR-INSUFFICIENT-COLLATERAL)

        ;; Update asset data
        (map-set assets
            { asset-id: asset-id }
            (merge asset-data {
                total-supply: (- (get total-supply asset-data) amount),
                collateral-locked: (- (get collateral-locked asset-data) collateral-to-return)
            })
        )

        ;; Update user balance
        (map-set asset-balances
            { asset-id: asset-id, owner: tx-sender }
            { balance: (- current-balance amount) }
        )

        ;; Update collateral deposit
        (map-set collateral-deposits
            { asset-id: asset-id, depositor: tx-sender }
            { amount: (- current-collateral collateral-to-return) }
        )

        ;; In real implementation, return sBTC collateral to user
        ;; (try! (as-contract (stx-transfer? collateral-to-return tx-sender sender)))

        (ok collateral-to-return)
    )
)

;; Transfer asset tokens between users
(define-public (transfer (asset-id uint) (amount uint) (sender principal) (recipient principal))
    (let
        (
            (sender-balance (get balance (get-balance asset-id sender)))
            (recipient-balance (get balance (get-balance asset-id recipient)))
        )
        ;; Validations
        (asserts! (not (var-get paused)) ERR-ASSET-PAUSED)
        (asserts! (or (is-eq tx-sender sender) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (is-some (map-get? assets { asset-id: asset-id })) ERR-ASSET-NOT-FOUND)

        ;; Update sender balance
        (map-set asset-balances
            { asset-id: asset-id, owner: sender }
            { balance: (- sender-balance amount) }
        )

        ;; Update recipient balance
        (map-set asset-balances
            { asset-id: asset-id, owner: recipient }
            { balance: (+ recipient-balance amount) }
        )

        (ok true)
    )
)

;; Approve spender to transfer tokens on behalf of owner
(define-public (approve (asset-id uint) (spender principal) (amount uint))
    (begin
        (asserts! (not (var-get paused)) ERR-ASSET-PAUSED)
        (asserts! (is-some (map-get? assets { asset-id: asset-id })) ERR-ASSET-NOT-FOUND)

        (map-set allowances
            { asset-id: asset-id, owner: tx-sender, spender: spender }
            { amount: amount }
        )

        (ok true)
    )
)

;; Transfer tokens using allowance
(define-public (transfer-from (asset-id uint) (amount uint) (owner principal) (recipient principal))
    (let
        (
            (allowance (get amount (get-allowance asset-id owner tx-sender)))
            (owner-balance (get balance (get-balance asset-id owner)))
            (recipient-balance (get balance (get-balance asset-id recipient)))
        )
        ;; Validations
        (asserts! (not (var-get paused)) ERR-ASSET-PAUSED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= allowance amount) ERR-NOT-AUTHORIZED)
        (asserts! (>= owner-balance amount) ERR-INSUFFICIENT-BALANCE)

        ;; Update allowance
        (map-set allowances
            { asset-id: asset-id, owner: owner, spender: tx-sender }
            { amount: (- allowance amount) }
        )

        ;; Update owner balance
        (map-set asset-balances
            { asset-id: asset-id, owner: owner }
            { balance: (- owner-balance amount) }
        )

        ;; Update recipient balance
        (map-set asset-balances
            { asset-id: asset-id, owner: recipient }
            { balance: (+ recipient-balance amount) }
        )

        (ok true)
    )
)

;; Admin Functions

;; Toggle pause state (only contract owner)
(define-public (set-paused (paused-state bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set paused paused-state)
        (ok true)
    )
)

;; Update protocol fee rate (only contract owner)
(define-public (set-protocol-fee-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-rate u1000) ERR-INVALID-PARAMETERS) ;; Max 10% fee
        (var-set protocol-fee-rate new-rate)
        (ok true)
    )
)

;; Update protocol treasury (only contract owner)
(define-public (set-protocol-treasury (new-treasury principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set protocol-treasury new-treasury)
        (ok true)
    )
)

;; Pause/unpause a specific asset (only contract owner)
(define-public (set-asset-active (asset-id uint) (active bool))
    (let
        (
            (asset-data (unwrap! (map-get? assets { asset-id: asset-id }) ERR-ASSET-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (map-set assets
            { asset-id: asset-id }
            (merge asset-data { is-active: active })
        )

        (ok true)
    )
)
