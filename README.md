<div align="center">

<img src="payment_ecartpay/static/description/logo.png" alt="Ecart Pay" width="180" />

# Payment Provider: Ecart Pay for Odoo

Charge with **Latin America's leading payment gateway** directly from your Odoo website, eCommerce
and Point of Sale online payments.

[![Odoo](https://img.shields.io/badge/Odoo-19.0-714B67?logo=odoo&logoColor=white)](https://www.odoo.com/documentation/19.0/)
[![License](https://img.shields.io/badge/License-LGPL--3.0-blue.svg)](./LICENSE)
[![Ecart Pay](https://img.shields.io/badge/Ecart%20Pay-Payment%20Gateway-1f6bff)](https://ecartpay.com/)
[![Docs](https://img.shields.io/badge/API%20Docs-docs.ecartpay.com-08436a)](https://docs.ecartpay.com/)

</div>

---

## Overview

`payment_ecartpay` adds [Ecart Pay](https://ecartpay.com/) as a payment provider to Odoo 19. It uses
a **hosted redirect checkout** on the Ecart Pay side, with a **signed HMAC-SHA256 webhook** to
notify Odoo about the outcome of the payment.

The module talks to the **Ecart Pay Odoo facade** (`/api/odoo/*`) instead of the internal Orders
API. That way the module stays decoupled: order construction, transformation, logging and error
handling live on the Ecart Pay backend, so new flows (transparent checkout, tokenization, recurring,
wallets) can be enabled without touching your Odoo instance.

## Table of contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Local demo with Docker](#local-demo-with-docker)
- [Configuration](#configuration)
- [How it works](#how-it-works)
- [Webhook signature](#webhook-signature)
- [Development](#development)
- [Roadmap](#roadmap)
- [Related modules](#related-modules)
- [Contributing](#contributing)
- [Support](#support)
- [License](#license)

## Features

- **Hosted redirect checkout** for Website, eCommerce and POS online payments — cards, transfers,
  cash and wallets supported out of the box.
- **Signed webhooks (HMAC-SHA256)** with automatic verification against a per-provider secret.
- **Automatic setup** — the webhook secret and the accounting payment method line are provisioned
  when you save the provider. No manual work on the Ecart Pay side.
- **Detailed line items** — products, shipping and discounts are forwarded as separate lines so
  Ecart Pay orders match exactly the Odoo sale order or POS ticket.
- **Test & production modes** — switch with one click. Cached tokens are invalidated automatically
  whenever you rotate keys or change the mode.
- **Ready for the future** — the Ecart Pay Odoo facade already exposes the surface for transparent
  checkout, payment intents, tokenization, recurring and wallets (Apple Pay, Google Pay). Upgrade
  without changing the module.

## Requirements

- **Odoo 19** Community or Enterprise.
- An **Ecart Pay account** with API keys (`Dev Tools → Credentials`, both **test** and
  **production**).
- The Odoo instance must be **reachable from the internet** so it can receive webhooks (during
  development you can use [`ngrok`](https://ngrok.com/) or similar).

## Installation

### From source (recommended)

1. Clone this repository next to your Odoo addons and register it in the `addons_path` (this is
   how OCA repositories are usually installed):

   ```bash
   cd /path/to/odoo
   git clone -b 19.0 https://github.com/envia-ep/odoo-ecartpay.git
   ```

   Then add `/path/to/odoo/odoo-ecartpay` to your `addons_path` (in `odoo.conf` or on the CLI).

   Alternatively, copy only the module folder into your existing custom addons directory:

   ```bash
   cp -r odoo-ecartpay/payment_ecartpay /path/to/odoo/custom-addons/
   ```

2. Restart Odoo (or use `--dev=reload` while developing).

3. In Odoo, go to **Apps**, click **Update Apps List**, search for _Ecart Pay_ and install
   **Payment Provider: Ecart Pay**.

### From the Odoo Apps Store

The module will also be available on the Odoo Apps Store. Once published, you can install it
directly from **Apps → Update Apps List → Ecart Pay**.

## Local demo with Docker

The repository ships a `docker-compose.yml` that spins up **Odoo 19 Community + PostgreSQL 16**
with the module already mounted, so anyone (typically the commercial team) can try the flow end
to end against the Ecart Pay sandbox.

### Prerequisites

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (or Docker Engine + Compose).
- A pair of **sandbox** API keys from your Ecart Pay account (`Dev Tools → Credentials`).

### First run

```bash
git clone -b 19.0 https://github.com/envia-ep/odoo-ecartpay.git
cd odoo-ecartpay
cp .env.example .env      # tweak passwords/ports if you want
docker compose up -d
```

Open <http://localhost:8069>. On the "Create a database" screen use:

- **Master password**: `admin` (or the one you set in `docker/odoo.conf`).
- **Database name**: e.g. `demo`.
- **Country**: your target country (México is a good default).
- **Load demonstration data**: ✅ checked (recommended for the sales team demo).

Once logged in as admin:

1. Go to **Apps → Update Apps List → search "Ecart Pay" → Install**.
2. Open the provider under **Accounting → Configuration → Payment Providers → Ecart Pay**.
3. Paste your **sandbox** public and private keys, keep the state on **Test Mode** and hit
   _Save_. The webhook secret and the accounting payment method line are provisioned
   automatically.
4. Publish the provider so it shows up on the storefront.

The module already points to `https://sandbox.ecartpay.com/api` while the provider is in
_Test Mode_, so no extra env var is needed.

### Sharing the demo with the sales team

For a public URL you can deploy the exact same stack to any Docker-friendly host (Fly.io,
Railway, DigitalOcean, GCP Cloud Run, AWS ECS, etc.). Just make sure to:

- Set `list_db = False` in `docker/odoo.conf` before exposing publicly.
- Change `admin_passwd` in `docker/odoo.conf` (or override it via environment).
- Serve behind HTTPS (any of the mentioned providers gives you TLS out of the box). Ecart Pay
  requires an HTTPS URL for webhooks in production.

### Useful commands

```bash
docker compose logs -f odoo    # tail Odoo logs
docker compose exec odoo bash  # shell inside the container
docker compose down            # stop the stack (keeps data)
docker compose down -v         # ⚠ stop and wipe the database + filestore
```

## Configuration

1. **Get your API keys** — in your Ecart Pay account go to **Dev Tools → Credentials** and copy the
   test and production keys.

2. **Configure the provider** — in Odoo go to
   **Accounting → Configuration → Payment Providers → Ecart Pay** (or the equivalent path in
   Website / Sales) and fill in:

   | Field                | Description                                                    |
   |----------------------|----------------------------------------------------------------|
   | Public Key           | `ecartpay_public_key` (test/production depending on the mode). |
   | Private Key         | `ecartpay_private_key` (test/production depending on the mode). |
   | State                | `test` or `enabled` (production).                              |
   | Webhook Secret       | **Auto-provisioned** when you save the provider (read-only).   |
   | Payment Method Line  | **Auto-created** on the provider journal (read-only).          |

3. **Publish the provider** so it shows up on the eCommerce checkout.

4. **Test the flow** with the Ecart Pay test keys before switching to production.

> Switching between test and production automatically invalidates cached tokens and refreshes the
> webhook secret — no manual cleanup required.

## How it works

1. On checkout, `_get_specific_rendering_values` creates an order on the Ecart Pay Odoo facade
   (`POST /api/odoo/orders`) with the amount, customer data, `reference`, detailed items,
   shipping, discounts and the callback `urls`.
2. Odoo stores the returned order `id` as `provider_reference` and redirects the customer to the
   hosted `pay_link`.
3. The customer completes the payment on the Ecart Pay branded page.
4. Ecart Pay redirects the customer back to `/payment/ecartpay/return`, which fetches the order
   status as a fallback (`GET /api/odoo/orders/{id}`) and forwards them to the Odoo status page.
5. Ecart Pay POSTs a signed webhook to `/payment/ecartpay/webhook` with the confirmation event
   (`{"event": "orders.confirmation", "data": {"id": ..., "status": "paid"}}`). Odoo verifies the
   signature and updates the matching `payment.transaction`.

## Webhook signature

The webhook is authenticated with HMAC-SHA256 of the string
`{x-pay-timestamp}.{x-pay-webhook-id}.{data}` (compact JSON of the event `data`) using the
webhook secret. The signature travels in the `x-pay-signature` header (`SHA256=<hex>`).

See [`docs.ecartpay.com/docs/webhook-authentication`](https://docs.ecartpay.com/docs/webhook-authentication).

## Development

### Repository layout

```
odoo-ecartpay/                       # Repository root
├── README.md
├── LICENSE
├── .gitignore
└── payment_ecartpay/                # Odoo module (this is what Odoo installs)
    ├── __init__.py
    ├── __manifest__.py
    ├── const.py                    # Status mapping, endpoints
    ├── controllers/
    │   └── main.py                 # /payment/ecartpay/{webhook,return}
    ├── data/
    │   └── payment_provider_data.xml
    ├── models/
    │   ├── payment_provider.py     # Auth token + webhook secret provisioning
    │   └── payment_transaction.py  # Order creation + refunds
    ├── static/
    │   ├── description/            # Icon and Odoo Apps Store description
    │   └── src/img/ecartpay.png
    ├── tests/                      # Unit tests
    └── views/
        ├── payment_ecartpay_templates.xml
        └── payment_provider_views.xml
```

### Running tests

```bash
odoo-bin -d <db> -i payment_ecartpay --test-enable --stop-after-init
```

### Building an installable ZIP

To produce a clean, Odoo-installable ZIP of the module (matches the layout expected by
_Apps → Import Module_), run:

```bash
./scripts/build-zip.sh
```

The output is written to `dist/payment_ecartpay-<version>.zip`, where `<version>` is read from
the manifest. The build excludes `__pycache__`, `*.pyc`, `.DS_Store`, `.git/` and the repo-level
docs. To ship without the `tests/` folder use:

```bash
INCLUDE_TESTS=0 ./scripts/build-zip.sh
```

## Roadmap

- [ ] Transparent checkout (in-page card form).
- [ ] Payment intents.
- [ ] Card tokenization and saved payment methods.
- [ ] Recurring / subscription payments.
- [ ] Wallets (Apple Pay, Google Pay).

All of the above are already exposed by the Ecart Pay Odoo facade — the module just needs to
render the new payment forms.

## Related modules

- **[pos_ecartpay](https://github.com/envia-ep)** — charge Odoo POS orders directly on an Ecart Pay
  physical terminal.

## Contributing

Pull requests are welcome! For non-trivial changes, please open an issue first to discuss the
proposal. Make sure your changes:

- Follow the Odoo 19 module conventions (`__manifest__`, `_logger`, `payment.provider`, …).
- Do not introduce hard dependencies on Ecart Pay internal APIs — always go through the
  `/api/odoo/*` facade.
- Include or update the automated tests under `tests/`.

## Support

- Documentation: [`docs.ecartpay.com`](https://docs.ecartpay.com/)
- Website: [`ecartpay.com`](https://ecartpay.com/)
- Support: [`support@ecartpay.com`](mailto:support@ecartpay.com)
- Issues: [github.com/envia-ep/odoo-ecartpay/issues](https://github.com/envia-ep/odoo-ecartpay/issues)

## License

Distributed under the **LGPL-3.0** license. See [`LICENSE`](./LICENSE) for the full text.

---

<sub>Ecart Pay is a registered trademark of Envia. Odoo is a trademark of Odoo S.A. This project
is not officially affiliated with Odoo S.A.</sub>
