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


(define-map medical-records
  { token-id: uint, record-id: uint }
  {
    record-type: (string-ascii 20),
    date: uint,
    veterinarian: principal,
    notes: (string-ascii 200),
    cost: uint
  }
)

(define-map animal-medical-stats
  { token-id: uint }
  {
    record-count: uint,
    last-checkup: uint,
    vaccination-status: bool,
    special-needs: (string-ascii 100)
  }
)

(define-map authorized-vets principal bool)

(define-read-only (get-medical-record (token-id uint) (record-id uint))
  (map-get? medical-records { token-id: token-id, record-id: record-id })
)

(define-read-only (get-medical-stats (token-id uint))
  (map-get? animal-medical-stats { token-id: token-id })
)

(define-read-only (is-authorized-vet (vet principal))
  (default-to false (map-get? authorized-vets vet))
)

(define-public (authorize-veterinarian (vet principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err u403))
    (ok (map-set authorized-vets vet true))
  )
)

(define-public (record-medical-event 
  (token-id uint)
  (record-type (string-ascii 20))
  (notes (string-ascii 200))
  (cost uint)
)
  (let
    (
      (animal (unwrap! (map-get? animal-data { token-id: token-id }) (err u404)))
      (current-stats (default-to 
        { record-count: u0, last-checkup: u0, vaccination-status: false, special-needs: "" }
        (map-get? animal-medical-stats { token-id: token-id })
      ))
      (new-record-id (+ (get record-count current-stats) u1))
      (is-vaccination (is-eq record-type "vaccination"))
    )
    (asserts! (or (is-authorized-vet tx-sender) (is-shelter-admin tx-sender)) (err u403))
    (map-set medical-records
      { token-id: token-id, record-id: new-record-id }
      {
        record-type: record-type,
        date: stacks-block-height,
        veterinarian: tx-sender,
        notes: notes,
        cost: cost
      }
    )
    (map-set animal-medical-stats
      { token-id: token-id }
      {
        record-count: new-record-id,
        last-checkup: stacks-block-height,
        vaccination-status: (if is-vaccination true (get vaccination-status current-stats)),
        special-needs: (get special-needs current-stats)
      }
    )
    (ok new-record-id)
  )
)

(define-public (update-special-needs (token-id uint) (needs (string-ascii 100)))
  (let
    (
      (current-stats (unwrap! (map-get? animal-medical-stats { token-id: token-id }) (err u404)))
    )
    (asserts! (or (is-authorized-vet tx-sender) (is-shelter-admin tx-sender)) (err u403))
    (map-set animal-medical-stats
      { token-id: token-id }
      (merge current-stats { special-needs: needs })
    )
    (ok true)
  )
)


(define-map animal-sponsorships
  { token-id: uint }
  {
    total-sponsored: uint,
    sponsor-count: uint,
    unclaimed-balance: uint
  }
)

(define-map sponsor-contributions
  { sponsor: principal, token-id: uint }
  {
    total-contributed: uint,
    last-contribution: uint,
    contribution-count: uint
  }
)

(define-read-only (get-sponsorship-info (token-id uint))
  (map-get? animal-sponsorships { token-id: token-id })
)

(define-read-only (get-sponsor-contribution (sponsor principal) (token-id uint))
  (map-get? sponsor-contributions { sponsor: sponsor, token-id: token-id })
)

(define-public (sponsor-animal (token-id uint) (amount uint))
  (let
    (
      (animal (unwrap! (map-get? animal-data { token-id: token-id }) (err u404)))
      (current-sponsorship (default-to 
        { total-sponsored: u0, sponsor-count: u0, unclaimed-balance: u0 }
        (map-get? animal-sponsorships { token-id: token-id })
      ))
      (sponsor-history (default-to
        { total-contributed: u0, last-contribution: u0, contribution-count: u0 }
        (map-get? sponsor-contributions { sponsor: tx-sender, token-id: token-id })
      ))
      (is-new-sponsor (is-eq (get contribution-count sponsor-history) u0))
    )
    (asserts! (> amount u0) (err u400))
    (asserts! (<= amount u100000000) (err u400))
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set animal-sponsorships
      { token-id: token-id }
      {
        total-sponsored: (+ (get total-sponsored current-sponsorship) amount),
        sponsor-count: (if is-new-sponsor (+ (get sponsor-count current-sponsorship) u1) (get sponsor-count current-sponsorship)),
        unclaimed-balance: (+ (get unclaimed-balance current-sponsorship) amount)
      }
    )
    (map-set sponsor-contributions
      { sponsor: tx-sender, token-id: token-id }
      {
        total-contributed: (+ (get total-contributed sponsor-history) amount),
        last-contribution: stacks-block-height,
        contribution-count: (+ (get contribution-count sponsor-history) u1)
      }
    )
    (ok amount)
  )
)

(define-public (withdraw-sponsorship-funds (token-id uint))
  (let
    (
      (animal (unwrap! (map-get? animal-data { token-id: token-id }) (err u404)))
      (sponsorship (unwrap! (map-get? animal-sponsorships { token-id: token-id }) (err u404)))
      (unclaimed (get unclaimed-balance sponsorship))
    )
    (asserts! (is-shelter-admin tx-sender) (err u403))
    (asserts! (> unclaimed u0) (err u400))
    (try! (as-contract (stx-transfer? unclaimed tx-sender (get adopter animal))))
    (map-set animal-sponsorships
      { token-id: token-id }
      (merge sponsorship { unclaimed-balance: u0 })
    )
    (ok unclaimed)
  )
)

(define-map animal-reviews
  { token-id: uint, reviewer: principal }
  {
    rating: uint,
    review-text: (string-ascii 200),
    review-date: uint,
    verified-adopter: bool
  }
)

(define-map shelter-reputation
  { shelter-id: (string-ascii 20) }
  {
    total-rating: uint,
    review-count: uint,
    average-score: uint,
    animals-adopted: uint
  }
)

(define-read-only (get-animal-review (token-id uint) (reviewer principal))
  (map-get? animal-reviews { token-id: token-id, reviewer: reviewer })
)

(define-read-only (get-shelter-reputation (shelter-id (string-ascii 20)))
  (map-get? shelter-reputation { shelter-id: shelter-id })
)

(define-public (submit-review 
  (token-id uint)
  (rating uint)
  (review-text (string-ascii 200))
)
  (let
    (
      (animal (unwrap! (map-get? animal-data { token-id: token-id }) (err u404)))
      (current-owner (unwrap! (nft-get-owner? animal-adoption-nft token-id) (err u404)))
      (adoption-hist (default-to (list) (map-get? adoption-history token-id)))
      (is-past-adopter (is-some (index-of adoption-hist tx-sender)))
      (is-current-adopter (is-eq tx-sender current-owner))
      (shelter-id (get shelter-id animal))
      (current-rep (default-to 
        { total-rating: u0, review-count: u0, average-score: u0, animals-adopted: u0 }
        (map-get? shelter-reputation { shelter-id: shelter-id })
      ))
      (new-total (+ (get total-rating current-rep) rating))
      (new-count (+ (get review-count current-rep) u1))
    )
    (asserts! (or is-current-adopter is-past-adopter) (err u403))
    (asserts! (and (>= rating u1) (<= rating u5)) (err u400))
    (map-set animal-reviews
      { token-id: token-id, reviewer: tx-sender }
      {
        rating: rating,
        review-text: review-text,
        review-date: stacks-block-height,
        verified-adopter: true
      }
    )
    (map-set shelter-reputation
      { shelter-id: shelter-id }
      {
        total-rating: new-total,
        review-count: new-count,
        average-score: (/ new-total new-count),
        animals-adopted: (get animals-adopted current-rep)
      }
    )
    (ok true)
  )
)