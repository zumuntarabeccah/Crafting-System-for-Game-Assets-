(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-materials (err u102))
(define-constant err-invalid-recipe (err u103))
(define-constant err-item-already-exists (err u104))
(define-constant err-invalid-quantity (err u105))
(define-constant err-max-rarity (err u106))
(define-constant err-enhancement-not-found (err u107))
(define-constant err-item-not-enhanceable (err u108))
(define-constant err-stake-not-found (err u109))
(define-constant err-stake-not-ready (err u110))
(define-constant err-pool-not-found (err u111))
(define-constant err-insufficient-staked (err u112))

(define-data-var next-item-id uint u1)
(define-data-var next-recipe-id uint u1)
(define-data-var next-stake-id uint u1)
(define-data-var next-pool-id uint u1)

(define-map items
  uint
  {
    name: (string-ascii 50),
    rarity: uint,
    item-type: (string-ascii 20),
    tradeable: bool
  }
)

(define-map recipes
  uint
  {
    output-item: uint,
    output-quantity: uint,
    materials: (list 5 {item-id: uint, quantity: uint}),
    active: bool
  }
)

(define-map player-inventory
  {player: principal, item-id: uint}
  uint
)

(define-map item-owners
  uint
  principal
)

(define-map staking-pools
  uint
  {
    item-type: (string-ascii 20),
    reward-item: uint,
    reward-rate: uint,
    min-duration: uint,
    penalty-rate: uint,
    active: bool
  }
)

(define-map stakes
  uint
  {
    staker: principal,
    pool-id: uint,
    item-id: uint,
    quantity: uint,
    start-block: uint,
    duration: uint,
    claimed: bool
  }
)

(define-map player-stakes
  principal
  (list 20 uint)
)

(define-read-only (get-contract-owner)
  contract-owner
)

(define-read-only (get-item (item-id uint))
  (map-get? items item-id)
)

(define-read-only (get-recipe (recipe-id uint))
  (map-get? recipes recipe-id)
)

(define-read-only (get-player-item-balance (player principal) (item-id uint))
  (default-to u0 (map-get? player-inventory {player: player, item-id: item-id}))
)

(define-read-only (get-next-item-id)
  (var-get next-item-id)
)

(define-read-only (get-next-recipe-id)
  (var-get next-recipe-id)
)

(define-read-only (get-staking-pool (pool-id uint))
  (map-get? staking-pools pool-id)
)

(define-read-only (get-stake (stake-id uint))
  (map-get? stakes stake-id)
)

(define-read-only (get-player-stakes (player principal))
  (default-to (list) (map-get? player-stakes player))
)

(define-read-only (get-next-stake-id)
  (var-get next-stake-id)
)

(define-read-only (get-next-pool-id)
  (var-get next-pool-id)
)

(define-read-only (check-crafting-materials (player principal) (recipe-id uint))
  (match (map-get? recipes recipe-id)
    recipe-data
      (let
        (
          (materials (get materials recipe-data))
        )
        (fold check-material-availability materials {player: player, can-craft: true})
      )
    {player: player, can-craft: false}
  )
)

(define-private (check-material-availability 
  (material {item-id: uint, quantity: uint})
  (state {player: principal, can-craft: bool})
)
  (let
    (
      (player-balance (get-player-item-balance (get player state) (get item-id material)))
      (required-quantity (get quantity material))
    )
    {
      player: (get player state),
      can-craft: (and (get can-craft state) (>= player-balance required-quantity))
    }
  )
)

(define-public (create-item 
  (name (string-ascii 50))
  (rarity uint)
  (item-type (string-ascii 20))
  (tradeable bool)
)
  (let
    (
      (item-id (var-get next-item-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? items item-id)) err-item-already-exists)
    
    (map-set items item-id 
      {
        name: name,
        rarity: rarity,
        item-type: item-type,
        tradeable: tradeable
      }
    )
    (var-set next-item-id (+ item-id u1))
    (ok item-id)
  )
)

(define-public (create-recipe
  (output-item uint)
  (output-quantity uint)
  (materials (list 5 {item-id: uint, quantity: uint}))
)
  (let
    (
      (recipe-id (var-get next-recipe-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? items output-item)) err-not-found)
    (asserts! (> output-quantity u0) err-invalid-quantity)
    (asserts! (> (len materials) u0) err-invalid-recipe)
    
    (map-set recipes recipe-id
      {
        output-item: output-item,
        output-quantity: output-quantity,
        materials: materials,
        active: true
      }
    )
    (var-set next-recipe-id (+ recipe-id u1))
    (ok recipe-id)
  )
)

(define-public (mint-item (item-id uint) (quantity uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? items item-id)) err-not-found)
    (asserts! (> quantity u0) err-invalid-quantity)
    
    (let
      (
        (current-balance (get-player-item-balance recipient item-id))
        (new-balance (+ current-balance quantity))
      )
      (map-set player-inventory {player: recipient, item-id: item-id} new-balance)
      (ok new-balance)
    )
  )
)

;; (define-public (craft-item (recipe-id uint))
;;   (let
;;     (
;;       (recipe-data (unwrap! (map-get? recipes recipe-id) err-not-found))
;;       (output-item (get output-item recipe-data))
;;       (output-quantity (get output-quantity recipe-data))
;;       (materials (get materials recipe-data))
;;       (can-craft-check (check-crafting-materials tx-sender recipe-id))
;;     )
;;     (asserts! (get active recipe-data) err-invalid-recipe)
;;     (asserts! (get can-craft can-craft-check) err-insufficient-materials)
    
;;     (try! (consume-materials tx-sender materials))
;;     (try! (add-crafted-item tx-sender output-item output-quantity))
;;     (ok true)
;;   )
;; )

(define-private (consume-materials (player principal) (materials (list 5 {item-id: uint, quantity: uint})))
  (let ((result (fold consume-single-material materials {player: player, success: true})))
    (if (get success result)
      (ok true)
      err-insufficient-materials
    )
  )
)

(define-private (consume-single-material 
  (material {item-id: uint, quantity: uint})
  (state {player: principal, success: bool})
)
  (let
    (
      (player (get player state))
      (item-id (get item-id material))
      (quantity (get quantity material))
      (current-balance (get-player-item-balance player item-id))
      (new-balance (- current-balance quantity))
    )
    (if (get success state)
      (begin
        (map-set player-inventory {player: player, item-id: item-id} new-balance)
        {player: player, success: true}
      )
      state
    )
  )
)

(define-private (add-crafted-item (player principal) (item-id uint) (quantity uint))
  (let
    (
      (current-balance (get-player-item-balance player item-id))
      (new-balance (+ current-balance quantity))
    )
    (map-set player-inventory {player: player, item-id: item-id} new-balance)
    (ok new-balance)
  )
)

(define-public (transfer-item (item-id uint) (quantity uint) (recipient principal))
  (let
    (
      (item-data (unwrap! (map-get? items item-id) err-not-found))
      (sender-balance (get-player-item-balance tx-sender item-id))
      (recipient-balance (get-player-item-balance recipient item-id))
    )
    (asserts! (get tradeable item-data) err-invalid-recipe)
    (asserts! (>= sender-balance quantity) err-insufficient-materials)
    (asserts! (> quantity u0) err-invalid-quantity)
    
    (map-set player-inventory {player: tx-sender, item-id: item-id} (- sender-balance quantity))
    (map-set player-inventory {player: recipient, item-id: item-id} (+ recipient-balance quantity))
    (ok true)
  )
)

(define-public (toggle-recipe-status (recipe-id uint))
  (let
    (
      (recipe-data (unwrap! (map-get? recipes recipe-id) err-not-found))
      (current-status (get active recipe-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set recipes recipe-id
      (merge recipe-data {active: (not current-status)})
    )
    (ok (not current-status))
  )
)

(define-public (burn-item (item-id uint) (quantity uint))
  (let
    (
      (current-balance (get-player-item-balance tx-sender item-id))
    )
    (asserts! (is-some (map-get? items item-id)) err-not-found)
    (asserts! (>= current-balance quantity) err-insufficient-materials)
    (asserts! (> quantity u0) err-invalid-quantity)
    
    (map-set player-inventory {player: tx-sender, item-id: item-id} (- current-balance quantity))
    (ok true)
  )
)

(define-read-only (get-all-player-items (player principal))
  (ok player)
)

;; (define-public (batch-transfer 
;;   (transfers (list 10 {item-id: uint, quantity: uint, recipient: principal}))
;; )
;;   (fold process-transfer transfers {sender: tx-sender, success: true})
;; )

(define-private (process-transfer 
  (transfer {item-id: uint, quantity: uint, recipient: principal})
  (state {sender: principal, success: bool})
)
  (if (get success state)
    (match (transfer-item (get item-id transfer) (get quantity transfer) (get recipient transfer))
      success {sender: (get sender state), success: true}
      error {sender: (get sender state), success: false}
    )
    state
  )
)



(define-data-var next-enhancement-id uint u1)

(define-map enhancement-recipes
  uint
  {
    base-item: uint,
    target-rarity: uint,
    materials: (list 3 {item-id: uint, quantity: uint}),
    success-rate: uint,
    active: bool
  }
)

(define-map item-enhancement-levels
  {player: principal, item-id: uint}
  uint
)

(define-read-only (get-enhancement-recipe (enhancement-id uint))
  (map-get? enhancement-recipes enhancement-id)
)

(define-read-only (get-item-enhancement-level (player principal) (item-id uint))
  (default-to u0 (map-get? item-enhancement-levels {player: player, item-id: item-id}))
)

(define-read-only (get-next-enhancement-id)
  (var-get next-enhancement-id)
)

(define-public (create-enhancement-recipe
  (base-item uint)
  (target-rarity uint)
  (materials (list 3 {item-id: uint, quantity: uint}))
  (success-rate uint)
)
  (let
    (
      (enhancement-id (var-get next-enhancement-id))
      (base-item-data (unwrap! (map-get? items base-item) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> target-rarity (get rarity base-item-data)) err-invalid-quantity)
    (asserts! (<= target-rarity u10) err-max-rarity)
    (asserts! (<= success-rate u100) err-invalid-quantity)
    (asserts! (> (len materials) u0) err-invalid-recipe)
    
    (map-set enhancement-recipes enhancement-id
      {
        base-item: base-item,
        target-rarity: target-rarity,
        materials: materials,
        success-rate: success-rate,
        active: true
      }
    )
    (var-set next-enhancement-id (+ enhancement-id u1))
    (ok enhancement-id)
  )
)

;; (define-public (enhance-item (enhancement-id uint))
;;   (let
;;     (
;;       (enhancement-data (unwrap! (map-get? enhancement-recipes enhancement-id) err-enhancement-not-found))
;;       (base-item (get base-item enhancement-data))
;;       (target-rarity (get target-rarity enhancement-data))
;;       (materials (get materials enhancement-data))
;;       (player-has-item (> (get-player-item-balance tx-sender base-item) u0))
;;       (can-craft-check (check-enhancement-materials tx-sender enhancement-id))
;;     )
;;     (asserts! (get active enhancement-data) err-enhancement-not-found)
;;     (asserts! player-has-item err-insufficient-materials)
;;     (asserts! (get can-craft can-craft-check) err-insufficient-materials)
    
;;     (try! (consume-enhancement-materials tx-sender materials))
;;     (try! (burn-item base-item u1))
;;     (try! (create-enhanced-item tx-sender base-item target-rarity))
;;     (ok true)
;;   )
;; )

(define-read-only (check-enhancement-materials (player principal) (enhancement-id uint))
  (match (map-get? enhancement-recipes enhancement-id)
    enhancement-data
      (let
        (
          (materials (get materials enhancement-data))
        )
        (fold check-material-availability materials {player: player, can-craft: true})
      )
    {player: player, can-craft: false}
  )
)

(define-private (consume-enhancement-materials (player principal) (materials (list 3 {item-id: uint, quantity: uint})))
  (let ((result (fold consume-single-material materials {player: player, success: true})))
    (if (get success result)
      (ok true)
      err-insufficient-materials
    )
  )
)

;; (define-private (create-enhanced-item (player principal) (base-item uint) (new-rarity uint))
;;   (let
;;     (
;;       (base-item-data (unwrap! (map-get? items base-item) err-not-found))
;;       (enhanced-item-id (var-get next-item-id))
;;       (enhanced-name (concat (get name base-item-data) "+"))
;;       (truncated-name (substr enhanced-name u0 u50))
;;     )
;;     (map-set items enhanced-item-id
;;       {
;;         name: truncated-name,
;;         rarity: new-rarity,
;;         item-type: (get item-type base-item-data),
;;         tradeable: (get tradeable base-item-data)
;;       }
;;     )
;;     (var-set next-item-id (+ enhanced-item-id u1))
;;     (try! (add-crafted-item player enhanced-item-id u1))
    
;;     (let
;;       (
;;         (current-level (get-item-enhancement-level player base-item))
;;         (new-level (+ current-level u1))
;;       )
;;       (map-set item-enhancement-levels {player: player, item-id: enhanced-item-id} new-level)
;;       (ok enhanced-item-id)
;;     )
;;   )
;; )

(define-public (toggle-enhancement-status (enhancement-id uint))
  (let
    (
      (enhancement-data (unwrap! (map-get? enhancement-recipes enhancement-id) err-enhancement-not-found))
      (current-status (get active enhancement-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set enhancement-recipes enhancement-id
      (merge enhancement-data {active: (not current-status)})
    )
    (ok (not current-status))
  )
)

(define-public (create-staking-pool
  (item-type (string-ascii 20))
  (reward-item uint)
  (reward-rate uint)
  (min-duration uint)
  (penalty-rate uint)
)
  (let
    (
      (pool-id (var-get next-pool-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? items reward-item)) err-not-found)
    (asserts! (> reward-rate u0) err-invalid-quantity)
    (asserts! (> min-duration u0) err-invalid-quantity)
    (asserts! (<= penalty-rate u100) err-invalid-quantity)
    
    (map-set staking-pools pool-id
      {
        item-type: item-type,
        reward-item: reward-item,
        reward-rate: reward-rate,
        min-duration: min-duration,
        penalty-rate: penalty-rate,
        active: true
      }
    )
    (var-set next-pool-id (+ pool-id u1))
    (ok pool-id)
  )
)

(define-public (stake-item (pool-id uint) (item-id uint) (quantity uint) (duration uint))
  (let
    (
      (stake-id (var-get next-stake-id))
      (pool-data (unwrap! (map-get? staking-pools pool-id) err-pool-not-found))
      (item-data (unwrap! (map-get? items item-id) err-not-found))
      (player-balance (get-player-item-balance tx-sender item-id))
      (current-stakes (get-player-stakes tx-sender))
    )
    (asserts! (get active pool-data) err-pool-not-found)
    (asserts! (is-eq (get item-type item-data) (get item-type pool-data)) err-invalid-recipe)
    (asserts! (>= player-balance quantity) err-insufficient-materials)
    (asserts! (>= duration (get min-duration pool-data)) err-invalid-quantity)
    (asserts! (> quantity u0) err-invalid-quantity)
    
    (map-set stakes stake-id
      {
        staker: tx-sender,
        pool-id: pool-id,
        item-id: item-id,
        quantity: quantity,
        start-block: stacks-block-height,
        duration: duration,
        claimed: false
      }
    )
    
    (map-set player-stakes tx-sender (unwrap! (as-max-len? (append current-stakes stake-id) u20) err-invalid-quantity))
    (var-set next-stake-id (+ stake-id u1))
    
    (try! (burn-item item-id quantity))
    (ok stake-id)
  )
)

(define-public (claim-stake-rewards (stake-id uint))
  (let
    (
      (stake-data (unwrap! (map-get? stakes stake-id) err-stake-not-found))
      (pool-data (unwrap! (map-get? staking-pools (get pool-id stake-data)) err-pool-not-found))
      (end-block (+ (get start-block stake-data) (get duration stake-data)))
      (is-complete (>= stacks-block-height end-block))
      (reward-quantity (calculate-reward-quantity stake-data pool-data is-complete))
    )
    (asserts! (is-eq tx-sender (get staker stake-data)) err-owner-only)
    (asserts! (not (get claimed stake-data)) err-stake-not-found)
    
    (map-set stakes stake-id (merge stake-data {claimed: true}))
    
    (unwrap-panic (add-crafted-item tx-sender (get item-id stake-data) (get quantity stake-data)))
    (unwrap-panic (add-crafted-item tx-sender (get reward-item pool-data) reward-quantity))
    (ok reward-quantity)
  )
)

(define-public (emergency-unstake (stake-id uint))
  (let
    (
      (stake-data (unwrap! (map-get? stakes stake-id) err-stake-not-found))
      (pool-data (unwrap! (map-get? staking-pools (get pool-id stake-data)) err-pool-not-found))
      (end-block (+ (get start-block stake-data) (get duration stake-data)))
      (penalty-quantity (/ (* (get quantity stake-data) (get penalty-rate pool-data)) u100))
      (return-quantity (- (get quantity stake-data) penalty-quantity))
    )
    (asserts! (is-eq tx-sender (get staker stake-data)) err-owner-only)
    (asserts! (not (get claimed stake-data)) err-stake-not-found)
    (asserts! (< stacks-block-height end-block) err-stake-not-ready)
    
    (map-set stakes stake-id (merge stake-data {claimed: true}))
    (unwrap-panic (add-crafted-item tx-sender (get item-id stake-data) return-quantity))
    (ok return-quantity)
  )
)

(define-public (toggle-pool-status (pool-id uint))
  (let
    (
      (pool-data (unwrap! (map-get? staking-pools pool-id) err-pool-not-found))
      (current-status (get active pool-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set staking-pools pool-id (merge pool-data {active: (not current-status)}))
    (ok (not current-status))
  )
)

(define-read-only (calculate-stake-rewards (stake-id uint))
  (match (map-get? stakes stake-id)
    stake-data
      (match (map-get? staking-pools (get pool-id stake-data))
        pool-data
          (let
            (
              (end-block (+ (get start-block stake-data) (get duration stake-data)))
              (is-complete (>= stacks-block-height end-block))
            )
            (ok (calculate-reward-quantity stake-data pool-data is-complete))
          )
        err-pool-not-found
      )
    err-stake-not-found
  )
)

(define-private (calculate-reward-quantity (stake-data {staker: principal, pool-id: uint, item-id: uint, quantity: uint, start-block: uint, duration: uint, claimed: bool}) (pool-data {item-type: (string-ascii 20), reward-item: uint, reward-rate: uint, min-duration: uint, penalty-rate: uint, active: bool}) (is-complete bool))
  (let
    (
      (base-reward (/ (* (get quantity stake-data) (get reward-rate pool-data)) u100))
    )
    (if is-complete
      base-reward
      u0
    )
  )
)