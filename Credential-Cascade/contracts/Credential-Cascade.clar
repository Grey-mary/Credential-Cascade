;; Credential Cascade - Secure Password and Authentication Transfer
;; A smart contract for managing secure credential transfers on Stacks blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-recipient (err u104))
(define-constant err-not-active (err u105))

;; Data Variables
(define-data-var credential-nonce uint u0)

;; Data Maps
(define-map credentials
  { credential-id: uint }
  {
    owner: principal,
    service-name: (string-ascii 100),
    encrypted-data: (string-ascii 500),
    recipient: (optional principal),
    is-active: bool,
    created-at: uint,
    transferred-at: (optional uint)
  }
)

(define-map user-credentials
  { user: principal }
  { credential-ids: (list 100 uint) }
)

(define-map pending-transfers
  { credential-id: uint }
  { 
    from: principal,
    to: principal,
    timestamp: uint
  }
)

;; Read-only functions

(define-read-only (get-credential (credential-id uint))
  (map-get? credentials { credential-id: credential-id })
)

(define-read-only (get-user-credentials (user principal))
  (default-to 
    { credential-ids: (list) }
    (map-get? user-credentials { user: user })
  )
)

(define-read-only (get-pending-transfer (credential-id uint))
  (map-get? pending-transfers { credential-id: credential-id })
)

(define-read-only (is-credential-owner (credential-id uint) (user principal))
  (match (map-get? credentials { credential-id: credential-id })
    credential (is-eq (get owner credential) user)
    false
  )
)

(define-read-only (get-credential-nonce)
  (var-get credential-nonce)
)

;; Private functions

(define-private (add-credential-to-user (user principal) (credential-id uint))
  (let
    (
      (current-creds (get credential-ids (get-user-credentials user)))
    )
    (map-set user-credentials
      { user: user }
      { credential-ids: (unwrap-panic (as-max-len? (append current-creds credential-id) u100)) }
    )
  )
)

(define-private (remove-credential-from-user (user principal) (credential-id uint))
  (let
    (
      (current-creds (get credential-ids (get-user-credentials user)))
      (filtered-creds (filter is-not-target current-creds))
    )
    (map-set user-credentials
      { user: user }
      { credential-ids: filtered-creds }
    )
  )
)

(define-private (is-not-target (id uint))
  (not (is-eq id (var-get credential-nonce)))
)

;; Public functions

(define-public (create-credential 
    (service-name (string-ascii 100))
    (encrypted-data (string-ascii 500))
  )
  (let
    (
      (new-id (+ (var-get credential-nonce) u1))
    )
    (asserts! (> (len service-name) u0) err-not-found)
    (asserts! (> (len encrypted-data) u0) err-not-found)
    
    (map-set credentials
      { credential-id: new-id }
      {
        owner: tx-sender,
        service-name: service-name,
        encrypted-data: encrypted-data,
        recipient: none,
        is-active: true,
        created-at: stacks-block-height,
        transferred-at: none
      }
    )
    
    (add-credential-to-user tx-sender new-id)
    (var-set credential-nonce new-id)
    (ok new-id)
  )
)

(define-public (update-credential 
    (credential-id uint)
    (encrypted-data (string-ascii 500))
  )
  (let
    (
      (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
    )
    (asserts! (is-eq (get owner credential) tx-sender) err-unauthorized)
    (asserts! (get is-active credential) err-not-active)
    (asserts! (> (len encrypted-data) u0) err-not-found)
    
    (map-set credentials
      { credential-id: credential-id }
      (merge credential { encrypted-data: encrypted-data })
    )
    (ok true)
  )
)

(define-public (initiate-transfer 
    (credential-id uint)
    (recipient principal)
  )
  (let
    (
      (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
    )
    (asserts! (is-eq (get owner credential) tx-sender) err-unauthorized)
    (asserts! (get is-active credential) err-not-active)
    (asserts! (not (is-eq recipient tx-sender)) err-invalid-recipient)
    
    (map-set pending-transfers
      { credential-id: credential-id }
      {
        from: tx-sender,
        to: recipient,
        timestamp: stacks-block-height
      }
    )
    
    (map-set credentials
      { credential-id: credential-id }
      (merge credential { recipient: (some recipient) })
    )
    (ok true)
  )
)

(define-public (accept-transfer (credential-id uint))
  (let
    (
      (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
      (transfer (unwrap! (map-get? pending-transfers { credential-id: credential-id }) err-not-found))
    )
    (asserts! (is-eq (get to transfer) tx-sender) err-unauthorized)
    (asserts! (get is-active credential) err-not-active)
    
    (remove-credential-from-user (get owner credential) credential-id)
    (add-credential-to-user tx-sender credential-id)
    
    (map-set credentials
      { credential-id: credential-id }
      (merge credential 
        { 
          owner: tx-sender,
          recipient: none,
          transferred-at: (some stacks-block-height)
        }
      )
    )
    
    (map-delete pending-transfers { credential-id: credential-id })
    (ok true)
  )
)

(define-public (cancel-transfer (credential-id uint))
  (let
    (
      (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
      (transfer (unwrap! (map-get? pending-transfers { credential-id: credential-id }) err-not-found))
    )
    (asserts! (is-eq (get from transfer) tx-sender) err-unauthorized)
    
    (map-set credentials
      { credential-id: credential-id }
      (merge credential { recipient: none })
    )
    
    (map-delete pending-transfers { credential-id: credential-id })
    (ok true)
  )
)

(define-public (deactivate-credential (credential-id uint))
  (let
    (
      (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
    )
    (asserts! (is-eq (get owner credential) tx-sender) err-unauthorized)
    (asserts! (get is-active credential) err-not-active)
    
    (map-set credentials
      { credential-id: credential-id }
      (merge credential { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (reactivate-credential (credential-id uint))
  (let
    (
      (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
    )
    (asserts! (is-eq (get owner credential) tx-sender) err-unauthorized)
    (asserts! (not (get is-active credential)) err-already-exists)
    
    (map-set credentials
      { credential-id: credential-id }
      (merge credential { is-active: true })
    )
    
    (ok true)
  )
)