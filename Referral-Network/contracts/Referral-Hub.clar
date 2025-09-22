;; Referral Bonus Distribution Contract
;; A comprehensive system for managing referral relationships and bonus distribution

;; ========================================
;; CONSTANTS AND ERROR CODES
;; ========================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ALREADY_REGISTERED (err u101))
(define-constant ERR_USER_NOT_FOUND (err u102))
(define-constant ERR_INVALID_REFERRAL_CODE (err u103))
(define-constant ERR_SELF_REFERRAL (err u104))
(define-constant ERR_CIRCULAR_REFERRAL (err u105))
(define-constant ERR_INSUFFICIENT_BALANCE (err u106))
(define-constant ERR_INVALID_AMOUNT (err u107))
(define-constant ERR_REFERRAL_CODE_EXISTS (err u108))
(define-constant ERR_INVALID_PERCENTAGE (err u109))
(define-constant ERR_CONTRACT_PAUSED (err u110))
(define-constant ERR_INVALID_LEVEL (err u111))
(define-constant ERR_INVALID_PRINCIPAL (err u112))
(define-constant ERR_INVALID_THRESHOLD (err u113))

;; Maximum referral levels supported
(define-constant MAX_REFERRAL_LEVELS u5)
(define-constant MAX_REFERRAL_CODE_LENGTH u20)
(define-constant MIN_REFERRAL_CODE_LENGTH u3)
(define-constant MAX_ACTIVITY_THRESHOLD u1000000000000) ;; 1M STX in microSTX
(define-constant MIN_ACTIVITY_THRESHOLD u1) ;; 1 microSTX minimum

;; ========================================
;; DATA STRUCTURES
;; ========================================

;; User registration data
(define-map users
  { user: principal }
  {
    referral-code: (string-ascii 20),
    referrer: (optional principal),
    registration-block: uint,
    total-referred: uint,
    total-earned: uint,
    is-active: bool
  }
)

;; Referral code to user mapping
(define-map referral-codes
  { code: (string-ascii 20) }
  { user: principal }
)

;; Referral bonus percentages per level
(define-map referral-bonuses
  { level: uint }
  { percentage: uint }
)

;; User referral relationships (for efficient querying)
(define-map user-referrals
  { referrer: principal, referee: principal }
  {
    registration-block: uint,
    total-bonuses-paid: uint,
    is-active: bool
  }
)

;; Contract configuration
(define-data-var contract-paused bool false)
(define-data-var total-users uint u0)
(define-data-var total-bonuses-distributed uint u0)
(define-data-var minimum-activity-threshold uint u1000000) ;; 1 STX in microSTX

;; Admin list for multi-admin support
(define-map admins
  { admin: principal }
  { is-active: bool }
)

;; ========================================
;; PRIVATE FUNCTIONS (BASIC UTILITIES)
;; ========================================

;; Check if user is admin
(define-private (is-admin (user principal))
  (or 
    (is-eq user CONTRACT_OWNER)
    (default-to false (get is-active (map-get? admins { admin: user })))
  )
)

;; Check if contract is not paused
(define-private (is-contract-active)
  (not (var-get contract-paused))
)

;; Validate principal is not zero address and not contract itself
(define-private (is-valid-principal (principal-to-check principal))
  (and
    (not (is-eq principal-to-check (as-contract tx-sender)))
    ;; Additional validation can be added here
    true
  )
)

;; Validate referral code format
(define-private (is-valid-referral-code (code (string-ascii 20)))
  (and
    (>= (len code) MIN_REFERRAL_CODE_LENGTH)
    (<= (len code) MAX_REFERRAL_CODE_LENGTH)
    ;; Additional validation can be added here (alphanumeric check, etc.)
  )
)

;; Check if referral code already exists
(define-private (referral-code-exists (code (string-ascii 20)))
  (is-some (map-get? referral-codes { code: code }))
)

;; Validate threshold amount
(define-private (is-valid-threshold (threshold uint))
  (and
    (>= threshold MIN_ACTIVITY_THRESHOLD)
    (<= threshold MAX_ACTIVITY_THRESHOLD)
  )
)

;; Generate unique referral code (simplified - in production, use better generation)
(define-private (generate-referral-code (user principal))
  ;; This is a simplified version - in production, implement proper unique code generation
  ;; For now, we'll use a basic approach that works with Clarity types
  "REFCODE"
)

;; Calculate bonus for specific level
(define-private (calculate-level-bonus (amount uint) (level uint))
  (match (map-get? referral-bonuses { level: level })
    bonus-info (/ (* amount (get percentage bonus-info)) u10000) ;; Divide by 10000 for percentage (100 = 1%)
    u0
  )
)

;; ========================================
;; PRIVATE FUNCTIONS (REFERRAL LOGIC)
;; ========================================

;; Check referral chain for circular references (inline to avoid recursion issues)
(define-private (check-circular-referral (new-user principal) (referrer principal))
  (let (
    (level-1 (match (map-get? users { user: referrer })
               user-data (get referrer user-data)
               none))
    (level-2 (match level-1 
               ref-1 (match (map-get? users { user: ref-1 })
                       user-data (get referrer user-data)
                       none)
               none))
    (level-3 (match level-2 
               ref-2 (match (map-get? users { user: ref-2 })
                       user-data (get referrer user-data)
                       none)
               none))
    (level-4 (match level-3 
               ref-3 (match (map-get? users { user: ref-3 })
                       user-data (get referrer user-data)
                       none)
               none))
    (level-5 (match level-4 
               ref-4 (match (map-get? users { user: ref-4 })
                       user-data (get referrer user-data)
                       none)
               none))
  )
    (or
      (is-eq (some new-user) level-1)
      (is-eq (some new-user) level-2)
      (is-eq (some new-user) level-3)
      (is-eq (some new-user) level-4)
      (is-eq (some new-user) level-5)
    )
  )
)

;; Pay bonus to referrer
(define-private (pay-bonus (referrer principal) (referee principal) (amount uint) (level uint))
  (begin
    ;; Transfer bonus (in a real implementation, this would transfer STX or tokens)
    ;; For now, we'll just update the earned amount
    (map-set users
      { user: referrer }
      (merge 
        (unwrap-panic (map-get? users { user: referrer }))
        { total-earned: (+ (get total-earned (unwrap-panic (map-get? users { user: referrer }))) amount) }
      )
    )
    
    ;; Update referral relationship
    (match (map-get? user-referrals { referrer: referrer, referee: referee })
      rel-data (map-set user-referrals
        { referrer: referrer, referee: referee }
        (merge rel-data { total-bonuses-paid: (+ (get total-bonuses-paid rel-data) amount) })
      )
      ;; If relationship doesn't exist, create it
      (map-set user-referrals
        { referrer: referrer, referee: referee }
        {
          registration-block: burn-block-height,
          total-bonuses-paid: amount,
          is-active: true
        }
      )
    )
    
    ;; Update total bonuses distributed
    (var-set total-bonuses-distributed (+ (var-get total-bonuses-distributed) amount))
    
    ;; Print bonus payment event
    (print {
      event: "bonus-paid",
      referrer: referrer,
      referee: referee,
      amount: amount,
      level: level,
      block: burn-block-height
    })
    
    (ok amount)
  )
)

;; Distribute bonuses through referral chain (inline to avoid recursion issues)
(define-private (distribute-bonuses-chain (user principal) (amount uint))
  (let (
    ;; Get the referral chain manually with proper optional handling
    (level-1-referrer (match (map-get? users { user: user })
                        user-data (get referrer user-data)
                        none))
    (level-2-referrer (match level-1-referrer 
                        ref-1 (match (map-get? users { user: ref-1 })
                                user-data (get referrer user-data)
                                none)
                        none))
    (level-3-referrer (match level-2-referrer 
                        ref-2 (match (map-get? users { user: ref-2 })
                                user-data (get referrer user-data)
                                none)
                        none))
    (level-4-referrer (match level-3-referrer 
                        ref-3 (match (map-get? users { user: ref-3 })
                                user-data (get referrer user-data)
                                none)
                        none))
    (level-5-referrer (match level-4-referrer 
                        ref-4 (match (map-get? users { user: ref-4 })
                                user-data (get referrer user-data)
                                none)
                        none))
  )
    (begin
      ;; Pay level 1 bonus
      (match level-1-referrer
        ref-1 (let ((bonus (calculate-level-bonus amount u1)))
          (if (> bonus u0)
            (begin
              (unwrap-panic (pay-bonus ref-1 user bonus u1))
              true
            )
            true
          )
        )
        true
      )
      
      ;; Pay level 2 bonus
      (match level-2-referrer
        ref-2 (let ((bonus (calculate-level-bonus amount u2)))
          (if (> bonus u0)
            (begin
              (unwrap-panic (pay-bonus ref-2 user bonus u2))
              true
            )
            true
          )
        )
        true
      )
      
      ;; Pay level 3 bonus
      (match level-3-referrer
        ref-3 (let ((bonus (calculate-level-bonus amount u3)))
          (if (> bonus u0)
            (begin
              (unwrap-panic (pay-bonus ref-3 user bonus u3))
              true
            )
            true
          )
        )
        true
      )
      
      ;; Pay level 4 bonus
      (match level-4-referrer
        ref-4 (let ((bonus (calculate-level-bonus amount u4)))
          (if (> bonus u0)
            (begin
              (unwrap-panic (pay-bonus ref-4 user bonus u4))
              true
            )
            true
          )
        )
        true
      )
      
      ;; Pay level 5 bonus
      (match level-5-referrer
        ref-5 (let ((bonus (calculate-level-bonus amount u5)))
          (if (> bonus u0)
            (begin
              (unwrap-panic (pay-bonus ref-5 user bonus u5))
              true
            )
            true
          )
        )
        true
      )
      
      (ok true)
    )
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - USER MANAGEMENT
;; ========================================

;; Register new user with optional referrer
(define-public (register-user (referral-code (string-ascii 20)) (referrer-code (optional (string-ascii 20))))
  (let (
    (user tx-sender)
    (current-block stacks-block-height)
  )
    ;; Check if contract is active
    (asserts! (is-contract-active) ERR_CONTRACT_PAUSED)
    
    ;; Check if user is already registered
    (asserts! (is-none (map-get? users { user: user })) ERR_ALREADY_REGISTERED)
    
    ;; Validate referral code
    (asserts! (is-valid-referral-code referral-code) ERR_INVALID_REFERRAL_CODE)
    
    ;; Check if referral code already exists
    (asserts! (not (referral-code-exists referral-code)) ERR_REFERRAL_CODE_EXISTS)
    
    ;; Process referrer if provided
    (match referrer-code
      ref-code (begin
        ;; Validate referrer code
        (asserts! (is-valid-referral-code ref-code) ERR_INVALID_REFERRAL_CODE)
        
        ;; Get referrer from code
        (match (map-get? referral-codes { code: ref-code })
          referrer-data (let ((referrer-principal (get user referrer-data)))
            ;; Prevent self-referral
            (asserts! (not (is-eq user referrer-principal)) ERR_SELF_REFERRAL)
            
            ;; Prevent circular referrals
            (asserts! (not (check-circular-referral user referrer-principal)) ERR_CIRCULAR_REFERRAL)
            
            ;; Register user with referrer
            (map-set users
              { user: user }
              {
                referral-code: referral-code,
                referrer: (some referrer-principal),
                registration-block: current-block,
                total-referred: u0,
                total-earned: u0,
                is-active: true
              }
            )
            
            ;; Update referrer's referred count
            (map-set users
              { user: referrer-principal }
              (merge 
                (unwrap-panic (map-get? users { user: referrer-principal }))
                { total-referred: (+ (get total-referred (unwrap-panic (map-get? users { user: referrer-principal }))) u1) }
              )
            )
            
            ;; Create referral relationship record
            (map-set user-referrals
              { referrer: referrer-principal, referee: user }
              {
                registration-block: current-block,
                total-bonuses-paid: u0,
                is-active: true
              }
            )
            
            ;; Return success
            true
          )
          ;; Referrer code not found
          false
        )
      )
      ;; No referrer provided
      (begin
        (map-set users
          { user: user }
          {
            referral-code: referral-code,
            referrer: none,
            registration-block: current-block,
            total-referred: u0,
            total-earned: u0,
            is-active: true
          }
        )
        true
      )
    )
    
    ;; Check if registration was successful
    (asserts! (is-some (map-get? users { user: user })) ERR_INVALID_REFERRAL_CODE)
    
    ;; Map referral code to user
    (map-set referral-codes
      { code: referral-code }
      { user: user }
    )
    
    ;; Update total users
    (var-set total-users (+ (var-get total-users) u1))
    
    ;; Print registration event
    (print {
      event: "user-registered",
      user: user,
      referral-code: referral-code,
      referrer: referrer-code,
      block: current-block
    })
    
    (ok true)
  )
)

;; Update user status (activate/deactivate)
(define-public (update-user-status (user principal) (is-active bool))
  (begin
    ;; Only admins can update user status
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    
    ;; Validate principal parameter
    (asserts! (is-valid-principal user) ERR_INVALID_PRINCIPAL)
    
    ;; Check if user exists
    (match (map-get? users { user: user })
      user-data (begin
        (map-set users
          { user: user }
          (merge user-data { is-active: is-active })
        )
        
        (print {
          event: "user-status-updated",
          user: user,
          is-active: is-active,
          admin: tx-sender
        })
        
        (ok true)
      )
      ERR_USER_NOT_FOUND
    )
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - BONUS DISTRIBUTION
;; ========================================

;; Distribute referral bonuses for an activity/purchase
(define-public (distribute-referral-bonuses (user principal) (activity-amount uint))
  (begin
    ;; Check if contract is active
    (asserts! (is-contract-active) ERR_CONTRACT_PAUSED)
    
    ;; Validate principal parameter
    (asserts! (is-valid-principal user) ERR_INVALID_PRINCIPAL)
    
    ;; Validate amount
    (asserts! (> activity-amount u0) ERR_INVALID_AMOUNT)
    
    ;; Check if user is registered and active
    (match (map-get? users { user: user })
      user-data (begin
        (asserts! (get is-active user-data) ERR_USER_NOT_FOUND)
        
        ;; Distribute bonuses through referral chain
        (distribute-bonuses-chain user activity-amount)
      )
      ERR_USER_NOT_FOUND
    )
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - ADMIN FUNCTIONS
;; ========================================

;; Set referral bonus percentage for a level
(define-public (set-referral-bonus (level uint) (percentage uint))
  (begin
    ;; Only admins can set bonuses
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    
    ;; Validate level and percentage
    (asserts! (and (> level u0) (<= level MAX_REFERRAL_LEVELS)) ERR_INVALID_LEVEL)
    (asserts! (<= percentage u10000) ERR_INVALID_PERCENTAGE) ;; Max 100% (10000 basis points)
    
    (map-set referral-bonuses
      { level: level }
      { percentage: percentage }
    )
    
    (print {
      event: "bonus-percentage-updated",
      level: level,
      percentage: percentage,
      admin: tx-sender
    })
    
    (ok true)
  )
)

;; Add admin
(define-public (add-admin (new-admin principal))
  (begin
    ;; Only contract owner can add admins
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    ;; Validate principal parameter
    (asserts! (is-valid-principal new-admin) ERR_INVALID_PRINCIPAL)
    
    ;; Prevent adding contract owner as admin (they already have all permissions)
    (asserts! (not (is-eq new-admin CONTRACT_OWNER)) ERR_INVALID_PRINCIPAL)
    
    (map-set admins
      { admin: new-admin }
      { is-active: true }
    )
    
    (print {
      event: "admin-added",
      admin: new-admin,
      added-by: tx-sender
    })
    
    (ok true)
  )
)

;; Remove admin
(define-public (remove-admin (admin principal))
  (begin
    ;; Only contract owner can remove admins
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    ;; Validate principal parameter
    (asserts! (is-valid-principal admin) ERR_INVALID_PRINCIPAL)
    
    ;; Prevent removing contract owner
    (asserts! (not (is-eq admin CONTRACT_OWNER)) ERR_INVALID_PRINCIPAL)
    
    (map-set admins
      { admin: admin }
      { is-active: false }
    )
    
    (print {
      event: "admin-removed",
      admin: admin,
      removed-by: tx-sender
    })
    
    (ok true)
  )
)

;; Pause/unpause contract
(define-public (set-contract-paused (paused bool))
  (begin
    ;; Only admins can pause/unpause
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    
    (var-set contract-paused paused)
    
    (print {
      event: "contract-pause-toggled",
      paused: paused,
      admin: tx-sender
    })
    
    (ok true)
  )
)

;; Set minimum activity threshold
(define-public (set-minimum-activity-threshold (threshold uint))
  (begin
    ;; Only admins can set threshold
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    
    ;; Validate threshold parameter
    (asserts! (is-valid-threshold threshold) ERR_INVALID_THRESHOLD)
    
    (var-set minimum-activity-threshold threshold)
    
    (print {
      event: "activity-threshold-updated",
      threshold: threshold,
      admin: tx-sender
    })
    
    (ok true)
  )
)

;; ========================================
;; READ-ONLY FUNCTIONS
;; ========================================

;; Get user information
(define-read-only (get-user-info (user principal))
  (map-get? users { user: user })
)

;; Get user by referral code
(define-read-only (get-user-by-referral-code (code (string-ascii 20)))
  (map-get? referral-codes { code: code })
)

;; Get referral bonus percentage for level
(define-read-only (get-referral-bonus (level uint))
  (map-get? referral-bonuses { level: level })
)

;; Get referral relationship
(define-read-only (get-referral-relationship (referrer principal) (referee principal))
  (map-get? user-referrals { referrer: referrer, referee: referee })
)

;; Check if user is admin
(define-read-only (check-admin (user principal))
  (is-admin user)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-users: (var-get total-users),
    total-bonuses-distributed: (var-get total-bonuses-distributed),
    contract-paused: (var-get contract-paused),
    minimum-activity-threshold: (var-get minimum-activity-threshold)
  }
)

;; Check if contract is paused
(define-read-only (is-paused)
  (var-get contract-paused)
)

;; Get referrer chain for a user
(define-read-only (get-referrer-chain (user principal))
  (let (
    ;; Get the referral chain manually with proper optional handling
    (level-1-referrer (match (map-get? users { user: user })
                        user-data (get referrer user-data)
                        none))
    (level-2-referrer (match level-1-referrer 
                        ref-1 (match (map-get? users { user: ref-1 })
                                user-data (get referrer user-data)
                                none)
                        none))
    (level-3-referrer (match level-2-referrer 
                        ref-2 (match (map-get? users { user: ref-2 })
                                user-data (get referrer user-data)
                                none)
                        none))
    (level-4-referrer (match level-3-referrer 
                        ref-3 (match (map-get? users { user: ref-3 })
                                user-data (get referrer user-data)
                                none)
                        none))
    (level-5-referrer (match level-4-referrer 
                        ref-4 (match (map-get? users { user: ref-4 })
                                user-data (get referrer user-data)
                                none)
                        none))
  )
    {
      level-1: level-1-referrer,
      level-2: level-2-referrer,
      level-3: level-3-referrer,
      level-4: level-4-referrer,
      level-5: level-5-referrer
    }
  )
)

;; ========================================
;; CONTRACT INITIALIZATION
;; ========================================

;; Initialize default referral bonuses
(map-set referral-bonuses { level: u1 } { percentage: u1000 })  ;; 10% for level 1
(map-set referral-bonuses { level: u2 } { percentage: u500 })   ;; 5% for level 2  
(map-set referral-bonuses { level: u3 } { percentage: u300 })   ;; 3% for level 3
(map-set referral-bonuses { level: u4 } { percentage: u200 })   ;; 2% for level 4
(map-set referral-bonuses { level: u5 } { percentage: u100 })   ;; 1% for level 5