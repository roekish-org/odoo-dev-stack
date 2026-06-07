from odoo.tests.common import TransactionCase


class TestSampleAddonExample(TransactionCase):
    # EXAMPLE TEST — delete together with the example model. Real modules
    # should keep at least one meaningful test.
    def test_create_example(self):
        record = self.env["sample.addon.example"].create({"name": "demo"})
        self.assertTrue(record.active)
        self.assertEqual(record.name, "demo")
