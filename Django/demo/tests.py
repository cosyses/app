from django.test import TestCase

from .models import Note


class IndexTest(TestCase):
    def test_shows_notes(self):
        Note.objects.create(text="First <note>")
        response = self.client.get("/")
        self.assertContains(response, "First &lt;note&gt;")

    def test_adds_a_note(self):
        response = self.client.post("/", {"text": "New note"})
        self.assertRedirects(response, "/")
        self.assertEqual(Note.objects.get().text, "New note")

    def test_refuses_an_empty_note(self):
        response = self.client.post("/", {"text": ""})
        self.assertEqual(response.status_code, 200)
        self.assertFalse(Note.objects.exists())
