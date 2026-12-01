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
    func `a file with no words is refused`() {
        #expect(throws: Transcript.Heard.Error.self) { try Self.heard("{}") }
    }
}
