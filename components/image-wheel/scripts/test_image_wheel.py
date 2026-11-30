import os
import tempfile
import unittest

import image_wheel


class ParseUriList(unittest.TestCase):
    def test_keeps_local_images_and_decodes(self):
        text = "# comment\r\nfile:///home/a/My%20Cat.PNG\r\nfile:///home/a/notes.txt\r\ntrash:///b.png\r\n"
        self.assertEqual(image_wheel.parse_uri_list(text), ["/home/a/My Cat.PNG"])

    def test_empty(self):
        self.assertEqual(image_wheel.parse_uri_list(""), [])


class OutputPath(unittest.TestCase):
    def test_never_overwrites(self):
        with tempfile.TemporaryDirectory() as folder:
            source = os.path.join(folder, "a.png")
            self.assertEqual(image_wheel.output_path(source, "webp"), os.path.join(folder, "a.webp"))
            open(os.path.join(folder, "a.webp"), "w").close()
            self.assertEqual(image_wheel.output_path(source, "webp"), os.path.join(folder, "a-1.webp"))
            open(source, "w").close()
            self.assertEqual(image_wheel.output_path(source, "png"), os.path.join(folder, "a-1.png"))


if __name__ == "__main__":
    unittest.main()
