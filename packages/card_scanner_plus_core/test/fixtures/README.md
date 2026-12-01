# Recorded OCR samples

Each JSON file holds the text a recognizer returned for a few camera frames of
one card. `test/fixtures_test.dart` loops every recording through
`CardTextParser`, `CardScanAggregator` and `RequiredFieldsPolicy` and checks
which fields lock.

**Every sample is synthetic.** The numbers are public test numbers or made-up
Luhn-valid numbers, and the names are placeholders. Never commit a real card
number, name or expiry date here, nor anywhere else in the repository or its
history.

## Format

```jsonc
{
  "description": "What the sample covers",
  "source": "synthetic",             // or "device", once anonymized
  "validation": "strict",            // or "lenient"
  "frames": [
    {
      "timestampMs": 0,
      "lines": [
        // box: [left, top, width, height], normalized 0–1, upright image
        { "text": "4242 4242 4242 4242", "box": [0.07, 0.52, 0.8, 0.085], "confidence": 0.95 }
      ]
    }
  ],
  "expected": {
    "number": "4242424242424242",    // null when no number should lock
    "brand": "visa",                 // CardBrand.id
    "layout": "row",                 // row | column | grid
    "expiry": "08/29",               // MM/YY, or null
    "holderName": "JANE DOE"         // or null
  }
}
```

`frames` is the `OcrFrame.toJson` shape, so frames captured with the example
app's debug scanner (milestone 6) can be dropped in.

## Adding a device recording

1. Capture the frames with the debug scanner.
2. **Anonymize before saving:** replace the number with a made-up Luhn-valid
   number of the same length and grouping, the name with a placeholder, and
   shift the expiry date. Keep the boxes, line splits and misreads, because
   they are what the sample tests.
3. Set `"source": "device"` and describe the device and lighting in
   `description`.
