# transcript-heard

Use this package when a read has been heard by a listener that writes its words to a JSON file with their times, and the words must become a `Transcript` of swift-transcript or be laid out by paragraph. Start from `Transcript.Heard(json:)` with the file's bytes. `written` gives the words of each paragraph as written where the file says so, else as heard; `transcript` gives one `Transcript` of the words as they were heard. The JSON is read with swift-rfc-8259.

## Laws

- A heard file holds its words in `paragraphs`, each with its `words`, or in `words` that each name their `paragraph` by number from 0. A file with neither fails with `.words`, and bytes that are not JSON fail with `.json` and the parser's error.
- A word has a `start` and an `end` in seconds, read exactly as `Rational`, and is left out when either is missing or its span is empty. A word that names a negative paragraph is left out.
- A word's text is its `word`, else its `text`, else its `heard`. `written` uses that text and holds an empty paragraph for each number no word names, up to the last one named; `transcript` holds only words with a `heard` text, in the order of the file.
