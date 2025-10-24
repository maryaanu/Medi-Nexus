;; HealthVault: Decentralized Patient Health Monitoring & Medical Compliance Platform
;; A blockchain-based infrastructure enabling real-time patient vitals tracking,
;; verification, and medical compliance through IoT health devices, certified physicians,
;; and distributed governance protocols for healthcare transparency and patient safety

;; Primary contract ownership and governance management
(define-data-var contract-owner-address principal tx-sender)
(define-data-var authorized-platform-supervisors (list 10 principal) (list))

;; Patient vitals measurement records with comprehensive parameter tracking
(define-map patient-vitals-measurement-records
  {
    patient-identifier: uint,
    vitals-collection-timestamp: uint
  }
  {
    blood-acidity-ph-level: uint,                  ;; pH multiplied by 100 for precision (735 = pH 7.35)
    blood-oxygen-saturation-percentage: uint,      ;; SpO2 percentage * 100
    heart-rate-beats-per-minute: uint,             ;; Heart rate in BPM * 100
    body-temperature-fahrenheit: uint,             ;; Temperature in Fahrenheit * 100
    blood-pressure-systolic-mmhg: uint,            ;; Systolic pressure in mmHg
    blood-glucose-level-mgdl: uint,                ;; Blood glucose in mg/dL
    vitals-verification-status: bool,
    verified-by-physician: (optional principal)
  }
)

;; Authorized IoT medical device operators and data collection providers registry
(define-map certified-medical-device-operators principal bool)

;; Accredited medical facility registry with operational details
(define-map medical-facility-registry
  uint
  {
    facility-official-name: (string-ascii 50),
    facility-location-address: (string-ascii 100),
    facility-active-accreditation-status: bool
  }
)

;; Patient monitoring locations with detailed site information
(define-map patient-monitoring-location-registry
  uint
  {
    location-descriptive-name: (string-ascii 50),
    latitude-coordinate-precise: int,              ;; Latitude * 1,000,000 for precision
    longitude-coordinate-precise: int,             ;; Longitude * 1,000,000 for precision
    facility-type-classification: (string-ascii 20),
    monitoring-location-operational-status: bool
  }
)

;; Auto-incrementing unique identifier counters
(define-data-var next-patient-location-id uint u1)
(define-data-var next-facility-registration-id uint u1)

;; System error constants with standardized naming
(define-constant ERR-UNAUTHORIZED-ACCESS u1)
(define-constant ERR-INVALID-DATA-FORMAT u2)
(define-constant ERR-RECORD-NOT-FOUND u3)
(define-constant ERR-ALREADY-VERIFIED u4)
(define-constant ERR-VALUE-OUT-OF-RANGE u5)
(define-constant ERR-INVALID-PARAMETERS u6)
(define-constant ERR-DUPLICATE-RECORD u7)
(define-constant ERR-CAPACITY-EXCEEDED u8)

;; Medical safety standards and regulatory thresholds
(define-constant safe-ph-level-minimum u730)                     ;; pH 7.30 minimum arterial blood pH
(define-constant safe-ph-level-maximum u745)                     ;; pH 7.45 maximum arterial blood pH
(define-constant minimum-oxygen-saturation-required u9000)       ;; 90% minimum SpO2 for normal health
(define-constant maximum-heart-rate-safe-level u10000)           ;; 100 BPM maximum resting heart rate
(define-constant maximum-temperature-safe-level u10040)          ;; 100.4F maximum normal body temperature

;; Geographic coordinate system boundaries for validation
(define-constant latitude-maximum-boundary 90000000)             ;; 90.000000 degrees North maximum latitude
(define-constant latitude-minimum-boundary -90000000)            ;; 90.000000 degrees South minimum latitude
(define-constant longitude-maximum-boundary 180000000)           ;; 180.000000 degrees East maximum longitude
(define-constant longitude-minimum-boundary -180000000)          ;; 180.000000 degrees West minimum longitude

;; System operational constraints and limits
(define-constant maximum-timestamp-value-allowed u281474976710655)   ;; Maximum uint64 timestamp value
(define-constant maximum-supervisor-capacity u10)                    ;; Maximum platform supervisors
(define-constant maximum-ph-measurement-value u1400)                 ;; pH 14.00 absolute maximum value
(define-constant maximum-temperature-measurement u11200)             ;; 112F absolute maximum temperature

;; Input validation helper functions for data integrity
(define-private (validate-text-input-not-empty (text-input (string-ascii 100)))
  (> (len text-input) u0)
)

;; Facility type classification validation
(define-private (validate-facility-type-classification (facility-type (string-ascii 20)))
  (or 
    (is-eq facility-type "hospital")
    (is-eq facility-type "clinic")
    (is-eq facility-type "laboratory")
    (is-eq facility-type "urgent-care")
    (is-eq facility-type "nursing-home")
    (is-eq facility-type "rehab-center")
    (is-eq facility-type "hospice")
    (is-eq facility-type "pharmacy")
    (is-eq facility-type "diagnostic-center")
    (is-eq facility-type "outpatient")
  )
)

;; Geographic coordinate validation within Earth's boundaries
(define-private (validate-coordinate-boundaries (latitude-value int) (longitude-value int))
  (and 
    (>= latitude-value latitude-minimum-boundary)
    (<= latitude-value latitude-maximum-boundary)
    (>= longitude-value longitude-minimum-boundary)
    (<= longitude-value longitude-maximum-boundary)
  )
)

;; Patient location existence verification
(define-private (verify-patient-location-exists (location-id uint))
  (and 
    (> location-id u0)
    (< location-id (var-get next-patient-location-id))
    (is-some (map-get? patient-monitoring-location-registry location-id))
  )
)

;; Timestamp format validation for data collection
(define-private (validate-timestamp-within-bounds (timestamp-value uint))
  (and 
    (> timestamp-value u0)
    (<= timestamp-value maximum-timestamp-value-allowed)
  )
)

;; Comprehensive patient vitals parameter validation
(define-private (validate-patient-vitals-parameters
                 (ph-measurement uint) (oxygen-measurement uint) (heart-rate-measurement uint) 
                 (temperature-measurement uint) (blood-pressure-measurement uint) (glucose-measurement uint))
  (and
    (and (>= ph-measurement u0) (<= ph-measurement maximum-ph-measurement-value))
    (>= oxygen-measurement u0)
    (>= heart-rate-measurement u0)
    (and (>= temperature-measurement u0) (<= temperature-measurement maximum-temperature-measurement))
    (>= blood-pressure-measurement u0)
    (>= glucose-measurement u0)
  )
)

;; Administrative privilege verification functions
(define-read-only (check-user-supervisor-status (user-address principal))
  (is-some (index-of (var-get authorized-platform-supervisors) user-address))
)

(define-read-only (check-contract-owner-status (user-address principal))
  (is-eq user-address (var-get contract-owner-address))
)

(define-read-only (verify-administrative-access-rights (user-address principal))
  (or (check-contract-owner-status user-address) (check-user-supervisor-status user-address))
)

(define-read-only (verify-device-operator-certification (operator-address principal))
  (default-to false (map-get? certified-medical-device-operators operator-address))
)

;; Platform initialization and setup
(define-public (initialize-health-monitoring-platform)
  (begin
    (asserts! (check-contract-owner-status tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (ok true)
  )
)

;; Supervisor management and privilege control
(define-public (add-platform-supervisor (new-supervisor-address principal))
  (begin
    (asserts! (verify-administrative-access-rights tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (is-none (index-of (var-get authorized-platform-supervisors) new-supervisor-address)) 
              (err ERR-DUPLICATE-RECORD))
    
    (let ((current-supervisor-list (var-get authorized-platform-supervisors)))
      (asserts! (< (len current-supervisor-list) maximum-supervisor-capacity) 
                (err ERR-CAPACITY-EXCEEDED))
      
      (let ((updated-supervisor-list 
              (unwrap! (as-max-len? (concat current-supervisor-list (list new-supervisor-address)) u10) 
                      (err ERR-CAPACITY-EXCEEDED))))
        (var-set authorized-platform-supervisors updated-supervisor-list)
        (ok true)
      )
    )
  )
)

(define-public (remove-platform-supervisor (supervisor-address-to-remove principal))
  (begin
    (asserts! (check-contract-owner-status tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (is-some (index-of (var-get authorized-platform-supervisors) supervisor-address-to-remove)) 
              (err ERR-RECORD-NOT-FOUND))
    
    (let ((current-supervisor-list (var-get authorized-platform-supervisors))
          (supervisor-list-position (unwrap! (index-of current-supervisor-list supervisor-address-to-remove)
                                       (err ERR-RECORD-NOT-FOUND))))
      (if (is-eq supervisor-list-position u0)
        (if (is-eq (len current-supervisor-list) u1)
          (var-set authorized-platform-supervisors (list))
          (var-set authorized-platform-supervisors 
                   (unwrap! (slice? current-supervisor-list u1 (len current-supervisor-list))
                           (err ERR-RECORD-NOT-FOUND))))
        (let ((supervisors-before-target (unwrap! (slice? current-supervisor-list u0 supervisor-list-position) 
                                                    (err ERR-RECORD-NOT-FOUND)))
              (supervisors-after-target (if (< (+ supervisor-list-position u1) (len current-supervisor-list))
                                             (unwrap! (slice? current-supervisor-list (+ supervisor-list-position u1) (len current-supervisor-list))
                                                     (err ERR-RECORD-NOT-FOUND))
                                             (list))))
          (var-set authorized-platform-supervisors 
                   (unwrap! (as-max-len? (concat supervisors-before-target supervisors-after-target) u10)
                           (err ERR-CAPACITY-EXCEEDED)))
        )
      )
      (ok true)
    )
  )
)

;; Medical device operator certification management
(define-public (authorize-medical-device-operator (operator-address principal))
  (begin
    (asserts! (verify-administrative-access-rights tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (not (verify-device-operator-certification operator-address)) (err ERR-DUPLICATE-RECORD))
    
    (map-set certified-medical-device-operators operator-address true)
    (ok true)
  )
)

(define-public (revoke-device-operator-authorization (operator-address principal))
  (begin
    (asserts! (verify-administrative-access-rights tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (verify-device-operator-certification operator-address) (err ERR-RECORD-NOT-FOUND))
    
    (map-set certified-medical-device-operators operator-address false)
    (ok true)
  )
)

;; Medical facility registration and management
(define-public (register-medical-facility 
                (facility-name (string-ascii 50)) 
                (facility-address (string-ascii 100)))
  (begin
    (asserts! (verify-administrative-access-rights tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (validate-text-input-not-empty facility-name) (err ERR-INVALID-PARAMETERS))
    (asserts! (validate-text-input-not-empty facility-address) (err ERR-INVALID-PARAMETERS))
    
    (let ((new-facility-identifier (var-get next-facility-registration-id)))
      (map-set medical-facility-registry 
               new-facility-identifier 
               {
                 facility-official-name: facility-name,
                 facility-location-address: facility-address,
                 facility-active-accreditation-status: true
               })
      (var-set next-facility-registration-id (+ new-facility-identifier u1))
      (ok new-facility-identifier)
    )
  )
)

(define-public (deactivate-medical-facility (facility-identifier uint))
  (begin
    (asserts! (verify-administrative-access-rights tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    
    (let ((facility-record (map-get? medical-facility-registry facility-identifier)))
      (asserts! (is-some facility-record) (err ERR-RECORD-NOT-FOUND))
      
      (map-set medical-facility-registry 
               facility-identifier 
               (merge (unwrap! facility-record (err ERR-RECORD-NOT-FOUND))
                      { facility-active-accreditation-status: false }))
      (ok true)
    )
  )
)

;; Patient monitoring location establishment and management
(define-public (create-patient-monitoring-location 
                (location-name (string-ascii 50)) 
                (latitude-coordinate int) 
                (longitude-coordinate int) 
                (facility-classification (string-ascii 20)))
  (begin
    (asserts! (verify-administrative-access-rights tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (validate-text-input-not-empty location-name) (err ERR-INVALID-PARAMETERS))
    (asserts! (validate-coordinate-boundaries latitude-coordinate longitude-coordinate) (err ERR-VALUE-OUT-OF-RANGE))
    (asserts! (validate-facility-type-classification facility-classification) (err ERR-INVALID-PARAMETERS))
    
    (let ((new-location-identifier (var-get next-patient-location-id)))
      (map-set patient-monitoring-location-registry 
               new-location-identifier 
               {
                 location-descriptive-name: location-name,
                 latitude-coordinate-precise: latitude-coordinate,
                 longitude-coordinate-precise: longitude-coordinate,
                 facility-type-classification: facility-classification,
                 monitoring-location-operational-status: true
               })
      (var-set next-patient-location-id (+ new-location-identifier u1))
      (ok new-location-identifier)
    )
  )
)

(define-public (disable-patient-monitoring-location (location-identifier uint))
  (begin
    (asserts! (verify-administrative-access-rights tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    
    (let ((location-record (map-get? patient-monitoring-location-registry location-identifier)))
      (asserts! (is-some location-record) (err ERR-RECORD-NOT-FOUND))
      
      (map-set patient-monitoring-location-registry 
               location-identifier 
               (merge (unwrap! location-record (err ERR-RECORD-NOT-FOUND))
                      { monitoring-location-operational-status: false }))
      (ok true)
    )
  )
)

;; Patient vitals data collection and measurement storage
(define-public (submit-patient-vitals-measurement-data
                (patient-location-id uint)
                (vitals-collection-timestamp uint)
                (ph-level-value uint)
                (oxygen-saturation-level uint)
                (heart-rate-level uint)
                (temperature-reading uint)
                (blood-pressure-reading uint)
                (glucose-reading uint))
  (begin
    (asserts! (verify-device-operator-certification tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (verify-patient-location-exists patient-location-id) (err ERR-RECORD-NOT-FOUND))
    (asserts! (validate-timestamp-within-bounds vitals-collection-timestamp) (err ERR-INVALID-DATA-FORMAT))
    (asserts! (validate-patient-vitals-parameters 
               ph-level-value oxygen-saturation-level heart-rate-level 
               temperature-reading blood-pressure-reading glucose-reading) 
              (err ERR-INVALID-DATA-FORMAT))
    
    (let ((measurement-key { patient-identifier: patient-location-id, vitals-collection-timestamp: vitals-collection-timestamp }))
      (asserts! (is-none (map-get? patient-vitals-measurement-records measurement-key))
                (err ERR-DUPLICATE-RECORD))
      
      (map-set patient-vitals-measurement-records
               measurement-key
               {
                 blood-acidity-ph-level: ph-level-value,
                 blood-oxygen-saturation-percentage: oxygen-saturation-level,
                 heart-rate-beats-per-minute: heart-rate-level,
                 body-temperature-fahrenheit: temperature-reading,
                 blood-pressure-systolic-mmhg: blood-pressure-reading,
                 blood-glucose-level-mgdl: glucose-reading,
                 vitals-verification-status: false,
                 verified-by-physician: none
               })
      (ok true)
    )
  )
)

;; Patient vitals measurement verification and quality assurance
(define-public (verify-submitted-vitals-measurement (patient-location-id uint) (vitals-collection-timestamp uint))
  (begin
    (asserts! (verify-administrative-access-rights tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (verify-patient-location-exists patient-location-id) (err ERR-RECORD-NOT-FOUND))
    (asserts! (validate-timestamp-within-bounds vitals-collection-timestamp) (err ERR-INVALID-DATA-FORMAT))
    
    (let ((measurement-key { patient-identifier: patient-location-id, vitals-collection-timestamp: vitals-collection-timestamp }))
      (let ((existing-measurement (map-get? patient-vitals-measurement-records measurement-key)))
        (asserts! (is-some existing-measurement) (err ERR-RECORD-NOT-FOUND))
        
        (let ((measurement-data (unwrap! existing-measurement (err ERR-RECORD-NOT-FOUND))))
          (asserts! (not (get vitals-verification-status measurement-data)) (err ERR-ALREADY-VERIFIED))
          
          (map-set patient-vitals-measurement-records
                   measurement-key
                   (merge measurement-data
                          {
                            vitals-verification-status: true,
                            verified-by-physician: (some tx-sender)
                          }))
          (ok true)
        )
      )
    )
  )
)

(define-public (revoke-vitals-verification-status (patient-location-id uint) (vitals-collection-timestamp uint))
  (begin
    (asserts! (check-contract-owner-status tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (verify-patient-location-exists patient-location-id) (err ERR-RECORD-NOT-FOUND))
    (asserts! (validate-timestamp-within-bounds vitals-collection-timestamp) (err ERR-INVALID-DATA-FORMAT))
    
    (let ((measurement-key { patient-identifier: patient-location-id, vitals-collection-timestamp: vitals-collection-timestamp }))
      (let ((existing-measurement (map-get? patient-vitals-measurement-records measurement-key)))
        (asserts! (is-some existing-measurement) (err ERR-RECORD-NOT-FOUND))
        
        (let ((measurement-data (unwrap! existing-measurement (err ERR-RECORD-NOT-FOUND))))
          (asserts! (get vitals-verification-status measurement-data) (err ERR-RECORD-NOT-FOUND))
          
          (map-set patient-vitals-measurement-records
                   measurement-key
                   (merge measurement-data
                          {
                            vitals-verification-status: false,
                            verified-by-physician: none
                          }))
          (ok true)
        )
      )
    )
  )
)

;; Data retrieval and query functions for transparency
(define-read-only (get-patient-vitals-measurement-data (patient-location-id uint) (vitals-collection-timestamp uint))
  (map-get? patient-vitals-measurement-records { patient-identifier: patient-location-id, vitals-collection-timestamp: vitals-collection-timestamp })
)

(define-read-only (get-patient-location-details (location-identifier uint))
  (map-get? patient-monitoring-location-registry location-identifier)
)

(define-read-only (get-facility-registration-details (facility-identifier uint))
  (map-get? medical-facility-registry facility-identifier)
)

(define-read-only (get-platform-supervisor-list)
  (var-get authorized-platform-supervisors)
)

(define-read-only (get-contract-owner-address)
  (var-get contract-owner-address)
)

;; Medical safety assessment and regulatory compliance
(define-read-only (evaluate-patient-health-compliance (patient-location-id uint) (vitals-collection-timestamp uint))
  (let ((measurement-data (get-patient-vitals-measurement-data patient-location-id vitals-collection-timestamp)))
    (if (is-some measurement-data)
      (let ((vitals-parameters (unwrap-panic measurement-data)))
        (and 
          (get vitals-verification-status vitals-parameters)
          (>= (get blood-acidity-ph-level vitals-parameters) safe-ph-level-minimum)
          (<= (get blood-acidity-ph-level vitals-parameters) safe-ph-level-maximum)
          (>= (get blood-oxygen-saturation-percentage vitals-parameters) minimum-oxygen-saturation-required)
          (<= (get heart-rate-beats-per-minute vitals-parameters) maximum-heart-rate-safe-level)
          (<= (get body-temperature-fahrenheit vitals-parameters) maximum-temperature-safe-level)
        )
      )
      false
    )
  )
)

(define-read-only (generate-patient-health-compliance-report (patient-location-id uint) (vitals-collection-timestamp uint))
  (let ((measurement-data (get-patient-vitals-measurement-data patient-location-id vitals-collection-timestamp)))
    (if (is-some measurement-data)
      (let ((vitals-parameters (unwrap-panic measurement-data)))
        (ok {
          ph-level-meets-safety-standards: (and (>= (get blood-acidity-ph-level vitals-parameters) safe-ph-level-minimum) 
                                               (<= (get blood-acidity-ph-level vitals-parameters) safe-ph-level-maximum)),
          oxygen-saturation-meets-requirements: (>= (get blood-oxygen-saturation-percentage vitals-parameters) minimum-oxygen-saturation-required),
          heart-rate-within-acceptable-limits: (<= (get heart-rate-beats-per-minute vitals-parameters) maximum-heart-rate-safe-level),
          temperature-within-safe-parameters: (<= (get body-temperature-fahrenheit vitals-parameters) maximum-temperature-safe-level),
          vitals-officially-verified: (get vitals-verification-status vitals-parameters),
          overall-patient-health-assessment: (evaluate-patient-health-compliance patient-location-id vitals-collection-timestamp)
        })
      )
      (err ERR-RECORD-NOT-FOUND)
    )
  )
)

;; Platform analytics and comprehensive reporting
(define-read-only (get-platform-operational-statistics)
  (ok {
    total-active-patient-locations: (- (var-get next-patient-location-id) u1),
    total-registered-facilities: (- (var-get next-facility-registration-id) u1),
    current-platform-supervisor-count: (len (var-get authorized-platform-supervisors)),
    platform-contract-owner: (var-get contract-owner-address)
  })
)

;; Contract ownership transfer and governance management
(define-public (transfer-contract-ownership (new-owner-address principal))
  (begin
    (asserts! (check-contract-owner-status tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (not (is-eq new-owner-address (var-get contract-owner-address))) (err ERR-INVALID-PARAMETERS))
    
    (var-set contract-owner-address new-owner-address)
    (ok true)
  )
)

(define-public (renounce-ownership-to-supervisors)
  (begin
    (asserts! (check-contract-owner-status tx-sender) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (> (len (var-get authorized-platform-supervisors)) u0) (err ERR-INVALID-PARAMETERS))
    
    (var-set contract-owner-address (unwrap! (element-at (var-get authorized-platform-supervisors) u0) 
                                           (err ERR-RECORD-NOT-FOUND)))
    (ok true)
  )
)