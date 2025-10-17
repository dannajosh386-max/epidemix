;; Epidemic Alert Network - Outbreak Registry Contract
;; Immutable logging and tracking of disease outbreaks

;; ===== CONSTANTS =====

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_DISEASE_NAME (err u101))
(define-constant ERR_INVALID_LOCATION (err u102))
(define-constant ERR_INVALID_SEVERITY (err u103))
(define-constant ERR_INVALID_STATUS (err u104))
(define-constant ERR_OUTBREAK_NOT_FOUND (err u105))
(define-constant ERR_INVALID_COORDINATES (err u106))
(define-constant ERR_INVALID_CASE_COUNT (err u107))
(define-constant ERR_ALREADY_VERIFIED (err u108))
(define-constant ERR_CONTRACT_PAUSED (err u109))
(define-constant ERR_INVALID_INPUT_LENGTH (err u110))

;; Maximum values for validation
(define-constant MAX_STRING_LENGTH u100)
(define-constant MAX_CASE_COUNT u10000000)
(define-constant MAX_DEATH_COUNT u1000000)
(define-constant MIN_LATITUDE -90000000)
(define-constant MAX_LATITUDE 90000000)
(define-constant MIN_LONGITUDE -180000000)
(define-constant MAX_LONGITUDE 180000000)

;; Valid severity levels
(define-constant SEVERITY_LOW "Low")
(define-constant SEVERITY_MEDIUM "Medium")
(define-constant SEVERITY_HIGH "High")
(define-constant SEVERITY_CRITICAL "Critical")

;; Valid status levels
(define-constant STATUS_ACTIVE "Active")
(define-constant STATUS_CONTAINED "Contained")
(define-constant STATUS_RESOLVED "Resolved")
(define-constant STATUS_MONITORING "Monitoring")

;; ===== DATA VARIABLES =====

;; Contract management
(define-data-var contract-owner principal tx-sender)
(define-data-var contract-paused bool false)
(define-data-var outbreak-counter uint u0)

;; ===== DATA MAPS =====

;; Authorized health officials
(define-map authorized-reporters principal bool)

;; Main outbreak registry
(define-map outbreaks uint {
    id: uint,
    disease-name: (string-ascii 100),
    country: (string-ascii 50),
    region: (string-ascii 50),
    latitude: int,
    longitude: int,
    severity: (string-ascii 20),
    status: (string-ascii 20),
    case-count: uint,
    death-count: uint,
    reporter: principal,
    timestamp: uint,
    verified: bool,
    last-updated: uint,
    additional-info: (string-ascii 500)
})

;; Disease-based index for querying
(define-map disease-outbreaks (string-ascii 100) (list 1000 uint))

;; Location-based index for querying
(define-map location-outbreaks (string-ascii 100) (list 1000 uint))

;; Severity-based index for querying
(define-map severity-outbreaks (string-ascii 20) (list 1000 uint))

;; Status-based index for querying
(define-map status-outbreaks (string-ascii 20) (list 1000 uint))

;; Reporter-based index
(define-map reporter-outbreaks principal (list 1000 uint))

;; ===== PRIVATE FUNCTIONS =====

;; Validate disease name
(define-private (is-valid-disease-name (disease-name (string-ascii 100)))
    (and 
        (> (len disease-name) u0)
        (<= (len disease-name) MAX_STRING_LENGTH)
    )
)

;; Validate location strings
(define-private (is-valid-location (location (string-ascii 50)))
    (and 
        (> (len location) u0)
        (<= (len location) u50)
    )
)

;; Validate severity level
(define-private (is-valid-severity (severity (string-ascii 20)))
    (or 
        (is-eq severity SEVERITY_LOW)
        (is-eq severity SEVERITY_MEDIUM)
        (is-eq severity SEVERITY_HIGH)
        (is-eq severity SEVERITY_CRITICAL)
    )
)

;; Validate status
(define-private (is-valid-status (status (string-ascii 20)))
    (or 
        (is-eq status STATUS_ACTIVE)
        (is-eq status STATUS_CONTAINED)
        (is-eq status STATUS_RESOLVED)
        (is-eq status STATUS_MONITORING)
    )
)

;; Validate coordinates
(define-private (is-valid-coordinates (lat int) (lng int))
    (and 
        (>= lat MIN_LATITUDE)
        (<= lat MAX_LATITUDE)
        (>= lng MIN_LONGITUDE)
        (<= lng MAX_LONGITUDE)
    )
)

;; Validate case counts
(define-private (is-valid-case-count (case-count uint) (death-count uint))
    (and 
        (<= case-count MAX_CASE_COUNT)
        (<= death-count MAX_DEATH_COUNT)
        (>= death-count u0)
        (>= case-count u0)
        (<= death-count case-count)
    )
)

;; Check if caller is authorized
(define-private (is-authorized (caller principal))
    (or 
        (is-eq caller (var-get contract-owner))
        (default-to false (map-get? authorized-reporters caller))
    )
)

;; Add outbreak to disease index
(define-private (add-to-disease-index (disease-name (string-ascii 100)) (outbreak-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? disease-outbreaks disease-name))))
            (map-set disease-outbreaks disease-name (unwrap-panic (as-max-len? (append current-list outbreak-id) u1000)))
        )
        true
    )
)

;; Add outbreak to location index
(define-private (add-to-location-index (country (string-ascii 50)) (outbreak-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? location-outbreaks country))))
            (map-set location-outbreaks country (unwrap-panic (as-max-len? (append current-list outbreak-id) u1000)))
        )
        true
    )
)

;; Add outbreak to severity index
(define-private (add-to-severity-index (severity (string-ascii 20)) (outbreak-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? severity-outbreaks severity))))
            (map-set severity-outbreaks severity (unwrap-panic (as-max-len? (append current-list outbreak-id) u1000)))
        )
        true
    )
)

;; Add outbreak to status index
(define-private (add-to-status-index (status (string-ascii 20)) (outbreak-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? status-outbreaks status))))
            (map-set status-outbreaks status (unwrap-panic (as-max-len? (append current-list outbreak-id) u1000)))
        )
        true
    )
)

;; Add outbreak to reporter index
(define-private (add-to-reporter-index (reporter principal) (outbreak-id uint))
    (begin
        (let 
            ((current-list (default-to (list) (map-get? reporter-outbreaks reporter))))
            (map-set reporter-outbreaks reporter (unwrap-panic (as-max-len? (append current-list outbreak-id) u1000)))
        )
        true
    )
)

;; ===== PUBLIC FUNCTIONS =====

;; Log a new outbreak
(define-public (log-outbreak 
    (disease-name (string-ascii 100))
    (country (string-ascii 50))
    (region (string-ascii 50))
    (latitude int)
    (longitude int)
    (severity (string-ascii 20))
    (case-count uint)
    (death-count uint)
    (additional-info (string-ascii 500))
)
    (begin
        ;; Check if contract is paused
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        
        ;; Check authorization
        (asserts! (is-authorized tx-sender) ERR_NOT_AUTHORIZED)
        
        ;; Validate inputs
        (asserts! (is-valid-disease-name disease-name) ERR_INVALID_DISEASE_NAME)
        (asserts! (is-valid-location country) ERR_INVALID_LOCATION)
        (asserts! (is-valid-location region) ERR_INVALID_LOCATION)
        (asserts! (is-valid-severity severity) ERR_INVALID_SEVERITY)
        (asserts! (is-valid-coordinates latitude longitude) ERR_INVALID_COORDINATES)
        (asserts! (is-valid-case-count case-count death-count) ERR_INVALID_CASE_COUNT)
        (asserts! (<= (len additional-info) u500) ERR_INVALID_INPUT_LENGTH)
        
        ;; Increment counter and get new ID
        (var-set outbreak-counter (+ (var-get outbreak-counter) u1))
        (let 
            ((outbreak-id (var-get outbreak-counter))
             (current-time stacks-block-height))
            
            ;; Create outbreak record
            (map-set outbreaks outbreak-id {
                id: outbreak-id,
                disease-name: disease-name,
                country: country,
                region: region,
                latitude: latitude,
                longitude: longitude,
                severity: severity,
                status: STATUS_ACTIVE,
                case-count: case-count,
                death-count: death-count,
                reporter: tx-sender,
                timestamp: current-time,
                verified: false,
                last-updated: current-time,
                additional-info: additional-info
            })
            
            ;; Add to indexes
            (add-to-disease-index disease-name outbreak-id)
            (add-to-location-index country outbreak-id)
            (add-to-severity-index severity outbreak-id)
            (add-to-status-index STATUS_ACTIVE outbreak-id)
            (add-to-reporter-index tx-sender outbreak-id)
            
            (ok outbreak-id)
        )
    )
)

;; Update outbreak status
(define-public (update-outbreak-status (outbreak-id uint) (new-status (string-ascii 20)))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (is-authorized tx-sender) ERR_NOT_AUTHORIZED)
        (asserts! (is-valid-status new-status) ERR_INVALID_STATUS)
        
        (match (map-get? outbreaks outbreak-id)
            outbreak-data 
            (let 
                ((updated-data (merge outbreak-data {
                    status: new-status,
                    last-updated: stacks-block-height
                })))
                (map-set outbreaks outbreak-id updated-data)
                (add-to-status-index new-status outbreak-id)
                (ok true)
            )
            ERR_OUTBREAK_NOT_FOUND
        )
    )
)

;; Update case counts
(define-public (update-case-count (outbreak-id uint) (new-case-count uint) (new-death-count uint))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (is-authorized tx-sender) ERR_NOT_AUTHORIZED)
        (asserts! (is-valid-case-count new-case-count new-death-count) ERR_INVALID_CASE_COUNT)
        
        (match (map-get? outbreaks outbreak-id)
            outbreak-data
            (let 
                ((updated-data (merge outbreak-data {
                    case-count: new-case-count,
                    death-count: new-death-count,
                    last-updated: stacks-block-height
                })))
                (map-set outbreaks outbreak-id updated-data)
                (ok true)
            )
            ERR_OUTBREAK_NOT_FOUND
        )
    )
)

;; Verify an outbreak (mark as verified by authorities)
(define-public (verify-outbreak (outbreak-id uint))
    (begin
        (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
        (asserts! (is-authorized tx-sender) ERR_NOT_AUTHORIZED)
        
        (match (map-get? outbreaks outbreak-id)
            outbreak-data
            (begin
                (asserts! (not (get verified outbreak-data)) ERR_ALREADY_VERIFIED)
                (let 
                    ((updated-data (merge outbreak-data {
                        verified: true,
                        last-updated: stacks-block-height
                    })))
                    (map-set outbreaks outbreak-id updated-data)
                    (ok true)
                )
            )
            ERR_OUTBREAK_NOT_FOUND
        )
    )
)

;; ===== ADMIN FUNCTIONS =====

;; Add authorized reporter
(define-public (add-authorized-reporter (reporter principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (map-set authorized-reporters reporter true)
        (ok true)
    )
)

;; Remove authorized reporter
(define-public (remove-authorized-reporter (reporter principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (map-delete authorized-reporters reporter)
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

;; Get outbreak by ID
(define-read-only (get-outbreak (outbreak-id uint))
    (map-get? outbreaks outbreak-id)
)

;; Get outbreaks by disease
(define-read-only (get-outbreaks-by-disease (disease-name (string-ascii 100)))
    (default-to (list) (map-get? disease-outbreaks disease-name))
)

;; Get outbreaks by country
(define-read-only (get-outbreaks-by-location (country (string-ascii 50)))
    (default-to (list) (map-get? location-outbreaks country))
)

;; Get outbreaks by severity
(define-read-only (get-outbreaks-by-severity (severity (string-ascii 20)))
    (default-to (list) (map-get? severity-outbreaks severity))
)

;; Get outbreaks by status
(define-read-only (get-outbreaks-by-status (status (string-ascii 20)))
    (default-to (list) (map-get? status-outbreaks status))
)

;; Get active outbreaks
(define-read-only (get-active-outbreaks)
    (get-outbreaks-by-status STATUS_ACTIVE)
)

;; Get outbreaks by reporter
(define-read-only (get-outbreaks-by-reporter (reporter principal))
    (default-to (list) (map-get? reporter-outbreaks reporter))
)

;; Get total outbreak count
(define-read-only (get-outbreak-count)
    (var-get outbreak-counter)
)

;; Check if reporter is authorized
(define-read-only (is-reporter-authorized (reporter principal))
    (is-authorized reporter)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

;; Get outbreak statistics
(define-read-only (get-outbreak-statistics)
    {
        total-outbreaks: (var-get outbreak-counter),
        active-outbreaks: (len (get-active-outbreaks)),
        contained-outbreaks: (len (get-outbreaks-by-status STATUS_CONTAINED)),
        resolved-outbreaks: (len (get-outbreaks-by-status STATUS_RESOLVED)),
        monitoring-outbreaks: (len (get-outbreaks-by-status STATUS_MONITORING))
    }
)

;; title: outbreak-registry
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

