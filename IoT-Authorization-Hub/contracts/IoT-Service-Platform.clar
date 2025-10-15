;; IoT Device Registry and Data Smart Contract
;; A blockchain platform for IoT device management, data monetization, access control,
;; device networks, and maintenance scheduling with reputation tracking

(define-constant contract-owner tx-sender)

;; Error code definitions
(define-constant ERR-UNAUTHORIZED-ACCESS (err u1001))
(define-constant ERR-DEVICE-NOT-FOUND (err u1002))
(define-constant ERR-DEVICE-ALREADY-EXISTS (err u1003))
(define-constant ERR-INVALID-PARAMETERS (err u1004))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1005))
(define-constant ERR-DEVICE-OFFLINE (err u1006))
(define-constant ERR-ACCESS-DENIED (err u1007))
(define-constant ERR-DATA-NOT-FOUND (err u1008))
(define-constant ERR-INVALID-TIMESTAMP (err u1009))
(define-constant ERR-MAINTENANCE-MODE (err u1010))
(define-constant ERR-SUBSCRIPTION-EXPIRED (err u1011))
(define-constant ERR-UNSUPPORTED-TYPE (err u1012))
(define-constant ERR-STRING-TOO-LONG (err u1013))
(define-constant ERR-INVALID-ADDRESS (err u1014))
(define-constant ERR-INVALID-HASH-FORMAT (err u1015))

;; Device status constants
(define-constant status-active u1)
(define-constant status-inactive u2)
(define-constant status-under-maintenance u3)
(define-constant status-offline u4)

;; Device category constants
(define-constant category-sensor u1)
(define-constant category-actuator u2)
(define-constant category-gateway u3)
(define-constant category-hybrid u4)

;; Permission level constants
(define-constant access-level-read u1)
(define-constant access-level-write u2)
(define-constant access-level-admin u3)

;; Validation constraint constants
(define-constant max-metadata-chars u500)
(define-constant max-firmware-chars u20)
(define-constant max-description-chars u300)
(define-constant max-data-type-chars u50)
(define-constant max-maintenance-type-chars u100)
(define-constant max-notes-chars u300)
(define-constant max-name-chars u100)
(define-constant max-location-chars u100)
(define-constant max-price-amount u1000000000)
(define-constant hash-size-bytes u32)
(define-constant max-sensor-reading 2147483647)
(define-constant min-sensor-reading -2147483648)

;; Device registry storage
(define-map devices
  { device-identifier: (string-ascii 64) }
  {
    owner: principal,
    category: uint,
    status: uint,
    location: (string-ascii 100),
    metadata: (string-ascii 500),
    last-active-height: uint,
    firmware: (string-ascii 20),
    data-access-price: uint,
    control-access-price: uint,
    reputation: uint,
    accumulated-earnings: uint
  }
)

;; Device data records storage
(define-map device-data-records
  { device-identifier: (string-ascii 64), recorded-at-height: uint }
  {
    content-hash: (buff 32),
    data-category: (string-ascii 50),
    reading: (optional int),
    payload-bytes: uint,
    verification-signature: (buff 32)
  }
)

;; Access permissions storage
(define-map access-permissions
  { device-identifier: (string-ascii 64), authorized-user: principal }
  {
    permission-level: uint,
    valid-until-height: uint,
    granted-by-user: principal,
    total-accesses: uint
  }
)

;; Device networks storage
(define-map device-networks
  { network-identifier: (string-ascii 64) }
  {
    administrator: principal,
    network-name: (string-ascii 100),
    network-description: (string-ascii 300),
    total-members: uint,
    publicly-accessible: bool,
    join-fee: uint
  }
)

;; Network memberships storage
(define-map network-members
  { network-identifier: (string-ascii 64), device-identifier: (string-ascii 64) }
  {
    joined-at-height: uint,
    role: uint,
    points: uint
  }
)

;; Subscription records storage
(define-map active-subscriptions
  { subscriber: principal, device-identifier: (string-ascii 64) }
  {
    subscription-type: uint,
    activated-height: uint,
    expires-height: uint,
    paid-amount: uint,
    usage-count: uint
  }
)

;; Maintenance records storage
(define-map maintenance-records
  { device-identifier: (string-ascii 64), record-id: uint }
  {
    scheduled-by-user: principal,
    start-height: uint,
    completed-height: (optional uint),
    work-type: (string-ascii 100),
    work-notes: (string-ascii 300),
    total-cost: uint
  }
)

;; Platform state variables
(define-data-var device-count uint u0)
(define-data-var network-count uint u0)
(define-data-var fee-percentage-basis-points uint u250)
(define-data-var maintenance-record-counter uint u0)
(define-data-var system-paused bool false)

;; Validate string length is within bounds
(define-private (valid-string-length (text (string-ascii 500)) (max-chars uint))
  (and (> (len text) u0) (<= (len text) max-chars))
)

;; Validate buffer has expected length
(define-private (valid-buffer-size (buffer-data (buff 32)) (expected-size uint))
  (is-eq (len buffer-data) expected-size)
)

;; Validate price is within acceptable range
(define-private (valid-price-amount (price uint))
  (<= price max-price-amount)
)

;; Validate principal address is legitimate
(define-private (valid-principal-address (user principal))
  (not (is-eq user 'SP000000000000000000002Q6VF78))
)

;; Validate metadata content
(define-private (valid-metadata-content (metadata (string-ascii 500)))
  (valid-string-length metadata max-metadata-chars)
)

;; Validate firmware version string
(define-private (valid-firmware-string (firmware (string-ascii 20)))
  (valid-string-length firmware max-firmware-chars)
)

;; Validate description text
(define-private (valid-description-text (description (string-ascii 300)))
  (valid-string-length description max-description-chars)
)

;; Validate data type specification
(define-private (valid-data-type-string (data-type (string-ascii 50)))
  (valid-string-length data-type max-data-type-chars)
)

;; Validate maintenance type string
(define-private (valid-maintenance-type-string (work-type (string-ascii 100)))
  (valid-string-length work-type max-maintenance-type-chars)
)

;; Validate notes content
(define-private (valid-notes-content (notes (string-ascii 300)))
  (valid-string-length notes max-notes-chars)
)

;; Validate name field
(define-private (valid-name-string (name (string-ascii 100)))
  (valid-string-length name max-name-chars)
)

;; Validate location data
(define-private (valid-location-string (location (string-ascii 100)))
  (valid-string-length location max-location-chars)
)

;; Validate hash buffer integrity
(define-private (valid-hash-buffer (hash-data (buff 32)))
  (valid-buffer-size hash-data hash-size-bytes)
)

;; Validate sensor reading value
(define-private (valid-sensor-value (reading (optional int)))
  (match reading
    value (and (>= value min-sensor-reading) (<= value max-sensor-reading))
    true
  )
)

;; Check if user is contract administrator
(define-private (user-is-admin (user principal))
  (is-eq user contract-owner)
)

;; Check if user owns the device
(define-private (user-owns-device (device-id (string-ascii 64)) (user principal))
  (match (map-get? devices { device-identifier: device-id })
    device-record (is-eq (get owner device-record) user)
    false
  )
)

;; Check if device is registered
(define-private (device-is-registered (device-id (string-ascii 64)))
  (is-some (map-get? devices { device-identifier: device-id }))
)

;; Check if device type is supported
(define-private (supported-device-category (category uint))
  (and (>= category category-sensor) (<= category category-hybrid))
)

;; Check if device status is valid
(define-private (valid-device-status (status uint))
  (and (>= status status-active) (<= status status-offline))
)

;; Check if user has required access level
(define-private (user-has-access (device-id (string-ascii 64)) (user principal) (min-level uint))
  (match (map-get? access-permissions { device-identifier: device-id, authorized-user: user })
    permission-record (and 
      (>= (get permission-level permission-record) min-level)
      (> (get valid-until-height permission-record) block-height)
    )
    (user-owns-device device-id user)
  )
)

;; Calculate platform commission fee
(define-private (compute-platform-fee (transaction-amount uint))
  (/ (* transaction-amount (var-get fee-percentage-basis-points)) u10000)
)

;; Update accumulated device earnings
(define-private (increment-device-earnings (device-id (string-ascii 64)) (new-earnings uint))
  (match (map-get? devices { device-identifier: device-id })
    device-record 
    (begin
      (map-set devices 
        { device-identifier: device-id }
        (merge device-record { 
          accumulated-earnings: (+ (get accumulated-earnings device-record) new-earnings)
        })
      )
      true
    )
    false
  )
)

;; Check if user has active subscription
(define-private (subscription-is-valid (user principal) (device-id (string-ascii 64)))
  (match (map-get? active-subscriptions { subscriber: user, device-identifier: device-id })
    subscription-record (> (get expires-height subscription-record) block-height)
    false
  )
)

;; Register a new IoT device
(define-public (register-device 
  (device-id (string-ascii 64))
  (device-category uint)
  (device-location (string-ascii 100))
  (device-metadata (string-ascii 500))
  (device-firmware (string-ascii 20))
  (price-for-data uint)
  (price-for-control uint))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (device-is-registered device-id)) ERR-DEVICE-ALREADY-EXISTS)
    (asserts! (supported-device-category device-category) ERR-UNSUPPORTED-TYPE)
    (asserts! (> (len device-id) u0) ERR-INVALID-PARAMETERS)
    (asserts! (valid-location-string device-location) ERR-STRING-TOO-LONG)
    (asserts! (valid-metadata-content device-metadata) ERR-STRING-TOO-LONG)
    (asserts! (valid-firmware-string device-firmware) ERR-STRING-TOO-LONG)
    (asserts! (valid-price-amount price-for-data) ERR-INVALID-PARAMETERS)
    (asserts! (valid-price-amount price-for-control) ERR-INVALID-PARAMETERS)
    
    (map-set devices
      { device-identifier: device-id }
      {
        owner: tx-sender,
        category: device-category,
        status: status-active,
        location: device-location,
        metadata: device-metadata,
        last-active-height: block-height,
        firmware: device-firmware,
        data-access-price: price-for-data,
        control-access-price: price-for-control,
        reputation: u100,
        accumulated-earnings: u0
      }
    )
    
    (var-set device-count (+ (var-get device-count) u1))
    (ok device-id)
  )
)

;; Update existing device configuration
(define-public (update-device-config
  (device-id (string-ascii 64))
  (updated-location (optional (string-ascii 100)))
  (updated-metadata (optional (string-ascii 500)))
  (updated-firmware (optional (string-ascii 20)))
  (updated-data-price (optional uint))
  (updated-control-price (optional uint)))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (device-is-registered device-id) ERR-DEVICE-NOT-FOUND)
    (asserts! (user-owns-device device-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
    
    (match updated-location 
      location (asserts! (valid-location-string location) ERR-STRING-TOO-LONG)
      true)
    (match updated-metadata 
      metadata (asserts! (valid-metadata-content metadata) ERR-STRING-TOO-LONG)
      true)
    (match updated-firmware 
      firmware (asserts! (valid-firmware-string firmware) ERR-STRING-TOO-LONG)
      true)
    (match updated-data-price 
      price (asserts! (valid-price-amount price) ERR-INVALID-PARAMETERS)
      true)
    (match updated-control-price 
      price (asserts! (valid-price-amount price) ERR-INVALID-PARAMETERS)
      true)
    
    (match (map-get? devices { device-identifier: device-id })
      device-record
      (begin
        (map-set devices
          { device-identifier: device-id }
          (merge device-record {
            location: (default-to (get location device-record) updated-location),
            metadata: (default-to (get metadata device-record) updated-metadata),
            firmware: (default-to (get firmware device-record) updated-firmware),
            data-access-price: (default-to (get data-access-price device-record) updated-data-price),
            control-access-price: (default-to (get control-access-price device-record) updated-control-price),
            last-active-height: block-height
          })
        )
        (ok true)
      )
      ERR-DEVICE-NOT-FOUND
    )
  )
)

;; Change the operational status of a device
(define-public (change-device-status (device-id (string-ascii 64)) (new-status uint))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (device-is-registered device-id) ERR-DEVICE-NOT-FOUND)
    (asserts! (user-owns-device device-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-device-status new-status) ERR-INVALID-PARAMETERS)
    
    (match (map-get? devices { device-identifier: device-id })
      device-record
      (begin
        (map-set devices
          { device-identifier: device-id }
          (merge device-record {
            status: new-status,
            last-active-height: block-height
          })
        )
        (ok true)
      )
      ERR-DEVICE-NOT-FOUND
    )
  )
)

;; Store new data reading from device
(define-public (store-device-data
  (device-id (string-ascii 64))
  (content-hash (buff 32))
  (data-category (string-ascii 50))
  (sensor-reading (optional int))
  (payload-size uint)
  (verification-sig (buff 32)))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (device-is-registered device-id) ERR-DEVICE-NOT-FOUND)
    (asserts! (user-has-access device-id tx-sender access-level-write) ERR-ACCESS-DENIED)
    (asserts! (> payload-size u0) ERR-INVALID-PARAMETERS)
    (asserts! (valid-hash-buffer content-hash) ERR-INVALID-HASH-FORMAT)
    (asserts! (valid-data-type-string data-category) ERR-STRING-TOO-LONG)
    (asserts! (valid-sensor-value sensor-reading) ERR-INVALID-PARAMETERS)
    (asserts! (valid-hash-buffer verification-sig) ERR-INVALID-HASH-FORMAT)
    
    (let ((device-record (unwrap! (map-get? devices { device-identifier: device-id }) ERR-DEVICE-NOT-FOUND)))
      (asserts! (is-eq (get status device-record) status-active) ERR-DEVICE-OFFLINE)
      
      (map-set device-data-records
        { device-identifier: device-id, recorded-at-height: block-height }
        {
          content-hash: content-hash,
          data-category: data-category,
          reading: sensor-reading,
          payload-bytes: payload-size,
          verification-signature: verification-sig
        }
      )
      
      (map-set devices
        { device-identifier: device-id }
        (merge device-record { last-active-height: block-height })
      )
      
      (ok block-height)
    )
  )
)

;; Purchase data access subscription for device
(define-public (purchase-data-access (device-id (string-ascii 64)) (subscription-duration uint))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (device-is-registered device-id) ERR-DEVICE-NOT-FOUND)
    (asserts! (> subscription-duration u0) ERR-INVALID-PARAMETERS)
    
    (match (map-get? devices { device-identifier: device-id })
      device-record
      (let (
        (subscription-cost (* (get data-access-price device-record) subscription-duration))
        (platform-commission (compute-platform-fee subscription-cost))
        (device-owner-payment (- subscription-cost platform-commission))
      )
        (asserts! (>= (stx-get-balance tx-sender) subscription-cost) ERR-INSUFFICIENT-FUNDS)
        
        (try! (stx-transfer? device-owner-payment tx-sender (get owner device-record)))
        (try! (stx-transfer? platform-commission tx-sender contract-owner))
        
        (map-set access-permissions
          { device-identifier: device-id, authorized-user: tx-sender }
          {
            permission-level: access-level-read,
            valid-until-height: (+ block-height subscription-duration),
            granted-by-user: (get owner device-record),
            total-accesses: u0
          }
        )
        
        (increment-device-earnings device-id device-owner-payment)
        (ok true)
      )
      ERR-DEVICE-NOT-FOUND
    )
  )
)

;; Grant access permission to another user
(define-public (authorize-user
  (device-id (string-ascii 64))
  (target-user principal)
  (permission-level uint)
  (access-duration uint))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (device-is-registered device-id) ERR-DEVICE-NOT-FOUND)
    (asserts! (user-owns-device device-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (and (>= permission-level access-level-read) (<= permission-level access-level-admin)) ERR-INVALID-PARAMETERS)
    (asserts! (> access-duration u0) ERR-INVALID-PARAMETERS)
    (asserts! (valid-principal-address target-user) ERR-INVALID-ADDRESS)
    
    (map-set access-permissions
      { device-identifier: device-id, authorized-user: target-user }
      {
        permission-level: permission-level,
        valid-until-height: (+ block-height access-duration),
        granted-by-user: tx-sender,
        total-accesses: u0
      }
    )
    
    (ok true)
  )
)

;; Revoke user access to device
(define-public (revoke-user-access (device-id (string-ascii 64)) (target-user principal))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (device-is-registered device-id) ERR-DEVICE-NOT-FOUND)
    (asserts! (user-owns-device device-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-principal-address target-user) ERR-INVALID-ADDRESS)
    
    (map-delete access-permissions { device-identifier: device-id, authorized-user: target-user })
    (ok true)
  )
)

;; Create a new device network
(define-public (establish-network
  (network-id (string-ascii 64))
  (network-name (string-ascii 100))
  (network-description (string-ascii 300))
  (is-public bool)
  (membership-cost uint))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-none (map-get? device-networks { network-identifier: network-id })) ERR-DEVICE-ALREADY-EXISTS)
    (asserts! (> (len network-id) u0) ERR-INVALID-PARAMETERS)
    (asserts! (valid-name-string network-name) ERR-STRING-TOO-LONG)
    (asserts! (valid-description-text network-description) ERR-STRING-TOO-LONG)
    (asserts! (valid-price-amount membership-cost) ERR-INVALID-PARAMETERS)
    
    (map-set device-networks
      { network-identifier: network-id }
      {
        administrator: tx-sender,
        network-name: network-name,
        network-description: network-description,
        total-members: u0,
        publicly-accessible: is-public,
        join-fee: membership-cost
      }
    )
    
    (var-set network-count (+ (var-get network-count) u1))
    (ok network-id)
  )
)

;; Join device to network
(define-public (add-device-to-network (network-id (string-ascii 64)) (device-id (string-ascii 64)))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (device-is-registered device-id) ERR-DEVICE-NOT-FOUND)
    (asserts! (user-owns-device device-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> (len network-id) u0) ERR-INVALID-PARAMETERS)
    
    (match (map-get? device-networks { network-identifier: network-id })
      network-record
      (begin
        (asserts! (or (get publicly-accessible network-record) (is-eq tx-sender (get administrator network-record))) ERR-ACCESS-DENIED)
        
        (if (> (get join-fee network-record) u0)
          (try! (stx-transfer? (get join-fee network-record) tx-sender (get administrator network-record)))
          true
        )
        
        (map-set network-members
          { network-identifier: network-id, device-identifier: device-id }
          {
            joined-at-height: block-height,
            role: u1,
            points: u0
          }
        )
        
        (map-set device-networks
          { network-identifier: network-id }
          (merge network-record { total-members: (+ (get total-members network-record) u1) })
        )
        
        (ok true)
      )
      ERR-DEVICE-NOT-FOUND
    )
  )
)

;; Schedule maintenance work for device
(define-public (plan-maintenance
  (device-id (string-ascii 64))
  (scheduled-start uint)
  (work-type (string-ascii 100))
  (work-notes (string-ascii 300))
  (estimated-price uint))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (device-is-registered device-id) ERR-DEVICE-NOT-FOUND)
    (asserts! (user-owns-device device-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> scheduled-start block-height) ERR-INVALID-TIMESTAMP)
    (asserts! (valid-maintenance-type-string work-type) ERR-STRING-TOO-LONG)
    (asserts! (valid-notes-content work-notes) ERR-STRING-TOO-LONG)
    (asserts! (valid-price-amount estimated-price) ERR-INVALID-PARAMETERS)
    
    (let ((record-id (+ (var-get maintenance-record-counter) u1)))
      (map-set maintenance-records
        { device-identifier: device-id, record-id: record-id }
        {
          scheduled-by-user: tx-sender,
          start-height: scheduled-start,
          completed-height: none,
          work-type: work-type,
          work-notes: work-notes,
          total-cost: estimated-price
        }
      )
      
      (var-set maintenance-record-counter record-id)
      (ok record-id)
    )
  )
)

;; Mark maintenance work as complete
(define-public (finalize-maintenance
  (device-id (string-ascii 64))
  (record-id uint)
  (actual-cost uint))
  (begin
    (asserts! (not (var-get system-paused)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (device-is-registered device-id) ERR-DEVICE-NOT-FOUND)
    (asserts! (user-owns-device device-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-price-amount actual-cost) ERR-INVALID-PARAMETERS)
    (asserts! (> record-id u0) ERR-INVALID-PARAMETERS)
    
    (match (map-get? maintenance-records { device-identifier: device-id, record-id: record-id })
      maintenance-entry
      (begin
        (asserts! (is-none (get completed-height maintenance-entry)) ERR-INVALID-PARAMETERS)
        
        (map-set maintenance-records
          { device-identifier: device-id, record-id: record-id }
          (merge maintenance-entry {
            completed-height: (some block-height),
            total-cost: actual-cost
          })
        )
        
        (try! (change-device-status device-id status-active))
        (ok true)
      )
      ERR-DATA-NOT-FOUND
    )
  )
)

;; Get device information by ID
(define-read-only (fetch-device-info (device-id (string-ascii 64)))
  (map-get? devices { device-identifier: device-id })
)

;; Get device data record by ID and timestamp
(define-read-only (fetch-device-data (device-id (string-ascii 64)) (recorded-height uint))
  (map-get? device-data-records { device-identifier: device-id, recorded-at-height: recorded-height })
)

;; Get user access information for device
(define-read-only (fetch-access-details (device-id (string-ascii 64)) (user principal))
  (map-get? access-permissions { device-identifier: device-id, authorized-user: user })
)

;; Get network information by ID
(define-read-only (fetch-network-info (network-id (string-ascii 64)))
  (map-get? device-networks { network-identifier: network-id })
)

;; Get maintenance record details
(define-read-only (fetch-maintenance-record (device-id (string-ascii 64)) (record-id uint))
  (map-get? maintenance-records { device-identifier: device-id, record-id: record-id })
)

;; Get current platform statistics
(define-read-only (fetch-platform-statistics)
  {
    total-devices: (var-get device-count),
    total-networks: (var-get network-count),
    fee-rate: (var-get fee-percentage-basis-points),
    paused: (var-get system-paused)
  }
)

;; Toggle system pause state (admin only)
(define-public (toggle-system-pause)
  (begin
    (asserts! (user-is-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (var-set system-paused (not (var-get system-paused)))
    (ok (var-get system-paused))
  )
)

;; Update platform commission rate (admin only)
(define-public (adjust-platform-fee (new-fee uint))
  (begin
    (asserts! (user-is-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-fee u1000) ERR-INVALID-PARAMETERS)
    (var-set fee-percentage-basis-points new-fee)
    (ok new-fee)
  )
)

;; Override device status in emergency (admin only)
(define-public (force-status-change (device-id (string-ascii 64)) (new-status uint))
  (begin
    (asserts! (user-is-admin tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (device-is-registered device-id) ERR-DEVICE-NOT-FOUND)
    (asserts! (valid-device-status new-status) ERR-INVALID-PARAMETERS)
    
    (match (map-get? devices { device-identifier: device-id })
      device-record
      (begin
        (map-set devices
          { device-identifier: device-id }
          (merge device-record {
            status: new-status,
            last-active-height: block-height
          })
        )
        (ok true)
      )
      ERR-DEVICE-NOT-FOUND
    )
  )
)