;; IAQ Telemetry Contract
;; Monitors and records indoor air quality metrics including CO2, PM2.5, temperature, and humidity
;; Includes calibration verification and data validation mechanisms

(define-read-only (get-block-height)
  stacks-block-height
)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-data (err u101))
(define-constant err-sensor-not-found (err u102))
(define-constant err-calibration-expired (err u103))
(define-constant err-unauthorized (err u104))

;; Thresholds for healthy IAQ
(define-constant max-co2 u1000)         ;; ppm
(define-constant max-pm25 u12)          ;; micrograms per cubic meter
(define-constant min-temp u68)          ;; Fahrenheit
(define-constant max-temp u74)          ;; Fahrenheit
(define-constant min-humidity u30)      ;; percentage
(define-constant max-humidity u60)      ;; percentage

;; Calibration validity period (blocks)
(define-constant calibration-period u1440) ;; ~10 days

;; Data Variables
(define-data-var total-readings uint u0)
(define-data-var total-sensors uint u0)
(define-data-var compliance-hours uint u0)

;; Data Maps
(define-map sensor-registry
  { sensor-id: uint }
  {
    location: (string-ascii 50),
    active: bool,
    last-calibration: uint,
    calibration-authority: principal,
    installation-block: uint
  }
)

(define-map iaq-readings
  { reading-id: uint }
  {
    sensor-id: uint,
    timestamp: uint,
    co2-level: uint,
    pm25-level: uint,
    temperature: uint,
    humidity: uint,
    is-compliant: bool,
    recorded-by: principal
  }
)

(define-map sensor-statistics
  { sensor-id: uint }
  {
    total-readings: uint,
    compliant-readings: uint,
    last-reading-time: uint,
    avg-co2: uint,
    avg-pm25: uint,
    avg-temp: uint,
    avg-humidity: uint
  }
)

(define-map authorized-operators
  { operator: principal }
  { authorized: bool }
)

;; Authorization Functions
(define-public (authorize-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-operators { operator: operator } { authorized: true }))
  )
)

(define-public (revoke-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-operators { operator: operator } { authorized: false }))
  )
)

(define-read-only (is-authorized (operator principal))
  (default-to false (get authorized (map-get? authorized-operators { operator: operator })))
)

;; Sensor Management
(define-public (register-sensor (sensor-id uint) (location (string-ascii 50)) (calibration-authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? sensor-registry { sensor-id: sensor-id })) err-invalid-data)
    (map-set sensor-registry
      { sensor-id: sensor-id }
      {
        location: location,
        active: true,
        last-calibration: stacks-block-height,
        calibration-authority: calibration-authority,
        installation-block: stacks-block-height
      }
    )
    (var-set total-sensors (+ (var-get total-sensors) u1))
    (ok sensor-id)
  )
)

(define-public (update-calibration (sensor-id uint))
  (let (
    (sensor (unwrap! (map-get? sensor-registry { sensor-id: sensor-id }) err-sensor-not-found))
  )
    (asserts! (is-eq tx-sender (get calibration-authority sensor)) err-unauthorized)
    (map-set sensor-registry
      { sensor-id: sensor-id }
      (merge sensor { last-calibration: stacks-block-height })
    )
    (ok true)
  )
)

(define-public (deactivate-sensor (sensor-id uint))
  (let (
    (sensor (unwrap! (map-get? sensor-registry { sensor-id: sensor-id }) err-sensor-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set sensor-registry
      { sensor-id: sensor-id }
      (merge sensor { active: false })
    )
    (ok true)
  )
)

;; Calibration Check
(define-read-only (is-calibration-valid (sensor-id uint))
  (match (map-get? sensor-registry { sensor-id: sensor-id })
    sensor
      (let ((blocks-since-calibration (- stacks-block-height (get last-calibration sensor))))
        (<= blocks-since-calibration calibration-period)
      )
    false
  )
)

;; Data Recording
(define-private (check-compliance (co2 uint) (pm25 uint) (temp uint) (humidity uint))
  (and
    (<= co2 max-co2)
    (<= pm25 max-pm25)
    (>= temp min-temp)
    (<= temp max-temp)
    (>= humidity min-humidity)
    (<= humidity max-humidity)
  )
)

(define-public (record-reading 
  (sensor-id uint)
  (co2-level uint)
  (pm25-level uint)
  (temperature uint)
  (humidity uint)
)
  (let (
    (sensor (unwrap! (map-get? sensor-registry { sensor-id: sensor-id }) err-sensor-not-found))
    (reading-id (var-get total-readings))
    (is-compliant (check-compliance co2-level pm25-level temperature humidity))
    (current-stats (default-to
      { total-readings: u0, compliant-readings: u0, last-reading-time: u0, avg-co2: u0, avg-pm25: u0, avg-temp: u0, avg-humidity: u0 }
      (map-get? sensor-statistics { sensor-id: sensor-id })
    ))
  )
    (asserts! (get active sensor) err-invalid-data)
    (asserts! (or (is-eq tx-sender contract-owner) (is-authorized tx-sender)) err-unauthorized)
    (asserts! (is-calibration-valid sensor-id) err-calibration-expired)
    
    ;; Record the reading
    (map-set iaq-readings
      { reading-id: reading-id }
      {
        sensor-id: sensor-id,
        timestamp: stacks-block-height,
        co2-level: co2-level,
        pm25-level: pm25-level,
        temperature: temperature,
        humidity: humidity,
        is-compliant: is-compliant,
        recorded-by: tx-sender
      }
    )
    
    ;; Update statistics
    (let (
      (new-total (+ (get total-readings current-stats) u1))
      (new-compliant (if is-compliant (+ (get compliant-readings current-stats) u1) (get compliant-readings current-stats)))
    )
      (map-set sensor-statistics
        { sensor-id: sensor-id }
        {
          total-readings: new-total,
          compliant-readings: new-compliant,
          last-reading-time: stacks-block-height,
          avg-co2: (/ (+ (* (get avg-co2 current-stats) (get total-readings current-stats)) co2-level) new-total),
          avg-pm25: (/ (+ (* (get avg-pm25 current-stats) (get total-readings current-stats)) pm25-level) new-total),
          avg-temp: (/ (+ (* (get avg-temp current-stats) (get total-readings current-stats)) temperature) new-total),
          avg-humidity: (/ (+ (* (get avg-humidity current-stats) (get total-readings current-stats)) humidity) new-total)
        }
      )
    )
    
    (var-set total-readings (+ reading-id u1))
    (if is-compliant (var-set compliance-hours (+ (var-get compliance-hours) u1)) true)
    (ok reading-id)
  )
)

;; Read-only Functions
(define-read-only (get-sensor-info (sensor-id uint))
  (ok (map-get? sensor-registry { sensor-id: sensor-id }))
)

(define-read-only (get-reading (reading-id uint))
  (ok (map-get? iaq-readings { reading-id: reading-id }))
)

(define-read-only (get-sensor-stats (sensor-id uint))
  (ok (map-get? sensor-statistics { sensor-id: sensor-id }))
)

(define-read-only (get-compliance-rate (sensor-id uint))
  (match (map-get? sensor-statistics { sensor-id: sensor-id })
    stats
      (if (> (get total-readings stats) u0)
        (ok (/ (* (get compliant-readings stats) u100) (get total-readings stats)))
        (ok u0)
      )
    (ok u0)
  )
)

(define-read-only (get-total-readings)
  (ok (var-get total-readings))
)

(define-read-only (get-total-sensors)
  (ok (var-get total-sensors))
)

(define-read-only (get-compliance-hours)
  (ok (var-get compliance-hours))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: iaq-telemetry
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

