{
    "name": "Sample Addon",
    "version": "18.0.1.0.0",
    "summary": "Sample custom module — proves the dev stack loads addons from ./addons",
    "description": """
Sample Addon
============

A minimal but **complete and installable** Odoo 18 module. It exists so a fresh
clone of this stack has something to install, and so you can see the expected
shape of a custom module: a model, a view + menu, an access rule and a test.

Copy this directory to start a real module, then replace the EXAMPLE pieces.
""",
    "author": "Roekish",
    "website": "https://github.com/roekish-org/odoo-dev-stack",
    "category": "Tools",
    "license": "LGPL-3",
    "depends": ["base"],
    "data": [
        # Security first — access rules load before the views that use them.
        "security/ir.model.access.csv",
        "views/sample_addon_example_views.xml",
    ],
    # Set to True only for top-level business apps (shown in the Apps menu with
    # their own top-level menu). Leave False for technical/extension modules.
    "application": False,
    "installable": True,
    "auto_install": False,
}
