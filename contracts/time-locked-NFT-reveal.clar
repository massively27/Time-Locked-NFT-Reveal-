(define-non-fungible-token time-locked-nft uint)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-nft-not-found (err u102))
(define-constant err-already-minted (err u103))
(define-constant err-mint-limit-reached (err u104))
(define-constant err-invalid-reveal-time (err u105))
(define-constant err-already-revealed (err u106))
(define-constant err-not-yet-revealed (err u107))
(define-constant err-condition-not-met (err u108))
(define-constant err-invalid-condition-type (err u109))

(define-constant err-already-rented (err u200))
(define-constant err-not-rented (err u201))
(define-constant err-rental-expired (err u202))
(define-constant err-rental-active (err u203))
(define-constant err-insufficient-payment (err u204))

(define-constant err-invalid-royalty (err u500))
(define-constant err-sale-not-found (err u501))
(define-constant err-sale-cancelled (err u502))
(define-constant err-sale-expired (err u503))
(define-constant err-invalid-sale-price (err u504))

(define-constant err-not-staked (err u302))
(define-constant err-already-staked (err u303))
(define-constant err-insufficient-rewards (err u304))

(define-data-var last-token-id uint u0)
(define-data-var mint-limit uint u1000)
(define-data-var mint-price uint u1000000)
(define-data-var base-token-uri (string-ascii 256) "https://api.example.com/metadata/")
(define-data-var hidden-metadata-uri (string-ascii 256) "https://api.example.com/hidden/")

(define-map token-reveal-times uint uint)
(define-map token-revealed uint bool)
(define-map token-custom-metadata uint (string-ascii 256))
(define-map user-mint-count principal uint)
(define-map token-reveal-conditions uint { condition-type: uint, threshold: uint, is-active: bool })
(define-map condition-met-count uint uint)
(define-map token-rentals uint { renter: principal, rental-price: uint, rental-end: uint, is-active: bool })
(define-map rental-earnings principal uint)
(define-map token-sales uint { seller: principal, price: uint, expiry: uint, is-active: bool })
(define-map royalty-recipients principal uint)
(define-data-var royalty-percentage uint u500)
(define-data-var total-sales-volume uint u0)

(define-read-only (get-last-token-id)
  (var-get last-token-id)
)

(define-read-only (get-mint-limit)
  (var-get mint-limit)
)

(define-read-only (get-mint-price)
  (var-get mint-price)
)

(define-read-only (get-token-owner (token-id uint))
  (ok (nft-get-owner? time-locked-nft token-id))
)

(define-read-only (get-token-reveal-time (token-id uint))
  (map-get? token-reveal-times token-id)
)

(define-read-only (is-token-revealed (token-id uint))
  (default-to false (map-get? token-revealed token-id))
)

(define-read-only (can-reveal-token (token-id uint))
  (let ((reveal-time (map-get? token-reveal-times token-id))
        (condition (map-get? token-reveal-conditions token-id)))
    (match reveal-time
      time (if (is-some condition)
             (and (>= stacks-block-height time) (check-reveal-condition token-id))
             (>= stacks-block-height time))
      false
    )
  )
)

(define-read-only (get-user-mint-count (user principal))
  (default-to u0 (map-get? user-mint-count user))
)

(define-read-only (check-reveal-condition (token-id uint))
  (let ((condition (map-get? token-reveal-conditions token-id)))
    (match condition
      cond (let ((condition-type (get condition-type cond))
                 (threshold (get threshold cond))
                 (is-active (get is-active cond)))
             (if is-active
               (if (is-eq condition-type u1)
                 (>= (var-get last-token-id) threshold)
                 (if (is-eq condition-type u2)
                   (>= (default-to u0 (map-get? condition-met-count condition-type)) threshold)
                   false))
               true))
      true
    )
  )
)

(define-read-only (get-reveal-condition (token-id uint))
  (map-get? token-reveal-conditions token-id)
)

(define-read-only (get-rental-info (token-id uint))
  (map-get? token-rentals token-id)
)

(define-read-only (is-rental-active (token-id uint))
  (let ((rental (map-get? token-rentals token-id)))
    (match rental
      rental-info (and (get is-active rental-info) (> (get rental-end rental-info) stacks-block-height))
      false
    )
  )
)

(define-read-only (get-rental-earnings (user principal))
  (default-to u0 (map-get? rental-earnings user))
)

(define-read-only (get-sale-info (token-id uint))
  (map-get? token-sales token-id)
)

(define-read-only (is-for-sale (token-id uint))
  (let ((sale (map-get? token-sales token-id)))
    (match sale
      sale-info (and (get is-active sale-info) (> (get expiry sale-info) stacks-block-height))
      false
    )
  )
)

(define-read-only (get-royalty-earnings (recipient principal))
  (default-to u0 (map-get? royalty-recipients recipient))
)

(define-read-only (get-royalty-percentage)
  (var-get royalty-percentage)
)

(define-read-only (get-total-sales-volume)
  (var-get total-sales-volume)
)

;; (define-read-only (get-token-uri (token-id uint))
;;   (let ((is-revealed (is-token-revealed token-id))
;;         (can-reveal (can-reveal-token token-id)))
;;     (if (and is-revealed can-reveal)
;;       (match (map-get? token-custom-metadata token-id)
;;         custom-uri (ok (some custom-uri))
;;         (ok (some (concat (var-get base-token-uri) (uint-to-ascii token-id))))
;;       )
;;       (ok (some (var-get hidden-metadata-uri)))
;;     )
;;   )
;; )

(define-public (set-mint-limit (new-limit uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set mint-limit new-limit)
    (ok true)
  )
)

(define-public (set-mint-price (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set mint-price new-price)
    (ok true)
  )
)

(define-public (set-base-token-uri (new-uri (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set base-token-uri new-uri)
    (ok true)
  )
)

(define-public (set-hidden-metadata-uri (new-uri (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set hidden-metadata-uri new-uri)
    (ok true)
  )
)

(define-public (mint-nft (reveal-blocks-delay uint))
  (let ((token-id (+ (var-get last-token-id) u1))
        (current-mint-count (get-user-mint-count tx-sender))
        (reveal-time (+ stacks-block-height reveal-blocks-delay)))
    (asserts! (< (var-get last-token-id) (var-get mint-limit)) err-mint-limit-reached)
    (asserts! (> reveal-blocks-delay u0) err-invalid-reveal-time)
    (try! (stx-transfer? (var-get mint-price) tx-sender contract-owner))
    (try! (nft-mint? time-locked-nft token-id tx-sender))
    (map-set token-reveal-times token-id reveal-time)
    (map-set token-revealed token-id false)
    (map-set user-mint-count tx-sender (+ current-mint-count u1))
    (var-set last-token-id token-id)
    (ok token-id)
  )
)

(define-public (mint-nft-with-custom-metadata (reveal-blocks-delay uint) (custom-metadata (string-ascii 256)))
  (let ((token-id (+ (var-get last-token-id) u1))
        (current-mint-count (get-user-mint-count tx-sender))
        (reveal-time (+ stacks-block-height reveal-blocks-delay)))
    (asserts! (< (var-get last-token-id) (var-get mint-limit)) err-mint-limit-reached)
    (asserts! (> reveal-blocks-delay u0) err-invalid-reveal-time)
    (try! (stx-transfer? (* (var-get mint-price) u2) tx-sender contract-owner))
    (try! (nft-mint? time-locked-nft token-id tx-sender))
    (map-set token-reveal-times token-id reveal-time)
    (map-set token-revealed token-id false)
    (map-set token-custom-metadata token-id custom-metadata)
    (map-set user-mint-count tx-sender (+ current-mint-count u1))
    (var-set last-token-id token-id)
    (ok token-id)
  )
)

(define-public (reveal-token (token-id uint))
  (let ((token-owner (unwrap! (nft-get-owner? time-locked-nft token-id) err-nft-not-found))
        (reveal-time (unwrap! (map-get? token-reveal-times token-id) err-nft-not-found))
        (already-revealed (is-token-revealed token-id))
        (can-reveal (can-reveal-token token-id)))
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (>= stacks-block-height reveal-time) err-not-yet-revealed)
    (asserts! (not already-revealed) err-already-revealed)
    (asserts! can-reveal err-condition-not-met)
    (map-set token-revealed token-id true)
    (ok true)
  )
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-token-owner)
    (nft-transfer? time-locked-nft token-id sender recipient)
  )
)

(define-public (owner-mint (recipient principal) (reveal-blocks-delay uint))
  (let ((token-id (+ (var-get last-token-id) u1))
        (reveal-time (+ stacks-block-height reveal-blocks-delay)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< (var-get last-token-id) (var-get mint-limit)) err-mint-limit-reached)
    (asserts! (> reveal-blocks-delay u0) err-invalid-reveal-time)
    (try! (nft-mint? time-locked-nft token-id recipient))
    (map-set token-reveal-times token-id reveal-time)
    (map-set token-revealed token-id false)
    (var-set last-token-id token-id)
    (ok token-id)
  )
)

(define-public (batch-mint (recipients (list 10 principal)) (reveal-blocks-delay uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> reveal-blocks-delay u0) err-invalid-reveal-time)
    (ok (map batch-mint-helper recipients))
  )
)

(define-private (batch-mint-helper (recipient principal))
  (let ((token-id (+ (var-get last-token-id) u1))
        (reveal-time (+ stacks-block-height u144)))
    (if (< (var-get last-token-id) (var-get mint-limit))
      (begin
        (unwrap-panic (nft-mint? time-locked-nft token-id recipient))
        (map-set token-reveal-times token-id reveal-time)
        (map-set token-revealed token-id false)
        (var-set last-token-id token-id)
        token-id
      )
      u0
    )
  )
)

(define-public (emergency-reveal (token-id uint))
  (let ((token-exists (is-some (nft-get-owner? time-locked-nft token-id))))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! token-exists err-nft-not-found)
    (map-set token-revealed token-id true)
    (ok true)
  )
)

(define-read-only (get-contract-info)
  {
    total-supply: (var-get last-token-id),
    mint-limit: (var-get mint-limit),
    mint-price: (var-get mint-price),
    base-uri: (var-get base-token-uri),
    hidden-uri: (var-get hidden-metadata-uri),
    contract-owner: contract-owner
  }
)

(define-read-only (get-token-info (token-id uint))
  (let ((owner (nft-get-owner? time-locked-nft token-id))
        (reveal-time (map-get? token-reveal-times token-id))
        (is-revealed (is-token-revealed token-id))
        (can-reveal (can-reveal-token token-id)))
    (if (is-some owner)
      (ok {
        owner: owner,
        reveal-time: reveal-time,
        is-revealed: is-revealed,
        can-reveal: can-reveal,
        current-block: stacks-block-height
      })
      err-nft-not-found
    )
  )
)

;; (define-private (uint-to-ascii (value uint))
;;   (if (is-eq value u0)
;;     "0"
;;     (unwrap-panic (as-max-len? (fold uint-to-ascii-inner 0x000000000000000000000000000000000000000000000000000000000000000000000000 {value: value, result: ""}))))
;;   )

(define-private (uint-to-ascii-inner (byte (buff 1)) (context {value: uint, result: (string-ascii 256)}))
  (if (> (get value context) u0)
    {
      value: (/ (get value context) u10),
      result: (unwrap-panic (as-max-len? (concat (unwrap-panic (element-at "0123456789" (mod (get value context) u10))) (get result context)) u256))
    }
    context
  )
)


(define-trait nft-trait
  (
    (get-token-owner (uint) (response (optional principal) uint))
    (transfer (uint principal principal) (response bool uint))
  )
)



(define-map staked-nfts
  { nft-contract: principal, token-id: uint }
  {
    owner: principal,
    stake-time: uint,
    last-claim: uint,
    is-revealed: bool
  }
)

(define-map user-stakes principal (list 50 { nft-contract: principal, token-id: uint }))
(define-map reward-rates principal uint)

(define-data-var base-reward-rate uint u100)
(define-data-var unrevealed-multiplier uint u150)
(define-data-var reward-token-balance uint u1000000000)

(define-public (stake-nft (nft-contract <nft-trait>) (token-id uint) (is-revealed bool))
  (let ((nft-owner (unwrap! (unwrap! (contract-call? nft-contract get-token-owner token-id) (err u999)) (err u999)))
        (stake-key { nft-contract: (contract-of nft-contract), token-id: token-id }))
    (asserts! (is-eq tx-sender nft-owner) err-not-token-owner)
    (asserts! (is-none (map-get? staked-nfts stake-key)) err-already-staked)
    (try! (contract-call? nft-contract transfer token-id tx-sender (as-contract tx-sender)))
    (map-set staked-nfts stake-key
      {
        owner: tx-sender,
        stake-time: stacks-block-height,
        last-claim: stacks-block-height,
        is-revealed: is-revealed
      })
    (ok true)
  )
)

(define-public (unstake-nft (nft-contract <nft-trait>) (token-id uint))
  (let ((stake-key { nft-contract: (contract-of nft-contract), token-id: token-id })
        (stake-info (unwrap! (map-get? staked-nfts stake-key) err-not-staked)))
    (asserts! (is-eq tx-sender (get owner stake-info)) err-not-token-owner)
    (try! (claim-rewards-internal nft-contract token-id))
    (try! (as-contract (contract-call? nft-contract transfer token-id tx-sender (get owner stake-info))))
    (map-delete staked-nfts stake-key)
    (ok true)
  )
)

(define-public (claim-rewards (nft-contract <nft-trait>) (token-id uint))
  (claim-rewards-internal nft-contract token-id)
)

(define-private (claim-rewards-internal (nft-contract <nft-trait>) (token-id uint))
  (let ((stake-key { nft-contract: (contract-of nft-contract), token-id: token-id })
        (stake-info (unwrap! (map-get? staked-nfts stake-key) err-not-staked))
        (blocks-staked (- stacks-block-height (get last-claim stake-info)))
        (base-reward (* blocks-staked (var-get base-reward-rate)))
        (multiplier (if (get is-revealed stake-info) u100 (var-get unrevealed-multiplier)))
        (total-reward (/ (* base-reward multiplier) u100)))
    (asserts! (is-eq tx-sender (get owner stake-info)) err-not-token-owner)
    (asserts! (<= total-reward (var-get reward-token-balance)) err-insufficient-rewards)
    (var-set reward-token-balance (- (var-get reward-token-balance) total-reward))
    (try! (stx-transfer? total-reward (as-contract tx-sender) tx-sender))
    (map-set staked-nfts stake-key (merge stake-info { last-claim: stacks-block-height }))
    (ok total-reward)
  )
)

(define-read-only (get-pending-rewards (nft-contract principal) (token-id uint))
  (let ((stake-key { nft-contract: nft-contract, token-id: token-id })
        (stake-info (map-get? staked-nfts stake-key)))
    (match stake-info
      info (let ((blocks-staked (- stacks-block-height (get last-claim info)))
                 (base-reward (* blocks-staked (var-get base-reward-rate)))
                 (multiplier (if (get is-revealed info) u100 (var-get unrevealed-multiplier))))
             (some (/ (* base-reward multiplier) u100)))
      none
    )
  )
)

(define-public (fund-rewards)
  (begin
    (var-set reward-token-balance (+ (var-get reward-token-balance) stx-liquid-supply))
    (ok true)
  )
)

(define-public (set-reveal-condition (token-id uint) (condition-type uint) (threshold uint))
  (let ((token-owner (unwrap! (nft-get-owner? time-locked-nft token-id) err-nft-not-found)))
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (not (is-token-revealed token-id)) err-already-revealed)
    (asserts! (<= condition-type u2) err-invalid-condition-type)
    (asserts! (> threshold u0) err-invalid-condition-type)
    (map-set token-reveal-conditions token-id 
      { condition-type: condition-type, threshold: threshold, is-active: true })
    (ok true)
  )
)

(define-public (remove-reveal-condition (token-id uint))
  (let ((token-owner (unwrap! (nft-get-owner? time-locked-nft token-id) err-nft-not-found)))
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (not (is-token-revealed token-id)) err-already-revealed)
    (map-delete token-reveal-conditions token-id)
    (ok true)
  )
)

(define-public (trigger-condition-milestone (condition-type uint))
  (let ((current-count (default-to u0 (map-get? condition-met-count condition-type))))
    (map-set condition-met-count condition-type (+ current-count u1))
    (ok (+ current-count u1))
  )
)

(define-read-only (get-stake-info (nft-contract principal) (token-id uint))
  (map-get? staked-nfts { nft-contract: nft-contract, token-id: token-id })
)

(define-public (list-for-rent (token-id uint) (rental-price uint) (rental-duration uint))
  (let ((token-owner (unwrap! (nft-get-owner? time-locked-nft token-id) err-nft-not-found))
        (rental-end (+ stacks-block-height rental-duration)))
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (is-none (map-get? token-rentals token-id)) err-already-rented)
    (asserts! (> rental-price u0) err-insufficient-payment)
    (asserts! (> rental-duration u0) err-insufficient-payment)
    (map-set token-rentals token-id 
      { renter: tx-sender, rental-price: rental-price, rental-end: rental-end, is-active: false })
    (ok true)
  )
)

(define-public (rent-nft (token-id uint))
  (let ((rental (unwrap! (map-get? token-rentals token-id) err-not-rented))
        (token-owner (unwrap! (nft-get-owner? time-locked-nft token-id) err-nft-not-found))
        (rental-price (get rental-price rental))
        (rental-end (get rental-end rental)))
    (asserts! (not (get is-active rental)) err-already-rented)
    (asserts! (> rental-end stacks-block-height) err-rental-expired)
    (asserts! (not (is-eq tx-sender token-owner)) err-not-token-owner)
    (try! (stx-transfer? rental-price tx-sender token-owner))
    (map-set token-rentals token-id (merge rental { renter: tx-sender, is-active: true }))
    (map-set rental-earnings token-owner (+ (get-rental-earnings token-owner) rental-price))
    (ok true)
  )
)

(define-public (end-rental (token-id uint))
  (let ((rental (unwrap! (map-get? token-rentals token-id) err-not-rented))
        (token-owner (unwrap! (nft-get-owner? time-locked-nft token-id) err-nft-not-found)))
    (asserts! (or (is-eq tx-sender token-owner) (is-eq tx-sender (get renter rental))) err-not-token-owner)
    (asserts! (get is-active rental) err-not-rented)
    (map-set token-rentals token-id (merge rental { is-active: false }))
    (ok true)
  )
)

(define-public (cancel-rental-listing (token-id uint))
  (let ((rental (unwrap! (map-get? token-rentals token-id) err-not-rented))
        (token-owner (unwrap! (nft-get-owner? time-locked-nft token-id) err-nft-not-found)))
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (not (get is-active rental)) err-rental-active)
    (map-delete token-rentals token-id)
    (ok true)
  )
)

(define-public (withdraw-rental-earnings)
  (let ((earnings (get-rental-earnings tx-sender)))
    (asserts! (> earnings u0) err-insufficient-payment)
    (map-set rental-earnings tx-sender u0)
    (try! (stx-transfer? earnings (as-contract tx-sender) tx-sender))
    (ok earnings)
  )
)

(define-public (set-royalty-percentage (new-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-percentage u10000) err-invalid-royalty)
    (var-set royalty-percentage new-percentage)
    (ok true)
  )
)

(define-public (list-for-sale (token-id uint) (price uint) (duration uint))
  (let ((token-owner (unwrap! (nft-get-owner? time-locked-nft token-id) err-nft-not-found))
        (expiry (+ stacks-block-height duration)))
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (is-none (map-get? token-sales token-id)) err-sale-not-found)
    (asserts! (> price u0) err-invalid-sale-price)
    (asserts! (> duration u0) err-invalid-sale-price)
    (map-set token-sales token-id 
      { seller: tx-sender, price: price, expiry: expiry, is-active: true })
    (ok true)
  )
)

(define-public (buy-nft (token-id uint))
  (let ((sale (unwrap! (map-get? token-sales token-id) err-sale-not-found))
        (seller (get seller sale))
        (price (get price sale))
        (expiry (get expiry sale))
        (royalty-amount (/ (* price (var-get royalty-percentage)) u10000))
        (seller-amount (- price royalty-amount)))
    (asserts! (get is-active sale) err-sale-cancelled)
    (asserts! (> expiry stacks-block-height) err-sale-expired)
    (asserts! (not (is-eq tx-sender seller)) err-not-token-owner)
    (try! (stx-transfer? seller-amount tx-sender seller))
    (try! (stx-transfer? royalty-amount tx-sender contract-owner))
    (try! (nft-transfer? time-locked-nft token-id seller tx-sender))
    (map-delete token-sales token-id)
    (map-set royalty-recipients contract-owner (+ (get-royalty-earnings contract-owner) royalty-amount))
    (var-set total-sales-volume (+ (var-get total-sales-volume) price))
    (ok true)
  )
)

(define-public (cancel-sale (token-id uint))
  (let ((sale (unwrap! (map-get? token-sales token-id) err-sale-not-found))
        (token-owner (unwrap! (nft-get-owner? time-locked-nft token-id) err-nft-not-found)))
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (get is-active sale) err-sale-cancelled)
    (map-delete token-sales token-id)
    (ok true)
  )
)

(define-public (withdraw-royalties)
  (let ((earnings (get-royalty-earnings tx-sender)))
    (asserts! (> earnings u0) err-insufficient-payment)
    (map-set royalty-recipients tx-sender u0)
    (try! (stx-transfer? earnings (as-contract tx-sender) tx-sender))
    (ok earnings)
  )
)