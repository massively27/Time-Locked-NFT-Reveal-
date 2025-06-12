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

(define-data-var last-token-id uint u0)
(define-data-var mint-limit uint u1000)
(define-data-var mint-price uint u1000000)
(define-data-var base-token-uri (string-ascii 256) "https://api.example.com/metadata/")
(define-data-var hidden-metadata-uri (string-ascii 256) "https://api.example.com/hidden/")

(define-map token-reveal-times uint uint)
(define-map token-revealed uint bool)
(define-map token-custom-metadata uint (string-ascii 256))
(define-map user-mint-count principal uint)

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
  (let ((reveal-time (map-get? token-reveal-times token-id)))
    (match reveal-time
      time (>= stacks-block-height time)
      false
    )
  )
)

(define-read-only (get-user-mint-count (user principal))
  (default-to u0 (map-get? user-mint-count user))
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
        (already-revealed (is-token-revealed token-id)))
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    (asserts! (>= stacks-block-height reveal-time) err-not-yet-revealed)
    (asserts! (not already-revealed) err-already-revealed)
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