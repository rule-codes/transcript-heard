import Testing
import Transcript
import Transcript_Heard

@Suite
struct `Heard Tests` {
    static func heard(_ text: Swift.String) throws -> Transcript.Heard {
        try Transcript.Heard(json: text.utf8.map { Byte($0) })
    }

    @Test
    func `words are read by paragraph, as written where the file says, else as heard, and those without a time are left out`() throws {
        let nested = try Self.heard(#"{"paragraphs": [{"words": [{"word": "One", "heard": "won", "start": 0, "end": 1}, {"word": "lost"}]}, {"words": [{"heard": "two", "start": 1, "end": 2}]}]}"#)
        #expect(nested.written.map { $0.map(\.text) } == [["One"], ["two"]])
        #expect(nested.transcript.words.map(\.text) == ["won", "two"])
        let flat = try Self.heard(#"{"words": [{"text": "three", "paragraph": 1, "start": 0, "end": 1}]}"#)
        #expect(flat.written.map { $0.map(\.text) } == [[], ["three"]])
    }

    @Test
    func `a transcript written as a heard file is read back as it was`() throws {
        let transcript = Transcript([Transcript.Word("won", over: 0..<1), Transcript.Word("two", over: 1.25..<2.5)])
        let back = try Transcript.Heard(json: Transcript.Heard(transcript).json)
        #expect(back.transcript == transcript)
    }

    @Test
    func `a file with no words is refused`() {
        #expect(throws: Transcript.Heard.Error.self) { try Self.heard("{}") }
    }

    @Test
    func `a text that is not JSON is refused with the reader's error`() {
        #expect {
            try Self.heard("words")
        } throws: { error in
            guard case .json = error as? Transcript.Heard.Error else { return false }
            return true
        }
    }

    @Test
    func `a word whose time is empty or runs backwards is left out`() throws {
        let heard = try Self.heard(
            #"{"words": [{"heard": "a", "paragraph": 0, "start": 1, "end": 1}, {"heard": "b", "paragraph": 0, "start": 2, "end": 1}, {"heard": "d", "paragraph": 0, "start": 1, "end": 2}]}"#
        )
        #expect(heard.transcript.words.map(\.text) == ["d"])
    }

    @Test
    func `a paragraph without words keeps its place, and a word without text is left out`() throws {
        let heard = try Self.heard(#"{"paragraphs": [{}, {"words": [{"start": 0, "end": 1}, {"text": "two", "start": 1, "end": 2}]}]}"#)
        #expect(heard.written.map { $0.map(\.text) } == [[], ["two"]])
    }

    @Test
    func `words of a flat file are gathered by the paragraph they name, in any order`() throws {
        let heard = try Self.heard(
            #"{"words": [{"text": "c", "paragraph": 2, "start": 2, "end": 3}, {"text": "a", "paragraph": 0, "start": 0, "end": 1}, {"text": "d", "paragraph": 2, "start": 3, "end": 4}, {"text": "lost", "paragraph": -1, "start": 4, "end": 5}]}"#
        )
        #expect(heard.written.map { $0.map(\.text) } == [["a"], [], ["c", "d"]])
    }

    @Test
    func `a paragraph number past a million paragraphs is refused, not filled up to`() throws {
        #expect(throws: Transcript.Heard.Error.paragraph(1_048_576)) {
            try Self.heard(#"{"words": [{"text": "a", "paragraph": 1048576, "start": 0, "end": 1}]}"#)
        }
        #expect(throws: Transcript.Heard.Error.paragraph(9_007_199_254_740_991)) {
            try Self.heard(#"{"words": [{"text": "a", "paragraph": 9007199254740991, "start": 0, "end": 1}]}"#)
        }
        #expect(try Self.heard(#"{"words": [{"text": "a", "paragraph": 1048575, "start": 0, "end": 1}]}"#).written.count == 1_048_576)
    }

    @Test
    func `a heard file states each word with what it holds`() throws {
        let text = #"{"paragraphs":[{"words":[{"word":"One","text":"one","heard":"won","start":0.0,"end":1.25}]},{"words":[{"heard":"two","start":1.25,"end":2.0}]}]}"#
        #expect(String(decoding: try Self.heard(text).json.map(\.bitPattern), as: UTF8.self) == text)
    }
}
