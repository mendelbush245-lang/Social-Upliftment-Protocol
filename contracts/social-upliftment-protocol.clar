(define-data-var admin principal tx-sender)

(define-data-var project-count uint u0)

(define-data-var min-donation uint u1)

(define-data-var impact-scale uint u100)

(define-map projects
  { id: uint }
  { creator: principal,
    title: (string-ascii 64),
    description: (string-utf8 256),
    created-height: uint,
    created-time: uint,
    total-donations: uint,
    donor-count: uint,
    impact-score: uint,
    active: bool })

(define-map donations
  { id: uint, donor: principal }
  { amount: uint,
    last-donation-height: uint })

(define-constant err-unauthorized (err u100))
(define-constant err-project-not-found (err u101))
(define-constant err-project-inactive (err u102))
(define-constant err-min-donation (err u103))
(define-constant err-no-donation (err u104))

(define-read-only (get-admin)
  (ok (var-get admin)))

(define-public (set-admin (new-admin principal))
  (if (is-eq tx-sender (var-get admin))
      (begin
        (var-set admin new-admin)
        (ok true))
      err-unauthorized))

(define-public (set-min-donation (amount uint))
  (if (is-eq tx-sender (var-get admin))
      (begin
        (var-set min-donation amount)
        (ok true))
      err-unauthorized))

(define-public (set-impact-scale (scale uint))
  (if (is-eq tx-sender (var-get admin))
      (begin
        (var-set impact-scale scale)
        (ok true))
      err-unauthorized))

(define-read-only (get-params)
  (ok { min-donation: (var-get min-donation),
        impact-scale: (var-get impact-scale) }))

(define-read-only (get-project-count)
  (ok (var-get project-count)))

(define-read-only (get-current-height)
  (ok stacks-block-height))

(define-read-only (get-current-time)
  (ok (default-to u0 (get-stacks-block-info? time stacks-block-height))))

(define-private (fetch-project (project-id uint))
  (match (map-get? projects { id: project-id }) project
    (ok project)
    err-project-not-found))

(define-read-only (get-project (project-id uint))
  (fetch-project project-id))

(define-read-only (get-donation (project-id uint) (donor principal))
  (match (map-get? donations { id: project-id, donor: donor }) entry
    (ok entry)
    err-no-donation))

(define-private (is-active-project (project-id uint))
  (match (map-get? projects { id: project-id }) project
    (ok (get active project))
    err-project-not-found))

(define-public (create-project (title (string-ascii 64)) (description (string-utf8 256)))
  (let
    ((next-id (+ (var-get project-count) u1))
     (h stacks-block-height)
     (t (default-to u0 (get-stacks-block-info? time stacks-block-height))))
    (begin
      (map-insert projects
        { id: next-id }
        { creator: tx-sender,
          title: title,
          description: description,
          created-height: h,
          created-time: t,
          total-donations: u0,
          donor-count: u0,
          impact-score: u0,
          active: true })
      (var-set project-count next-id)
      (ok next-id))))

(define-public (deactivate-project (project-id uint))
  (match (map-get? projects { id: project-id }) project
    (if (is-eq tx-sender (get creator project))
        (begin
          (map-set projects
            { id: project-id }
            { creator: (get creator project),
              title: (get title project),
              description: (get description project),
              created-height: (get created-height project),
              created-time: (get created-time project),
              total-donations: (get total-donations project),
              donor-count: (get donor-count project),
              impact-score: (get impact-score project),
              active: false })
          (ok true))
        err-unauthorized)
    err-project-not-found))

(define-private (compute-impact (total uint) (donors uint))
  (if (> donors u0)
      (/ (* total (var-get impact-scale)) donors)
      u0))

(define-public (donate (project-id uint) (amount uint))
  (if (>= amount (var-get min-donation))
      (match (map-get? projects { id: project-id }) project
        (if (get active project)
            (let
              ((existing (map-get? donations { id: project-id, donor: tx-sender }))
               (weight (get-voting-weight tx-sender))
               (new-amount (+ amount u0)))
              (let
                ((old-total (get total-donations project))
                 (old-donors (get donor-count project))
                 (new-total (+ old-total new-amount))
                 (new-donors (if (is-some existing) old-donors (+ old-donors u1)))
                 (impact (compute-impact new-total new-donors)))
                (begin
                  (match existing prev
                    (begin
                      (map-set donations
                        { id: project-id, donor: tx-sender }
                        { amount: (+ (get amount prev) new-amount),
                          last-donation-height: stacks-block-height }))
                    (begin
                      (map-insert donations
                        { id: project-id, donor: tx-sender }
                        { amount: new-amount,
                          last-donation-height: stacks-block-height })))
                  (map-set projects
                    { id: project-id }
                    { creator: (get creator project),
                      title: (get title project),
                      description: (get description project),
                      created-height: (get created-height project),
                      created-time: (get created-time project),
                      total-donations: new-total,
                      donor-count: new-donors,
                      impact-score: impact,
                      active: (get active project) })
                  (ok new-total))))
            err-project-inactive)
        err-project-not-found)
      err-min-donation))

(define-read-only (get-project-impact (project-id uint))
  (match (map-get? projects { id: project-id }) project
    (ok (get impact-score project))
    err-project-not-found))

(define-read-only (get-project-donors (project-id uint))
  (match (map-get? projects { id: project-id }) project
    (ok (get donor-count project))
    err-project-not-found))

(define-read-only (get-project-total-donations (project-id uint))
  (match (map-get? projects { id: project-id }) project
    (ok (get total-donations project))
    err-project-not-found))

(define-read-only (has-donated (project-id uint) (donor principal))
  (match (map-get? donations { id: project-id, donor: donor }) entry
    (ok true)
    (ok false)))

(define-read-only (get-donor-amount (project-id uint) (donor principal))
  (match (map-get? donations { id: project-id, donor: donor }) entry
    (ok (get amount entry))
    err-no-donation))

(define-private (get-voting-weight (account principal))
  u1)

(define-read-only (is-admin (who principal))
  (ok (is-eq who (var-get admin))))

(define-read-only (is-project-active (project-id uint))
  (match (map-get? projects { id: project-id }) project
    (ok (get active project))
    err-project-not-found))

(define-read-only (get-project-creator (project-id uint))
  (match (map-get? projects { id: project-id }) project
    (ok (get creator project))
    err-project-not-found))

(define-read-only (get-config)
  (ok { admin: (var-get admin),
        project-count: (var-get project-count),
        min-donation: (var-get min-donation),
        impact-scale: (var-get impact-scale) }))
