from odoo import fields, models


class SampleAddonExample(models.Model):
    # EXAMPLE MODEL — replace or delete this together with its view, access
    # rule and test once you start building the real module.
    _name = "sample.addon.example"
    _description = "Sample Addon Example"

    name = fields.Char(required=True)
    active = fields.Boolean(default=True)
    note = fields.Text()
