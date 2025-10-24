;; Pet Health Record Hub
;; Maintains unified pet records, coordinates prescriptions, shares treatment plans, manages referrals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))

;; Data Variables
(define-data-var pet-nonce uint u0)
(define-data-var record-nonce uint u0)
(define-data-var prescription-nonce uint u0)

;; Data Maps
(define-map pets
  { pet-id: uint }
  { owner: principal, name: (string-ascii 50), species: (string-ascii 50), registered-at: uint }
)

(define-map health-records
  { record-id: uint }
  { pet-id: uint, vet: principal, diagnosis: (string-ascii 200), treatment: (string-ascii 200), recorded-at: uint }
)

(define-map prescriptions
  { prescription-id: uint }
  { pet-id: uint, vet: principal, medication: (string-ascii 100), dosage: (string-ascii 50), issued-at: uint }
)

(define-map authorized-vets
  { pet-id: uint, vet: principal }
  { authorized: bool }
)

;; Read-only functions
(define-read-only (get-pet (pet-id uint))
  (map-get? pets { pet-id: pet-id })
)

(define-read-only (get-record (record-id uint))
  (map-get? health-records { record-id: record-id })
)

(define-read-only (get-prescription (prescription-id uint))
  (map-get? prescriptions { prescription-id: prescription-id })
)

(define-read-only (is-vet-authorized (pet-id uint) (vet principal))
  (default-to { authorized: false } (map-get? authorized-vets { pet-id: pet-id, vet: vet }))
)

;; Public functions

;; Register pet
(define-public (register-pet (name (string-ascii 50)) (species (string-ascii 50)))
  (let ((new-pet-id (+ (var-get pet-nonce) u1)))
    (map-set pets { pet-id: new-pet-id }
      { owner: tx-sender, name: name, species: species, registered-at: block-height })
    (var-set pet-nonce new-pet-id)
    (ok new-pet-id)
  )
)

;; Authorize veterinarian
(define-public (authorize-vet (pet-id uint) (vet principal))
  (let ((pet (unwrap! (map-get? pets { pet-id: pet-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get owner pet)) err-unauthorized)
    (map-set authorized-vets { pet-id: pet-id, vet: vet } { authorized: true })
    (ok true)
  )
)

;; Add health record
(define-public (add-health-record
    (pet-id uint)
    (diagnosis (string-ascii 200))
    (treatment (string-ascii 200))
  )
  (let
    (
      (pet (unwrap! (map-get? pets { pet-id: pet-id }) err-not-found))
      (auth (is-vet-authorized pet-id tx-sender))
      (new-record-id (+ (var-get record-nonce) u1))
    )
    (asserts! (get authorized auth) err-unauthorized)
    (map-set health-records { record-id: new-record-id }
      { pet-id: pet-id, vet: tx-sender, diagnosis: diagnosis, treatment: treatment, recorded-at: block-height })
    (var-set record-nonce new-record-id)
    (ok new-record-id)
  )
)

;; Issue prescription
(define-public (issue-prescription
    (pet-id uint)
    (medication (string-ascii 100))
    (dosage (string-ascii 50))
  )
  (let
    (
      (pet (unwrap! (map-get? pets { pet-id: pet-id }) err-not-found))
      (auth (is-vet-authorized pet-id tx-sender))
      (new-prescription-id (+ (var-get prescription-nonce) u1))
    )
    (asserts! (get authorized auth) err-unauthorized)
    (map-set prescriptions { prescription-id: new-prescription-id }
      { pet-id: pet-id, vet: tx-sender, medication: medication, dosage: dosage, issued-at: block-height })
    (var-set prescription-nonce new-prescription-id)
    (ok new-prescription-id)
  )
)
