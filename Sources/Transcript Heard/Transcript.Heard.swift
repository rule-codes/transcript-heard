public import IETF_RFC_8259
import Rational
public import Transcript

extension Transcript {

    /// A read as it was heard: the words of each of its paragraphs with their times, as a heard file holds them,
    /// in `paragraphs` of `words` or in `words` that each name their `paragraph`.
    public struct Heard: Sendable {
        var rows: [(paragraph: Int, names: [Swift.String: Swift.String], start: Rational, end: Rational)] = []
    }
}

extension Transcript.Heard {

    /// The heard file of `bytes`. Words without a time, or whose time is empty, are left out.
    public init(json bytes: [Byte]) throws(Error) {
        let value: IETF.RFC.`8259`.Value
        do throws(IETF.RFC.`8259`.Error) { value = try IETF.RFC.`8259`.Decode.parse(bytes) } catch { throw .json(error) }
        func add(_ word: IETF.RFC.`8259`.Value, _ paragraph: Int?) {
            guard let item = word.object, let place = paragraph ?? item["paragraph"]?.number?.int, place >= 0,
                let start = item["start"]?.number?.double, let end = item["end"]?.number?.double, end > start
            else { return }
            let from: Rational
            let until: Rational
            do throws(Rational.Error) {
                from = try Rational(exactly: start)
                until = try Rational(exactly: end)
            } catch {
                return
            }
            var names: [Swift.String: Swift.String] = [:]
            for name in ["word", "text", "heard"] { names[name] = item[name]?.string }
            rows.append((place, names, from, until))
        }
        if let paragraphs = value.object?["paragraphs"]?.array {
            for (place, paragraph) in paragraphs.enumerated() {
                for word in paragraph.object?["words"]?.array ?? [] { add(word, place) }
            }
        } else if let words = value.object?["words"]?.array {
            for word in words { add(word, nil) }
        } else {
            throw .words
        }
    }

    /// The read by paragraph, each word as written where the file says, else as it was heard.
    public var written: [[Transcript.Word]] {
        var paragraphs: [[Transcript.Word]] = []
        for row in rows {
            guard let text = row.names["word"] ?? row.names["text"] ?? row.names["heard"] else { continue }
            while paragraphs.count <= row.paragraph { paragraphs.append([]) }
            paragraphs[row.paragraph].append(Transcript.Word(text, over: row.start..<row.end))
        }
        return paragraphs
    }

    /// The read as one transcript of the words as they were heard.
    public var transcript: Transcript {
        Transcript(rows.compactMap { row in row.names["heard"].map { Transcript.Word($0, over: row.start..<row.end) } })
    }
}

extension Transcript.Heard {

    /// The heard file of a transcript: one paragraph of its words as they were heard, each with its times.
    public init(_ transcript: Transcript) {
        rows = transcript.words.map { (0, ["heard": $0.text], $0.span.lowerBound, $0.span.upperBound) }
    }

    /// The heard file as JSON: `paragraphs` of `words`, each word with the names the file has of it and its `start`
    /// and `end` in seconds, to a thousandth.
    public var json: [Byte] {
        func seconds(_ instant: Rational) -> IETF.RFC.`8259`.Value {
            .number(IETF.RFC.`8259`.Number((instant.approximation * 1000).rounded() / 1000))
        }
        var paragraphs: [[IETF.RFC.`8259`.Value]] = []
        for row in rows {
            while paragraphs.count <= row.paragraph { paragraphs.append([]) }
            var word: [(key: Swift.String, value: IETF.RFC.`8259`.Value)] = []
            for name in ["word", "text", "heard"] {
                if let text = row.names[name] { word.append((name, .string(text))) }
            }
            word.append(("start", seconds(row.start)))
            word.append(("end", seconds(row.end)))
            paragraphs[row.paragraph].append(.object(IETF.RFC.`8259`.Object(word)))
        }
        let value = IETF.RFC.`8259`.Value.object(
            IETF.RFC.`8259`.Object([
                (
                    "paragraphs",
                    .array(IETF.RFC.`8259`.Array(paragraphs.map { .object(IETF.RFC.`8259`.Object([("words", .array(IETF.RFC.`8259`.Array($0)))])) }))
                )
            ])
        )
        return IETF.RFC.`8259`.Encode.encode(value).map { Byte($0) }
    }
}
