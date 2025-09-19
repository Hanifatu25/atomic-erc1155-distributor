;; ======================================
;; ATOMIC ERC1155 DISTRIBUTOR CONTRACT
;; ======================================
;; This contract implements a flexible and secure ERC1155 token distribution
;; mechanism with atomic batch transfers and advanced access controls.
;; 
;; It provides functionality for:
;; - Batch token distribution
;; - Configurable token transfer conditions
;; - Atomic multi-token transfers
;; - Role-based access control
;; - Transfer restrictions and tracking
;; 
;; Designed to enable complex token distribution strategies with
;; enhanced security and composability.
;; ======================================

;; ======================================
;; Error Constants
;; ======================================
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-TOKEN-ID (err u102))
(define-constant ERR-TRANSFER-FAILED (err u103))
(define-constant ERR-BATCH-TRANSFER-FAILED (err u104))
(define-constant ERR-DISTRIBUTION-RESTRICTION (err u105))
(define-constant ERR-ZERO-AMOUNT-TRANSFER (err u106))
(define-constant ERR-CONTRACT-PAUSED (err u107))

;; ======================================
;; Data Maps and Variables
;; ======================================

;; Token balance map for ERC1155-like tracking
(define-map token-balances 
  { account: principal, token-id: uint }
  { amount: uint }
)

;; Token distribution allowances and restrictions
(define-map token-distribution-rules
  { token-id: uint }
  {
    max-total-supply: uint,
    current-supply: uint,
    transfer-restricted: bool,
    transfer-approval-required: bool
  }
)

;; Atomic transfer batch tracking
(define-map batch-transfer-tracking
  { batch-id: (buff 32) }
  {
    sender: principal,
    timestamp: uint,
    total-tokens: uint,
    status: (string-ascii 20)
  }
)

;; Role-based access control for token distribution
(define-map distributor-roles
  { account: principal }
  {
    is-minter: bool,
    is-burner: bool,
    is-transfer-agent: bool
  }
)

;; Contract-level pause mechanism
(define-data-var contract-paused bool false)

;; Contract administrator
(define-data-var contract-admin principal tx-sender)

;; ======================================
;; Private Functions
;; ======================================

;; Check if the user exists
(define-private (user-exists (user-id principal))
  (default-to false (get active (map-get? users { user-id: user-id })))
)

;; Check if the sender is the contract admin
(define-private (is-contract-admin)
  (is-eq tx-sender (var-get contract-admin))
)

;; Validate that a data type exists
(define-private (is-valid-data-type (data-type (string-utf8 30)))
  (is-some (map-get? data-types { type-id: data-type }))
)



;; ======================================
;; Read-Only Functions
;; ======================================

;; Get user profile information
(define-read-only (get-user-profile (user-id principal))
  (map-get? users { user-id: user-id })
)


;; Get information about a specific data type
(define-read-only (get-data-type-info (type-id (string-utf8 30)))
  (map-get? data-types { type-id: type-id })
)


;; Get details of an active challenge
(define-read-only (get-challenge-details (challenge-id uint))
  (map-get? challenges { challenge-id: challenge-id })
)

;; Check if a user is participating in a challenge
(define-read-only (is-challenge-participant (challenge-id uint) (user-id principal))
  (is-some (map-get? challenge-participants { challenge-id: challenge-id, user-id: user-id }))
)

;; Get a user's challenge participation status
(define-read-only (get-challenge-participation (challenge-id uint) (user-id principal))
  (map-get? challenge-participants { challenge-id: challenge-id, user-id: user-id })
)

;; Get details of a research initiative
(define-read-only (get-research-initiative (initiative-id uint))
  (map-get? research-initiatives { initiative-id: initiative-id })
)

;; Check if a user is contributing to a research initiative
(define-read-only (is-research-contributor (initiative-id uint) (user-id principal))
  (is-some (map-get? research-contributors { initiative-id: initiative-id, user-id: user-id }))
)

;; ======================================
;; Public Functions
;; ======================================


;; Update user profile information
(define-public (update-profile (name (optional (string-utf8 50))) (profile-data-url (optional (string-utf8 256))))
  (let ((user-id tx-sender))
    (if (user-exists user-id)
      (begin
        (map-set users
          { user-id: user-id }
          (merge (default-to 
                  { 
                    name: none,
                    profile-data-url: none,
                    registration-time: u0, 
                    active: true
                  } 
                  (map-get? users { user-id: user-id }))
                 {
                   name: name,
                   profile-data-url: profile-data-url
                 }
          )
        )
        (ok true)
      )
      ERR-USER-NOT-FOUND
    )
  )
)

;; Deactivate user account
(define-public (deactivate-account)
  (let ((user-id tx-sender))
    (if (user-exists user-id)
      (begin
        (map-set users
          { user-id: user-id }
          (merge (default-to 
                  { 
                    name: none,
                    profile-data-url: none,
                    registration-time: u0, 
                    active: true
                  } 
                  (map-get? users { user-id: user-id }))
                 { active: false }
          )
        )
        (ok true)
      )
      ERR-USER-NOT-FOUND
    )
  )
)




;; Remove a device
(define-public (remove-device (device-id (string-utf8 64)))
  (let ((user-id tx-sender))
    (match (map-get? user-devices { user-id: user-id, device-id: device-id })
      device (begin
               (map-set user-devices
                 { user-id: user-id, device-id: device-id }
                 (merge device { active: false })
               )
               (ok true)
             )
      ERR-DEVICE-NOT-FOUND
    )
  )
)



;; Revoke data access permission
(define-public (revoke-data-permission
                (grantee-id principal)
                (data-type (string-utf8 30)))
  (let ((user-id tx-sender))
    (match (map-get? data-permissions { user-id: user-id, grantee-id: grantee-id, data-type: data-type })
      permission (if (get revocable permission)
                   (begin
                     (map-delete data-permissions 
                       { user-id: user-id, grantee-id: grantee-id, data-type: data-type }
                     )
                     (ok true)
                   )
                   ERR-NOT-AUTHORIZED
                 )
      ERR-ACCESS-DENIED
    )
  )
)



;; Claim reward for research contribution
(define-public (claim-research-reward (initiative-id uint))
  (let ((user-id tx-sender))
    
    (match (map-get? research-initiatives { initiative-id: initiative-id })
      initiative (match (map-get? research-contributors { initiative-id: initiative-id, user-id: user-id })
                   contributor (if (and (get data-contributed contributor)
                                       (not (get reward-claimed contributor)))
                                 (begin
                                   ;; Update contributor record to mark reward as claimed
                                   (map-set research-contributors
                                     { initiative-id: initiative-id, user-id: user-id }
                                     (merge contributor { reward-claimed: true })
                                   )
                                   
                                   ;; If this were a real contract, we would transfer tokens here
                                   ;; For example: (contract-call? (get reward-token initiative) transfer 
                                   ;;               (get reward-per-contribution initiative) (get organizer initiative) user-id none)
                                   
                                   (ok true)
                                 )
                                 (err (if (get reward-claimed contributor)
                                        u115  ;; Already claimed
                                        u116  ;; No data contributed
                                      ))
                               )
                   ERR-USER-NOT-FOUND
                 )
      ERR-CHALLENGE-NOT-FOUND
    )
  )
)

;; Add a new data type (admin only)
(define-public (add-data-type 
                (type-id (string-utf8 30))
                (name (string-utf8 50))
                (description (string-utf8 256))
                (sensitive bool))
  (if (is-contract-admin)
    (begin
      (map-set data-types
        { type-id: type-id }
        {
          name: name,
          description: description,
          sensitive: sensitive
        }
      )
      (ok true)
    )
    ERR-NOT-AUTHORIZED
  )
)

;; Transfer contract administration (admin only)
(define-public (transfer-admin (new-admin principal))
  (if (is-contract-admin)
    (begin
      (var-set contract-admin new-admin)
      (ok true)
    )
    ERR-NOT-AUTHORIZED
  )
)