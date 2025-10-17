;; Epidemic Alert Network - Alert System Contract
;; Public health alert broadcasting and management system

;; ===== CONSTANTS =====

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_ALERT_NOT_FOUND (err u201))
(define-constant ERR_INVALID_PRIORITY (err u202))
(define-constant ERR_INVALID_SCOPE (err u203))
(define-constant ERR_INVALID_MESSAGE (err u204))
(define-constant ERR_ALERT_INACTIVE (err u205))
(define-constant ERR_INVALID_OUTBREAK_ID (err u206))
(define-constant ERR_CONTRACT_PAUSED (err u207))
(define-constant ERR_ALREADY_RESPONDED (err u208))
(define-constant ERR_INVALID_RESPONSE_TYPE (err u209))
(define-constant ERR_INVALID_REGION_LIST (err u210))

;; Alert priority levels
(define-constant PRIORITY_EMERGENCY "Emergency")
(define-constant PRIORITY_HIGH "High")
(define-constant PRIORITY_MEDIUM "Medium")
(define-constant PRIORITY_LOW "Low")

;; Geographic scope types
(define-constant SCOPE_GLOBAL "global")
(define-constant SCOPE_REGIONAL "regional")
(define-constant SCOPE_LOCAL "local")

;; Response types
(define-constant RESPONSE_ACKNOWLEDGED "Acknowledged")
(define-constant RESPONSE_IMPLEMENTED "Implemented")
(define-constant RESPONSE_ESCALATED "Escalated")
(define-constant RESPONSE_REJECTED "Rejected")

;; Maximum values
(define-constant MAX_MESSAGE_LENGTH u500)
(define-constant MAX_REGIONS u50)
(define-constant MAX_ALERTS_PER_OUTBREAK u100)
(define-constant MAX_RESPONSES_PER_ALERT u1000)

;; ===== DATA VARIABLES =====

;; Contract management
(define-data-var contract-owner principal tx-sender)
(define-data-var contract-paused bool false)
(define-data-var alert-counter uint u0)
(define-data-var response-counter uint u0)

;; ===== DATA MAPS =====

;; Authorized alert creators (health officials, authorities)
(define-map authorized-creators principal bool)

;; Main alert registry
(define-map alerts uint {
    id: uint,
    outbreak-id: uint,
    priority: (string-ascii 20),
    message: (string-ascii 500),
    geographic-scope: (string-ascii 20),
    target-regions: (list 50 (string-ascii 50)),
    creator: principal,
    timestamp: uint,
    active: bool,
    expiry-time: (optional uint),
    response-count: uint,
    last-updated: uint
})

;; Alert responses from community/authorities
(define-map alert-responses uint {
    id: uint,
    alert-id: uint,
    responder: principal,
    response-type: (string-ascii 20),
    response-message: (string-ascii 200),
    timestamp: uint,
    verified: bool
})

;; Track which users have responded to which alerts
(define-map user-alert-responses {user: principal, alert-id: uint} bool)

;; Priority-based alert index
(define-map priority-alerts (string-ascii 20) (list 1000 uint))

;; Outbreak-based alert index
(define-map outbreak-alerts uint (list 100 uint))

;; Region-based alert index
(define-map region-alerts (string-ascii 50) (list 1000 uint))

;; Active alerts index
(define-map active-alerts-index bool (list 1000 uint))

;; Creator-based alert index
(define-map creator-alerts principal (list 1000 uint))

;; ===== PRIVATE FUNCTIONS =====

;; Validate priority level
(define-private (is-valid-priority (priority (string-ascii 20)))
    (or 
        (is-eq priority PRIORITY_EMERGENCY)
        (is-eq priority PRIORITY_HIGH)
        (is-eq priority PRIORITY_MEDIUM)
        (is-eq priority PRIORITY_LOW)
    )
)

;; Validate geographic scope
(define-private (is-valid-scope (scope (string-ascii 20)))
    (or 
        (is-eq scope SCOPE_GLOBAL)
        (is-eq scope SCOPE_REGIONAL)
        (is-eq scope SCOPE_LOCAL)
    )
)

;; Validate response type
(define-private (is-valid-response-type (response-type (string-ascii 20)))
    (or 
        (is-eq response-type RESPONSE_ACKNOWLEDGED)
        (is-eq response-type RESPONSE_IMPLEMENTED)
        (is-eq response-type RESPONSE_ESCALATED)
        (is-eq response-type RESPONSE_REJECTED)
    )
)

;; Check if user is authorized to create alerts
(define-private (is-authorized-creator (caller principal))
    (or 
        (is-eq caller (var-get contract-owner))
        (default-to false (map-get? authorized-creators caller))
    )
)

;; Check if user has already responded to an alert
(define-private (has-user-responded (user principal) (alert-id uint))
    (default-to false (map-get? user-alert-responses {user: user, alert-id: alert-id}))
)

;; Add alert to priority index
(define-private (add-to-priority-index (priority (string-ascii 20)) (alert-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? priority-alerts priority))))
            (map-set priority-alerts priority (unwrap-panic (as-max-len? (append current-list alert-id) u1000)))
        )
        true
    )
)

;; Add alert to outbreak index
(define-private (add-to-outbreak-index (outbreak-id uint) (alert-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? outbreak-alerts outbreak-id))))
            (map-set outbreak-alerts outbreak-id (unwrap-panic (as-max-len? (append current-list alert-id) u100)))
        )
        true
    )
)

;; Add alert to region indexes
(define-private (add-to-region-indexes (regions (list 50 (string-ascii 50))) (alert-id uint))
    (fold add-single-region-index regions alert-id)
)

;; Helper for adding to single region index
(define-private (add-single-region-index (region (string-ascii 50)) (alert-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? region-alerts region))))
            (map-set region-alerts region (unwrap-panic (as-max-len? (append current-list alert-id) u1000)))
        )
        alert-id
    )
)

;; Add to active alerts index
(define-private (add-to-active-index (alert-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? active-alerts-index true))))
            (map-set active-alerts-index true (unwrap-panic (as-max-len? (append current-list alert-id) u1000)))
        )
        true
    )
)

;; Add to creator index
(define-private (add-to-creator-index (creator principal) (alert-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? creator-alerts creator))))
            (map-set creator-alerts creator (unwrap-panic (as-max-len? (append current-list alert-id) u1000)))
        )
        true
    )
)

;; Calculate alert priority score for sorting
(define-private (get-priority-score (priority (string-ascii 20)))
    (if (is-eq priority PRIORITY_EMERGENCY) u4
        (if (is-eq priority PRIORITY_HIGH) u3
            (if (is-eq priority PRIORITY_MEDIUM) u2 u1))))

;; ===== PUBLIC FUNCTIONS =====

;; Create a new public health alert
(define-public (create-alert 
    (outbreak-id uint)
    (priority (string-ascii 20))
    (message (string-ascii 500))
    (geographic-scope (string-ascii 20))
    (target-regions (list 50 (string-ascii 50)))
    (expiry-time (optional uint))
)
    (begin
        ;; Check if contract is paused
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        
        ;; Check authorization
        (asserts! (is-authorized-creator tx-sender) ERR_NOT_AUTHORIZED)
        
        ;; Validate inputs
        (asserts! (> outbreak-id u0) ERR_INVALID_OUTBREAK_ID)
        (asserts! (is-valid-priority priority) ERR_INVALID_PRIORITY)
        (asserts! (and (> (len message) u0) (<= (len message) MAX_MESSAGE_LENGTH)) ERR_INVALID_MESSAGE)
        (asserts! (is-valid-scope geographic-scope) ERR_INVALID_SCOPE)
        (asserts! (<= (len target-regions) MAX_REGIONS) ERR_INVALID_REGION_LIST)
        
        ;; Increment counter and get new ID
        (var-set alert-counter (+ (var-get alert-counter) u1))
        (let 
            ((alert-id (var-get alert-counter))
             (current-time stacks-block-height))
            
            ;; Create alert record
            (map-set alerts alert-id {
                id: alert-id,
                outbreak-id: outbreak-id,
                priority: priority,
                message: message,
                geographic-scope: geographic-scope,
                target-regions: target-regions,
                creator: tx-sender,
                timestamp: current-time,
                active: true,
                expiry-time: expiry-time,
                response-count: u0,
                last-updated: current-time
            })
            
            ;; Add to indexes
            (add-to-priority-index priority alert-id)
            (add-to-outbreak-index outbreak-id alert-id)
            (add-to-region-indexes target-regions alert-id)
            (add-to-active-index alert-id)
            (add-to-creator-index tx-sender alert-id)
            
            (ok alert-id)
        )
    )
)

;; Update alert status (activate/deactivate)
(define-public (update-alert-status (alert-id uint) (active bool))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (is-authorized-creator tx-sender) ERR_NOT_AUTHORIZED)
        
        (match (map-get? alerts alert-id)
            alert-data
            (let 
                ((updated-data (merge alert-data {
                    active: active,
                    last-updated: stacks-block-height
                })))
                (map-set alerts alert-id updated-data)
                (ok true)
            )
            ERR_ALERT_NOT_FOUND
        )
    )
)

;; Record a response to an alert
(define-public (record-alert-response 
    (alert-id uint)
    (response-type (string-ascii 20))
    (response-message (string-ascii 200))
)
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (is-valid-response-type response-type) ERR_INVALID_RESPONSE_TYPE)
        (asserts! (<= (len response-message) u200) ERR_INVALID_MESSAGE)
        
        ;; Check if alert exists and is active
        (match (map-get? alerts alert-id)
            alert-data
            (begin
                (asserts! (get active alert-data) ERR_ALERT_INACTIVE)
                (asserts! (not (has-user-responded tx-sender alert-id)) ERR_ALREADY_RESPONDED)
                
                ;; Increment response counter
                (var-set response-counter (+ (var-get response-counter) u1))
                (let 
                    ((response-id (var-get response-counter))
                     (current-time stacks-block-height))
                    
                    ;; Create response record
                    (map-set alert-responses response-id {
                        id: response-id,
                        alert-id: alert-id,
                        responder: tx-sender,
                        response-type: response-type,
                        response-message: response-message,
                        timestamp: current-time,
                        verified: false
                    })
                    
                    ;; Mark user as having responded
                    (map-set user-alert-responses {user: tx-sender, alert-id: alert-id} true)
                    
                    ;; Update alert response count
                    (let 
                        ((updated-alert (merge alert-data {
                            response-count: (+ (get response-count alert-data) u1),
                            last-updated: current-time
                        })))
                        (map-set alerts alert-id updated-alert)
                    )
                    
                    (ok response-id)
                )
            )
            ERR_ALERT_NOT_FOUND
        )
    )
)

;; Verify a response (only for authorized users)
(define-public (verify-response (response-id uint))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (is-authorized-creator tx-sender) ERR_NOT_AUTHORIZED)
        
        (match (map-get? alert-responses response-id)
            response-data
            (let 
                ((updated-response (merge response-data {verified: true})))
                (map-set alert-responses response-id updated-response)
                (ok true)
            )
            ERR_ALERT_NOT_FOUND
        )
    )
)

;; ===== ADMIN FUNCTIONS =====

;; Add authorized alert creator
(define-public (add-authorized-creator (creator principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (map-set authorized-creators creator true)
        (ok true)
    )
)

;; Remove authorized alert creator
(define-public (remove-authorized-creator (creator principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (map-delete authorized-creators creator)
        (ok true)
    )
)

;; Pause contract
(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set contract-paused true)
        (ok true)
    )
)

;; Unpause contract
(define-public (unpause-contract)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set contract-paused false)
        (ok true)
    )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get alert by ID
(define-read-only (get-alert (alert-id uint))
    (map-get? alerts alert-id)
)

;; Get response by ID
(define-read-only (get-response (response-id uint))
    (map-get? alert-responses response-id)
)

;; Get alerts by outbreak ID
(define-read-only (get-alerts-by-outbreak (outbreak-id uint))
    (default-to (list) (map-get? outbreak-alerts outbreak-id))
)

;; Get alerts by priority
(define-read-only (get-alerts-by-priority (priority (string-ascii 20)))
    (default-to (list) (map-get? priority-alerts priority))
)

;; Get alerts by region
(define-read-only (get-alerts-by-region (region (string-ascii 50)))
    (default-to (list) (map-get? region-alerts region))
)

;; Get active alerts
(define-read-only (get-active-alerts)
    (default-to (list) (map-get? active-alerts-index true))
)

;; Get alerts by creator
(define-read-only (get-alerts-by-creator (creator principal))
    (default-to (list) (map-get? creator-alerts creator))
)

;; Get emergency alerts
(define-read-only (get-emergency-alerts)
    (get-alerts-by-priority PRIORITY_EMERGENCY)
)

;; Get high priority alerts
(define-read-only (get-high-priority-alerts)
    (get-alerts-by-priority PRIORITY_HIGH)
)

;; Check if user has responded to alert
(define-read-only (has-user-responded-to-alert (user principal) (alert-id uint))
    (has-user-responded user alert-id)
)

;; Check if user is authorized creator
(define-read-only (is-creator-authorized (creator principal))
    (is-authorized-creator creator)
)

;; Get total alert count
(define-read-only (get-alert-count)
    (var-get alert-counter)
)

;; Get total response count
(define-read-only (get-response-count)
    (var-get response-counter)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

;; Get alert system statistics
(define-read-only (get-alert-statistics)
    {
        total-alerts: (var-get alert-counter),
        total-responses: (var-get response-counter),
        active-alerts: (len (get-active-alerts)),
        emergency-alerts: (len (get-emergency-alerts)),
        high-priority-alerts: (len (get-high-priority-alerts)),
        medium-priority-alerts: (len (get-alerts-by-priority PRIORITY_MEDIUM)),
        low-priority-alerts: (len (get-alerts-by-priority PRIORITY_LOW))
    }
)

;; title: alert-system
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

