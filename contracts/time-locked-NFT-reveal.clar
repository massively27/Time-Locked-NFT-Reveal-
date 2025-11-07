(define-non-fungible-token time-locked-nft uint)

(define-map token-hidden-uri { token-id: uint } { uri: (string-utf8 256) })
(define-map token-revealed-uri { token-id: uint } { uri: (string-utf8 256) })
(define-map token-reveal-height { token-id: uint } { height: uint })

(define-public (mint (recipient principal) (id uint) (hidden (string-utf8 256)) (revealed (string-utf8 256)) (delay uint))
  (if (> delay u0)
      (if (is-none (nft-get-owner? time-locked-nft id))
          (let ((reveal-height (+ stacks-block-height delay))
                (minted (nft-mint? time-locked-nft id recipient)))
            (match minted
              okv (begin
                    (map-set token-hidden-uri { token-id: id } { uri: hidden })
                    (map-set token-revealed-uri { token-id: id } { uri: revealed })
                    (map-set token-reveal-height { token-id: id } { height: reveal-height })
                    (ok true)
                  )
              errv (err errv)
            )
          )
          (err u100)
      )
      (err u101)
  )
)

(define-read-only (is-revealed (id uint))
  (let ((h (map-get? token-reveal-height { token-id: id })))
    (match h
      info (>= stacks-block-height (get height info))
      false
    )
  )
)

(define-read-only (get-token-uri (id uint))
  (if (is-revealed id)
      (match (map-get? token-revealed-uri { token-id: id })
        v (ok (get uri v))
        (err u102)
      )
      (match (map-get? token-hidden-uri { token-id: id })
        v (ok (get uri v))
        (err u103)
      )
  )
)

(define-public (transfer (id uint) (sender principal) (recipient principal))
  (nft-transfer? time-locked-nft id sender recipient)
)

