;; Property Inspection Services Platform
;; Manages inspection scheduling, report generation, and defect tracking

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSPECTION-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-COMPLETED (err u102))
(define-constant ERR-INVALID-STATUS (err u103))

;; Data variables
(define-data-var inspection-counter uint u0)

;; Data maps
(define-map inspections
    uint
    {
        property-address: (string-ascii 200),
        inspector: principal,
        scheduled-date: uint,
        status: (string-ascii 20),
        completed-date: (optional uint),
        defect-count: uint,
        report-hash: (optional (string-ascii 64))
    }
)

(define-map defects
    {inspection-id: uint, defect-id: uint}
    {
        description: (string-ascii 500),
        severity: (string-ascii 20),
        location: (string-ascii 200),
        photo-hash: (optional (string-ascii 64))
    }
)

(define-map inspection-defect-counter uint uint)

;; Public functions
(define-public (schedule-inspection (property-address (string-ascii 200)) (inspector principal) (scheduled-date uint))
    (let
        (
            (inspection-id (+ (var-get inspection-counter) u1))
        )
        (map-set inspections inspection-id {
            property-address: property-address,
            inspector: inspector,
            scheduled-date: scheduled-date,
            status: "scheduled",
            completed-date: none,
            defect-count: u0,
            report-hash: none
        })
        (var-set inspection-counter inspection-id)
        (map-set inspection-defect-counter inspection-id u0)
        (ok inspection-id)
    )
)

(define-public (add-defect (inspection-id uint) (description (string-ascii 500)) (severity (string-ascii 20)) (location (string-ascii 200)) (photo-hash (optional (string-ascii 64))))
    (let
        (
            (inspection (unwrap! (map-get? inspections inspection-id) ERR-INSPECTION-NOT-FOUND))
            (defect-counter (default-to u0 (map-get? inspection-defect-counter inspection-id)))
            (new-defect-id (+ defect-counter u1))
        )
        (asserts! (is-eq tx-sender (get inspector inspection)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status inspection) "in-progress") ERR-INVALID-STATUS)
        
        (map-set defects {inspection-id: inspection-id, defect-id: new-defect-id} {
            description: description,
            severity: severity,
            location: location,
            photo-hash: photo-hash
        })
        
        (map-set inspection-defect-counter inspection-id new-defect-id)
        (map-set inspections inspection-id (merge inspection {defect-count: new-defect-id}))
        (ok new-defect-id)
    )
)

(define-public (start-inspection (inspection-id uint))
    (let
        (
            (inspection (unwrap! (map-get? inspections inspection-id) ERR-INSPECTION-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get inspector inspection)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status inspection) "scheduled") ERR-INVALID-STATUS)
        
        (map-set inspections inspection-id (merge inspection {status: "in-progress"}))
        (ok true)
    )
)

(define-public (complete-inspection (inspection-id uint) (report-hash (string-ascii 64)))
    (let
        (
            (inspection (unwrap! (map-get? inspections inspection-id) ERR-INSPECTION-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get inspector inspection)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status inspection) "in-progress") ERR-INVALID-STATUS)
        
        (map-set inspections inspection-id (merge inspection {
            status: "completed",
            completed-date: (some stacks-block-height),
            report-hash: (some report-hash)
        }))
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-inspection (inspection-id uint))
    (map-get? inspections inspection-id)
)

(define-read-only (get-defect (inspection-id uint) (defect-id uint))
    (map-get? defects {inspection-id: inspection-id, defect-id: defect-id})
)

(define-read-only (get-inspection-count)
    (var-get inspection-counter)
)


;; title: inspection-platform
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

