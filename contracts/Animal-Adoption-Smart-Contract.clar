(define-non-fungible-token animal-adoption-nft uint)

(define-data-var last-token-id uint u0)
(define-data-var contract-owner principal tx-sender)
(define-data-var adoption-fee uint u1000000)

(define-map animal-data
  { token-id: uint }
  {
    name: (string-ascii 50),
    breed: (string-ascii 30),
    age: uint,
    adopted-at: uint,
    adopter: principal,
    shelter-id: (string-ascii 20),
    is-adopted: bool
  }
)

(define-map shelter-admins principal bool)
(define-map adoption-history uint (list 10 principal))

(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
  (ok none)
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? animal-adoption-nft token-id))
)

(define-read-only (get-animal-data (token-id uint))
  (map-get? animal-data { token-id: token-id })
)

(define-read-only (get-adoption-fee)
  (ok (var-get adoption-fee))
)

(define-read-only (is-shelter-admin (user principal))
  (default-to false (map-get? shelter-admins user))
)

(define-read-only (get-adoption-history (token-id uint))
  (map-get? adoption-history token-id)
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) (err u403))
    (asserts! (is-some (nft-get-owner? animal-adoption-nft token-id)) (err u404))
    (nft-transfer? animal-adoption-nft token-id sender recipient)
  )
)

(define-public (add-shelter-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err u403))
    (ok (map-set shelter-admins admin true))
  )
)

(define-public (remove-shelter-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err u403))
    (ok (map-delete shelter-admins admin))
  )
)

(define-public (list-animal-for-adoption 
  (name (string-ascii 50))
  (breed (string-ascii 30))
  (age uint)
  (shelter-id (string-ascii 20))
)
  (let
    (
      (token-id (+ (var-get last-token-id) u1))
    )
    (asserts! (is-shelter-admin tx-sender) (err u403))
    (asserts! (< age u50) (err u400))
    (try! (nft-mint? animal-adoption-nft token-id tx-sender))
    (map-set animal-data
      { token-id: token-id }
      {
        name: name,
        breed: breed,
        age: age,
        adopted-at: u0,
        adopter: tx-sender,
        shelter-id: shelter-id,
        is-adopted: false
      }
    )
    (var-set last-token-id token-id)
    (ok token-id)
  )
)

(define-public (adopt-animal (token-id uint))
  (let
    (
      (animal (unwrap! (map-get? animal-data { token-id: token-id }) (err u404)))
      (current-owner (unwrap! (nft-get-owner? animal-adoption-nft token-id) (err u404)))
      (fee (var-get adoption-fee))
      (current-history (default-to (list) (map-get? adoption-history token-id)))
    )
    (asserts! (not (get is-adopted animal)) (err u409))
    (asserts! (not (is-eq tx-sender current-owner)) (err u400))
    (try! (stx-transfer? fee tx-sender current-owner))
    (try! (nft-transfer? animal-adoption-nft token-id current-owner tx-sender))
    (map-set animal-data
      { token-id: token-id }
      (merge animal {
        adopted-at: stacks-block-height,
        adopter: tx-sender,
        is-adopted: true
      })
    )
    (map-set adoption-history token-id (unwrap! (as-max-len? (append current-history tx-sender) u10) (err u500)))
    (ok true)
  )
)

(define-public (return-animal (token-id uint) (reason (string-ascii 100)))
  (let
    (
      (animal (unwrap! (map-get? animal-data { token-id: token-id }) (err u404)))
      (current-owner (unwrap! (nft-get-owner? animal-adoption-nft token-id) (err u404)))
      (original-shelter (get adopter animal))
    )
    (asserts! (is-eq tx-sender current-owner) (err u403))
    (asserts! (get is-adopted animal) (err u400))
    (try! (nft-transfer? animal-adoption-nft token-id current-owner original-shelter))
    (map-set animal-data
      { token-id: token-id }
      (merge animal {
        is-adopted: false,
        adopter: original-shelter
      })
    )
    (ok true)
  )
)

(define-public (update-animal-info 
  (token-id uint)
  (name (string-ascii 50))
  (breed (string-ascii 30))
  (age uint)
)
  (let
    (
      (animal (unwrap! (map-get? animal-data { token-id: token-id }) (err u404)))
      (owner (unwrap! (nft-get-owner? animal-adoption-nft token-id) (err u404)))
    )
    (asserts! (or (is-eq tx-sender owner) (is-shelter-admin tx-sender)) (err u403))
    (asserts! (< age u50) (err u400))
    (map-set animal-data
      { token-id: token-id }
      (merge animal {
        name: name,
        breed: breed,
        age: age
      })
    )
    (ok true)
  )
)

(define-public (set-adoption-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err u403))
    (asserts! (<= new-fee u10000000) (err u400))
    (ok (var-set adoption-fee new-fee))
  )
)

(define-public (emergency-transfer (token-id uint) (new-owner principal))
  (let
    (
      (current-owner (unwrap! (nft-get-owner? animal-adoption-nft token-id) (err u404)))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err u403))
    (nft-transfer? animal-adoption-nft token-id current-owner new-owner)
  )
)

(define-public (bulk-list-animals 
  (animals (list 5 { name: (string-ascii 50), breed: (string-ascii 30), age: uint, shelter-id: (string-ascii 20) }))
)
  (begin
    (asserts! (is-shelter-admin tx-sender) (err u403))
    (ok (map list-single-animal animals))
  )
)

(define-private (list-single-animal (animal { name: (string-ascii 50), breed: (string-ascii 30), age: uint, shelter-id: (string-ascii 20) }))
  (list-animal-for-adoption 
    (get name animal)
    (get breed animal)
    (get age animal)
    (get shelter-id animal)
  )
)
