;; Tourism Experience Management & Analytics Contract
;; This blockchain-based platform enables tourism businesses to manage visitor experiences,
;; track real-time analytics, monitor capacity, process ratings, manage loyalty programs,
;; and generate comprehensive business intelligence reports for data-driven decision making.

;; Error codes for operation validation and access control
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-DESTINATION-DATA (err u101))
(define-constant ERR-INVALID-VISITOR-DATA (err u102))
(define-constant ERR-RATING-OUT-OF-RANGE (err u103))
(define-constant ERR-DUPLICATE-ENTRY (err u104))
(define-constant ERR-NOT-FOUND (err u105))
(define-constant ERR-INVALID-NUMBER (err u106))
(define-constant ERR-CAPACITY-EXCEEDED (err u107))

;; Platform configuration constants
(define-constant contract-owner tx-sender)
(define-constant max-destinations u100)
(define-constant max-entry-fee u1000000)
(define-constant max-visit-duration u86400)
(define-constant loyalty-points-high-rating u10)
(define-constant loyalty-points-base-rating u5)
(define-constant blocks-per-day u144)
(define-constant min-rating-threshold u3)

;; Global platform state variables
(define-data-var total-visitors uint u0)
(define-data-var total-destinations uint u0)
(define-data-var platform-revenue uint u0)
(define-data-var active-destinations (list 100 uint) (list))
(define-data-var next-destination-id uint u1)
(define-data-var next-visit-id uint u1)

;; Core destination data storage with operational metrics
(define-map destinations
  { destination-id: uint }
  {
    name: (string-ascii 100),
    category: (string-ascii 50),
    location: (string-ascii 100),
    entry-fee: uint,
    max-capacity: uint,
    current-occupancy: uint,
    total-visits: uint,
    revenue: uint,
    avg-rating: uint,
    rating-count: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Visitor profile tracking with spending and preference analytics
(define-map visitor-profiles
  { visitor-address: principal }
  {
    visit-count: uint,
    total-spent: uint,
    preferred-categories: (list 5 (string-ascii 50)),
    last-visit: uint,
    loyalty-points: uint,
    is-verified: bool
  }
)

;; Individual visit records with experience details
(define-map visit-records
  { visit-id: uint }
  {
    visitor: principal,
    destination-id: uint,
    check-in-time: uint,
    duration: uint,
    amount-paid: uint,
    rating: uint,
    review: (optional (string-ascii 500))
  }
)

;; Daily analytics aggregation per destination
(define-map daily-analytics
  { date: uint, destination-id: uint }
  {
    visitor-count: uint,
    daily-revenue: uint,
    avg-duration: uint,
    avg-rating: uint
  }
)

;; Monthly business intelligence reports
(define-map monthly-reports
  { year: uint, month: uint, destination-id: uint }
  {
    monthly-visitors: uint,
    monthly-revenue: uint,
    monthly-avg-rating: uint,
    peak-day: uint
  }
)

;; Validates string length for destination names and addresses
(define-private (validate-long-text (text (string-ascii 100)))
  (and (> (len text) u0) (<= (len text) u100))
)

;; Validates string length for category classifications
(define-private (validate-category (category (string-ascii 50)))
  (and (> (len category) u0) (<= (len category) u50))
)

;; Validates review text length
(define-private (validate-review (review (string-ascii 500)))
  (and (> (len review) u0) (<= (len review) u500))
)

;; Returns current blockchain height for timestamps
(define-private (get-block-height)
  burn-block-height
)

;; Computes average with zero-division protection
(define-private (safe-average (sum uint) (count uint))
  (if (is-eq count u0)
    u0
    (/ sum count)
  )
)

;; Converts block height to day number for date-based queries
(define-private (block-to-day (height uint))
  (/ height blocks-per-day)
)

;; Registers destination in active tracking list
(define-private (register-active-destination (destination-id uint))
  (let ((current-list (var-get active-destinations)))
    (match (as-max-len? (append current-list destination-id) u100)
      updated-list (begin (var-set active-destinations updated-list) true)
      false
    )
  )
)

;; Deactivates a destination using fold operation
(define-private (deactivate-single-destination (destination-id uint) (status bool))
  (begin
    (match (map-get? destinations { destination-id: destination-id })
      destination-data
      (map-set destinations
        { destination-id: destination-id }
        (merge destination-data { is-active: false })
      )
      false
    )
    status
  )
)

;; Reactivates a destination using fold operation
(define-private (reactivate-single-destination (destination-id uint) (status bool))
  (begin
    (match (map-get? destinations { destination-id: destination-id })
      destination-data
      (map-set destinations
        { destination-id: destination-id }
        (merge destination-data { is-active: true })
      )
      false
    )
    status
  )
)

;; Creates a new tourism destination with full validation (owner only)
(define-public (create-destination 
  (name (string-ascii 100))
  (category (string-ascii 50))
  (location (string-ascii 100))
  (entry-fee uint)
  (max-capacity uint))
  (let ((destination-id (var-get next-destination-id)))
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-long-text name) ERR-INVALID-DESTINATION-DATA)
    (asserts! (validate-category category) ERR-INVALID-DESTINATION-DATA)
    (asserts! (validate-long-text location) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> max-capacity u0) ERR-INVALID-NUMBER)
    (asserts! (<= entry-fee max-entry-fee) ERR-INVALID-NUMBER)
    (map-set destinations
      { destination-id: destination-id }
      {
        name: name,
        category: category,
        location: location,
        entry-fee: entry-fee,
        max-capacity: max-capacity,
        current-occupancy: u0,
        total-visits: u0,
        revenue: u0,
        avg-rating: u0,
        rating-count: u0,
        is-active: true,
        created-at: (get-block-height)
      }
    )
    (var-set next-destination-id (+ destination-id u1))
    (var-set total-destinations (+ (var-get total-destinations) u1))
    (register-active-destination destination-id)
    (ok destination-id)
  )
)

;; Records visitor experience with ratings and updates analytics
(define-public (record-visit 
  (destination-id uint)
  (duration uint)
  (rating uint)
  (review (optional (string-ascii 500))))
  (let (
    (visit-id (var-get next-visit-id))
    (current-block (get-block-height))
    (current-day (block-to-day current-block))
    (destination (unwrap! (map-get? destinations { destination-id: destination-id }) ERR-INVALID-DESTINATION-DATA))
    (visitor (default-to 
      { visit-count: u0, total-spent: u0, preferred-categories: (list), last-visit: u0, loyalty-points: u0, is-verified: false }
      (map-get? visitor-profiles { visitor-address: tx-sender })
    ))
    (payment (get entry-fee destination))
  )
    (asserts! (get is-active destination) ERR-INVALID-DESTINATION-DATA)
    (asserts! (<= rating u5) ERR-RATING-OUT-OF-RANGE)
    (asserts! (> rating u0) ERR-RATING-OUT-OF-RANGE)
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (<= duration max-visit-duration) ERR-INVALID-NUMBER)
    (asserts! (< (get current-occupancy destination) (get max-capacity destination)) ERR-CAPACITY-EXCEEDED)
    (asserts! (match review
      content (validate-review content)
      true
    ) ERR-INVALID-DESTINATION-DATA)
    (map-set visit-records
      { visit-id: visit-id }
      {
        visitor: tx-sender,
        destination-id: destination-id,
        check-in-time: current-block,
        duration: duration,
        amount-paid: payment,
        rating: rating,
        review: review
      }
    )
    (map-set destinations
      { destination-id: destination-id }
      (merge destination {
        current-occupancy: (+ (get current-occupancy destination) u1),
        total-visits: (+ (get total-visits destination) u1),
        revenue: (+ (get revenue destination) payment),
        avg-rating: (safe-average 
          (+ (* (get avg-rating destination) (get rating-count destination)) rating)
          (+ (get rating-count destination) u1)
        ),
        rating-count: (+ (get rating-count destination) u1)
      })
    )
    (map-set visitor-profiles
      { visitor-address: tx-sender }
      (merge visitor {
        visit-count: (+ (get visit-count visitor) u1),
        total-spent: (+ (get total-spent visitor) payment),
        last-visit: current-block,
        loyalty-points: (+ (get loyalty-points visitor) 
          (if (> rating min-rating-threshold) loyalty-points-high-rating loyalty-points-base-rating))
      })
    )
    (let ((daily-data (default-to 
      { visitor-count: u0, daily-revenue: u0, avg-duration: u0, avg-rating: u0 }
      (map-get? daily-analytics { date: current-day, destination-id: destination-id })
    )))
      (map-set daily-analytics
        { date: current-day, destination-id: destination-id }
        {
          visitor-count: (+ (get visitor-count daily-data) u1),
          daily-revenue: (+ (get daily-revenue daily-data) payment),
          avg-duration: (safe-average 
            (+ (* (get avg-duration daily-data) (get visitor-count daily-data)) duration)
            (+ (get visitor-count daily-data) u1)
          ),
          avg-rating: (safe-average 
            (+ (* (get avg-rating daily-data) (get visitor-count daily-data)) rating)
            (+ (get visitor-count daily-data) u1)
          )
        }
      )
    )
    (var-set next-visit-id (+ visit-id u1))
    (var-set total-visitors (+ (var-get total-visitors) u1))
    (var-set platform-revenue (+ (var-get platform-revenue) payment))
    (ok visit-id)
  )
)

;; Processes visitor checkout and decrements occupancy
(define-public (checkout-visitor (destination-id uint))
  (let ((destination (unwrap! (map-get? destinations { destination-id: destination-id }) ERR-INVALID-DESTINATION-DATA)))
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> (get current-occupancy destination) u0) ERR-NOT-FOUND)
    (map-set destinations
      { destination-id: destination-id }
      (merge destination {
        current-occupancy: (- (get current-occupancy destination) u1)
      })
    )
    (ok true)
  )
)

;; Toggles destination operational status (owner only)
(define-public (set-destination-status (destination-id uint) (status bool))
  (let ((destination (unwrap! (map-get? destinations { destination-id: destination-id }) ERR-INVALID-DESTINATION-DATA)))
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (map-set destinations
      { destination-id: destination-id }
      (merge destination { is-active: status })
    )
    (ok true)
  )
)

;; Verifies visitor account (owner only)
(define-public (verify-visitor (visitor-address principal))
  (let ((visitor (unwrap! (map-get? visitor-profiles { visitor-address: visitor-address }) ERR-INVALID-VISITOR-DATA)))
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (is-eq visitor-address contract-owner)) ERR-INVALID-VISITOR-DATA)
    (map-set visitor-profiles
      { visitor-address: visitor-address }
      (merge visitor { is-verified: true })
    )
    (ok true)
  )
)

;; Emergency shutdown of all destinations (owner only)
(define-public (shutdown-all-destinations)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (fold deactivate-single-destination (var-get active-destinations) true)
    (ok true)
  )
)

;; Emergency reactivation of all destinations (owner only)
(define-public (reactivate-all-destinations)
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (fold reactivate-single-destination (var-get active-destinations) true)
    (ok true)
  )
)

;; Retrieves complete destination information
(define-read-only (get-destination (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (ok (map-get? destinations { destination-id: destination-id }))
  )
)

;; Retrieves visitor profile data
(define-read-only (get-visitor-profile (visitor-address principal))
  (map-get? visitor-profiles { visitor-address: visitor-address })
)

;; Retrieves specific visit record
(define-read-only (get-visit-record (visit-id uint))
  (begin
    (asserts! (> visit-id u0) ERR-NOT-FOUND)
    (ok (map-get? visit-records { visit-id: visit-id }))
  )
)

;; Retrieves daily performance metrics
(define-read-only (get-daily-metrics (date uint) (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> date u0) ERR-INVALID-NUMBER)
    (ok (map-get? daily-analytics { date: date, destination-id: destination-id }))
  )
)

;; Retrieves monthly business report
(define-read-only (get-monthly-report (year uint) (month uint) (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (asserts! (> year u2020) ERR-INVALID-NUMBER)
    (asserts! (and (> month u0) (<= month u12)) ERR-INVALID-NUMBER)
    (ok (map-get? monthly-reports { year: year, month: month, destination-id: destination-id }))
  )
)

;; Returns platform-wide statistics
(define-read-only (get-platform-stats)
  {
    total-visitors: (var-get total-visitors),
    total-destinations: (var-get total-destinations),
    platform-revenue: (var-get platform-revenue),
    next-visit-id: (var-get next-visit-id),
    next-destination-id: (var-get next-destination-id)
  }
)

;; Calculates destination occupancy percentage
(define-read-only (get-occupancy-rate (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destinations { destination-id: destination-id })
      destination (ok (/ (* (get current-occupancy destination) u100) (get max-capacity destination)))
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Determines visitor loyalty tier based on points
(define-read-only (get-loyalty-tier (visitor-address principal))
  (match (map-get? visitor-profiles { visitor-address: visitor-address })
    visitor 
    (let ((points (get loyalty-points visitor)))
      (ok (if (>= points u100)
        "platinum"
        (if (>= points u50)
          "gold"
          (if (>= points u20)
            "silver"
            "bronze"
          )
        )
      ))
    )
    ERR-INVALID-VISITOR-DATA
  )
)

;; Computes weighted popularity score for destination
(define-read-only (get-popularity-score (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destinations { destination-id: destination-id })
      destination 
      (let (
        (visits-weight (* (get total-visits destination) u3))
        (rating-weight (* (get avg-rating destination) u2))
        (revenue-weight (/ (get revenue destination) u1000))
      )
        (ok (+ visits-weight rating-weight revenue-weight))
      )
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Returns total visit count for destination
(define-read-only (get-visit-count (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destinations { destination-id: destination-id })
      destination (ok (get total-visits destination))
      ERR-INVALID-DESTINATION-DATA
    )
  )
)

;; Generates comprehensive business intelligence report
(define-read-only (get-business-report (destination-id uint))
  (begin
    (asserts! (> destination-id u0) ERR-INVALID-DESTINATION-DATA)
    (match (map-get? destinations { destination-id: destination-id })
      destination
      (ok {
        destination-data: destination,
        occupancy-rate: (unwrap-panic (get-occupancy-rate destination-id)),
        popularity-score: (unwrap-panic (get-popularity-score destination-id)),
        avg-revenue-per-visit: (if (> (get total-visits destination) u0)
          (/ (get revenue destination) (get total-visits destination))
          u0
        )
      })
      ERR-INVALID-DESTINATION-DATA
    )
  )
)