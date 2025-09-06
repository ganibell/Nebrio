;; Nebrio Smart Contract
;; A contract for planning, managing, and executing space missions on Stacks

;; Constants
(define-constant commander tx-sender)
(define-constant err-commander-only (err u400))
(define-constant err-mission-not-found (err u401))
(define-constant err-access-restricted (err u402))
(define-constant err-mission-exists (err u403))
(define-constant err-mission-executed (err u404))
(define-constant err-invalid-launch-window (err u405))
(define-constant err-mission-not-launched (err u406))

;; Data Variables
(define-data-var mission-log uint u0)
(define-data-var station-locked bool false)

;; Data Maps
(define-map flight-manifest 
  uint 
  {
    mission-planner: principal,
    destination: (string-ascii 100),
    mission-brief: (string-ascii 500),
    launch-block: uint,
    fuel-cost: uint,
    executed: bool,
    pilot: (optional principal),
    planned-at: uint
  }
)

(define-map astronaut-logs principal uint)

;; Private Functions
(define-private (is-commander)
  (is-eq tx-sender commander)
)

(define-private (is-mission-planner (mission-id uint))
  (match (map-get? flight-manifest mission-id)
    mission-data (is-eq tx-sender (get mission-planner mission-data))
    false
  )
)

(define-private (increment-mission-log)
  (let ((current-log (var-get mission-log)))
    (var-set mission-log (+ current-log u1))
    (+ current-log u1)
  )
)

(define-private (update-astronaut-logs (crew-member principal))
  (let ((current-logs (default-to u0 (map-get? astronaut-logs crew-member))))
    (map-set astronaut-logs crew-member (+ current-logs u1))
  )
)

;; Public Functions

;; Plan a new mission
(define-public (plan-mission (destination (string-ascii 100)) (mission-brief (string-ascii 500)) (launch-block uint) (fuel-cost uint))
  (let (
    (mission-id (increment-mission-log))
    (current-block stacks-block-height)
  )
    (asserts! (not (var-get station-locked)) (err u666))
    (asserts! (> launch-block current-block) err-invalid-launch-window)
    (asserts! (> fuel-cost u0) (err u407))
    
    (map-set flight-manifest mission-id
      {
        mission-planner: tx-sender,
        destination: destination,
        mission-brief: mission-brief,
        launch-block: launch-block,
        fuel-cost: fuel-cost,
        executed: false,
        pilot: none,
        planned-at: current-block
      }
    )
    
    (update-astronaut-logs tx-sender)
    (ok mission-id)
  )
)

;; Execute mission when launch window opens
(define-public (execute-mission (mission-id uint))
  (let (
    (mission-data (unwrap! (map-get? flight-manifest mission-id) err-mission-not-found))
    (current-block stacks-block-height)
  )
    (asserts! (not (var-get station-locked)) (err u666))
    (asserts! (not (get executed mission-data)) err-mission-executed)
    (asserts! (>= current-block (get launch-block mission-data)) err-mission-not-launched)
    
    (map-set flight-manifest mission-id
      (merge mission-data
        {
          executed: true,
          pilot: (some tx-sender)
        }
      )
    )
    
    ;; Transfer fuel reward to the pilot
    (try! (stx-transfer? (get fuel-cost mission-data) (get mission-planner mission-data) tx-sender))
    
    (ok true)
  )
)

;; Revise mission details (only by planner, before execution)
(define-public (revise-mission (mission-id uint) (new-destination (string-ascii 100)) (new-brief (string-ascii 500)))
  (let (
    (mission-data (unwrap! (map-get? flight-manifest mission-id) err-mission-not-found))
  )
    (asserts! (not (var-get station-locked)) (err u666))
    (asserts! (is-mission-planner mission-id) err-access-restricted)
    (asserts! (not (get executed mission-data)) err-mission-executed)
    
    (map-set flight-manifest mission-id
      (merge mission-data
        {
          destination: new-destination,
          mission-brief: new-brief
        }
      )
    )
    
    (ok true)
  )
)

;; Abort mission (only by planner, before execution)
(define-public (abort-mission (mission-id uint))
  (let (
    (mission-data (unwrap! (map-get? flight-manifest mission-id) err-mission-not-found))
  )
    (asserts! (not (var-get station-locked)) (err u666))
    (asserts! (is-mission-planner mission-id) err-access-restricted)
    (asserts! (not (get executed mission-data)) err-mission-executed)
    
    (map-delete flight-manifest mission-id)
    (ok true)
  )
)

;; Lock station (commander only)
(define-public (lock-station)
  (begin
    (asserts! (is-commander) err-commander-only)
    (var-set station-locked true)
    (ok true)
  )
)

;; Unlock station (commander only)
(define-public (unlock-station)
  (begin
    (asserts! (is-commander) err-commander-only)
    (var-set station-locked false)
    (ok true)
  )
)

;; Read-only Functions

;; Get mission details
(define-read-only (get-mission-details (mission-id uint))
  (map-get? flight-manifest mission-id)
)

;; Get current mission log
(define-read-only (get-mission-log)
  (var-get mission-log)
)

;; Get astronaut activity logs
(define-read-only (get-astronaut-logs (crew-member principal))
  (default-to u0 (map-get? astronaut-logs crew-member))
)

;; Check if station is locked
(define-read-only (is-station-locked)
  (var-get station-locked)
)

;; Check if mission is ready for execution
(define-read-only (is-mission-ready (mission-id uint))
  (match (map-get? flight-manifest mission-id)
    mission-data 
    (and 
      (not (get executed mission-data))
      (>= stacks-block-height (get launch-block mission-data))
    )
    false
  )
)

;; Get station commander
(define-read-only (get-commander)
  commander
)

;; Check if user planned the mission
(define-read-only (is-user-planner (mission-id uint) (crew-member principal))
  (match (map-get? flight-manifest mission-id)
    mission-data (is-eq crew-member (get mission-planner mission-data))
    false
  )
)