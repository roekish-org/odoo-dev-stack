# Sample Addon

A minimal, installable Odoo 18 module shipped with the dev stack. It proves the
stack loads modules from `./addons`, and shows the expected shape of a custom
module (model + view/menu + access rule + test).

## Use it as a template

```bash
cp -r addons/sample_addon addons/my_module   # then rename files & symbols
```

## Install / upgrade (dev)

```bash
# install
docker compose run --rm odoo odoo -d odoo -i sample_addon --stop-after-init
# upgrade after code changes
docker compose run --rm odoo odoo -d odoo -u sample_addon --stop-after-init
make restart
```

## Tests

```bash
docker compose run --rm odoo odoo -d test_db -i sample_addon \
    --test-enable --test-tags /sample_addon --stop-after-init
```

---
Author: Roekish · License: LGPL-3 (see `__manifest__.py`).
