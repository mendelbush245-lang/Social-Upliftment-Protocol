# Social Upliftment Protocol 🌍

On-chain registry and donation layer for community and social upliftment projects.

## Contract overview 🔍

The core contract is `social-upliftment-protocol.clar` and provides:

- Registration of social upliftment projects
- Recording on-chain donations per project and donor
- Simple impact scoring based on total donations and donor count
- Admin-configurable minimum donation and impact scale

## Data model 🧱

### Globals

- `admin: principal`
- `project-count: uint`
- `min-donation: uint`
- `impact-scale: uint`

### Maps

- `projects`:
  - key: `{ id: uint }`
  - value: `{ creator, title, description, created-height, created-time, total-donations, donor-count, impact-score, active }`
- `donations`:
  - key: `{ id: uint, donor: principal }`
  - value: `{ amount: uint, last-donation-height: uint }`

## Key functions 🚀

### Admin

- `set-admin (new-admin)`
- `set-min-donation (amount)`
- `set-impact-scale (scale)`
- `get-params()`

### Projects

- `create-project (title description)` → returns `project-id`
- `deactivate-project (project-id)`
- `get-project (project-id)`
- `get-project-impact (project-id)`
- `get-project-donors (project-id)`
- `get-project-total-donations (project-id)`
- `is-project-active (project-id)`
- `get-project-creator (project-id)`

### Donations

- `donate (project-id amount)`
- `get-donation (project-id donor)`
- `has-donated (project-id donor)`
- `get-donor-amount (project-id donor)`

### Utility

- `get-admin()`
- `is-admin (who)`
- `get-project-count()`
- `get-current-height()`
- `get-current-time()`
- `get-config()`

## Running checks ✅

From the project root:

```bash path=null start=null
clarinet check
```

## Using Clarinet console 🧪

Start the console:

```bash path=null start=null
clarinet console
```

Example session:

```clarity path=null start=null
(contract-call? .social-upliftment-protocol create-project "Youth Training" u"Upskilling youth in tech.")

(define-constant pid u1)

(contract-call? .social-upliftment-protocol donate pid u100)
(contract-call? .social-upliftment-protocol get-project-impact pid)
```

## Deployment 🌐

1. Build and test locally with Clarinet.
2. Deploy the contract to your target Stacks network.
3. Connect your dApp or UI to this contract to list projects and track donations and impact.
