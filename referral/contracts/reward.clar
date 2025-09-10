;; Referral Reward System Smart Contract
;; A comprehensive system for managing referrals and distributing rewards

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ALREADY_REGISTERED (err u101))
(define-constant ERR_INVALID_REFERRER (err u102))
(define-constant ERR_SELF_REFERRAL (err u103))
(define-constant ERR_INSUFFICIENT_BALANCE (err u104))
(define-constant ERR_USER_NOT_FOUND (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))
(define-constant ERR_REWARD_ALREADY_CLAIMED (err u107))
(define-constant ERR_INVALID_INPUT (err u108))

;; Data Variables
(define-data-var reward-percentage uint u10) ;; 10% default reward
(define-data-var min-reward-amount uint u1000000) ;; 1 STX minimum
(define-data-var contract-balance uint u0)
(define-data-var total-users uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var next-referral-code uint u1000) ;; Simple counter for referral codes

;; Data Maps
(define-map users principal {
    referrer: (optional principal),
    referral-count: uint,
    total-earned: uint,
    registration-block: uint,
    is-active: bool
})

(define-map referral-codes principal uint)
(define-map code-to-user uint principal)
(define-map pending-rewards principal uint)
(define-map reward-claims principal (list 100 {amount: uint, block-height: uint, claimed: bool}))

;; Private Functions
;; Simplified referral code generation using counter
(define-private (generate-referral-code)
    (let ((current-code (var-get next-referral-code)))
        (var-set next-referral-code (+ current-code u1))
        current-code))

(define-private (is-valid-user (user principal))
    (is-some (map-get? users user)))

(define-private (calculate-reward (amount uint))
    (/ (* amount (var-get reward-percentage)) u100))

(define-private (update-contract-balance (amount uint) (add bool))
    (if add
        (var-set contract-balance (+ (var-get contract-balance) amount))
        (var-set contract-balance (- (var-get contract-balance) amount))))

;; Public Functions

;; Register a new user with optional referrer
(define-public (register-user (referrer (optional principal)))
    (let ((caller tx-sender)
          (ref-code (generate-referral-code)))
        (asserts! (is-none (map-get? users caller)) ERR_ALREADY_REGISTERED)
        (match referrer
            ref-principal 
            (begin
                (asserts! (not (is-eq caller ref-principal)) ERR_SELF_REFERRAL)
                (asserts! (is-valid-user ref-principal) ERR_INVALID_REFERRER)
                ;; Removed is-standard validation as it doesn't exist in Clarity
                (map-set users ref-principal 
                    (merge (unwrap-panic (map-get? users ref-principal))
                           {referral-count: (+ (get referral-count 
                                                  (unwrap-panic (map-get? users ref-principal))) u1)}))
                (map-set users caller {
                    referrer: (some ref-principal),
                    referral-count: u0,
                    total-earned: u0,
                    registration-block: block-height,
                    is-active: true
                }))
            (map-set users caller {
                referrer: none,
                referral-count: u0,
                total-earned: u0,
                registration-block: block-height,
                is-active: true
            }))
        (map-set referral-codes caller ref-code)
        (map-set code-to-user ref-code caller)
        (var-set total-users (+ (var-get total-users) u1))
        (ok ref-code)))

;; Process a transaction and distribute rewards
(define-public (process-transaction (amount uint))
    (let ((caller tx-sender)
          (user-data (unwrap! (map-get? users caller) ERR_USER_NOT_FOUND)))
        (asserts! (> amount (var-get min-reward-amount)) ERR_INVALID_AMOUNT)
        (asserts! (get is-active user-data) ERR_UNAUTHORIZED)
        
        (match (get referrer user-data)
            referrer-principal
            (let ((reward-amount (calculate-reward amount)))
                (map-set pending-rewards referrer-principal 
                    (+ (default-to u0 (map-get? pending-rewards referrer-principal)) reward-amount))
                (var-set total-rewards-distributed 
                    (+ (var-get total-rewards-distributed) reward-amount))
                (print {event: "reward-earned", 
                       referrer: referrer-principal, 
                       amount: reward-amount, 
                       from-user: caller})
                (ok reward-amount))
            (ok u0))))

;; Claim pending rewards
(define-public (claim-rewards)
    (let ((caller tx-sender)
          (pending (default-to u0 (map-get? pending-rewards caller))))
        (asserts! (> pending u0) ERR_INSUFFICIENT_BALANCE)
        (asserts! (>= (var-get contract-balance) pending) ERR_INSUFFICIENT_BALANCE)
        
        (try! (stx-transfer? pending (as-contract tx-sender) caller))
        (map-delete pending-rewards caller)
        (update-contract-balance pending false)
        
        (let ((user-data (unwrap-panic (map-get? users caller))))
            (map-set users caller 
                (merge user-data {total-earned: (+ (get total-earned user-data) pending)})))
        
        (let ((current-claims (default-to (list) (map-get? reward-claims caller))))
            (map-set reward-claims caller 
                (unwrap-panic (as-max-len? 
                    (append current-claims {
                        amount: pending, 
                        block-height: block-height, 
                        claimed: true
                    }) u100))))
        
        (print {event: "reward-claimed", user: caller, amount: pending})
        (ok pending)))

;; Fund the contract (only owner)
(define-public (fund-contract (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        ;; Added validation for amount input to fix compiler warning
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= amount u1000000000000) ERR_INVALID_AMOUNT) ;; Max 1M STX
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (update-contract-balance amount true)
        (ok amount)))

;; Admin: Update reward percentage
(define-public (set-reward-percentage (new-percentage uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (<= new-percentage u50) ERR_INVALID_AMOUNT) ;; Max 50%
        (var-set reward-percentage new-percentage)
        (ok new-percentage)))

;; Admin: Set minimum reward amount
(define-public (set-min-reward-amount (new-amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        ;; Added validation for new-amount input to fix compiler warning
        (asserts! (> new-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= new-amount u100000000) ERR_INVALID_AMOUNT) ;; Max 100 STX
        (var-set min-reward-amount new-amount)
        (ok new-amount)))

;; Admin: Deactivate user
(define-public (deactivate-user (user principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        ;; Added validation to ensure user exists before deactivating
        (asserts! (is-valid-user user) ERR_USER_NOT_FOUND)
        (let ((user-data (unwrap-panic (map-get? users user))))
            (map-set users user (merge user-data {is-active: false}))
            (ok true))))

;; Emergency withdraw (only owner)
(define-public (emergency-withdraw (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (<= amount (var-get contract-balance)) ERR_INSUFFICIENT_BALANCE)
        (try! (stx-transfer? amount (as-contract tx-sender) CONTRACT_OWNER))
        (update-contract-balance amount false)
        (ok amount)))

;; Read-only Functions

(define-read-only (get-user-info (user principal))
    (map-get? users user))

(define-read-only (get-referral-code (user principal))
    (map-get? referral-codes user))

(define-read-only (get-user-by-code (code uint))
    (map-get? code-to-user code))

(define-read-only (get-pending-rewards (user principal))
    (default-to u0 (map-get? pending-rewards user)))

(define-read-only (get-contract-stats)
    {
        total-users: (var-get total-users),
        total-rewards-distributed: (var-get total-rewards-distributed),
        contract-balance: (var-get contract-balance),
        reward-percentage: (var-get reward-percentage),
        min-reward-amount: (var-get min-reward-amount)
    })

(define-read-only (get-user-claims (user principal))
    (default-to (list) (map-get? reward-claims user)))

;; Added function to check if referral code exists
(define-read-only (is-valid-referral-code (code uint))
    (is-some (map-get? code-to-user code)))

;; Added function to get total referrals for a user
(define-read-only (get-user-referral-count (user principal))
    (match (map-get? users user)
        user-data (get referral-count user-data)
        u0))
