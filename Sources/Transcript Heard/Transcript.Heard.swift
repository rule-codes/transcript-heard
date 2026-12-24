public import IETF_RFC_8259
import Rational
public import Transcript

extension Transcript {

    public struct Heard: Sendable {
        var rows: [Row] = []
    }
}

extension Transcript.Heard {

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
            rows.append(
                Row(
                    paragraph: place,
                    word: item["word"]?.string,
                    text: item["text"]?.string,
                    heard: item["heard"]?.string,
                    start: from,
                    end: until
                )
            )
        }
        if let paragraphs = value.object?["paragraphs"]?.array {
            for (place, paragraph) in paragraphs.enumerated() {
                guard let words = paragraph.object?["words"]?.array else { continue }
                for word in words { add(word, place) }
            }
        } else if let words = value.object?["words"]?.array {
            for word in words { add(word, nil) }
        } else {
            throw .words
        }
    }

    public var written: [[Transcript.Word]] {
        var paragraphs: [[Transcript.Word]] = []
        for row in rows {
            guard let text = row.word ?? row.text ?? row.heard else { continue }
            while paragraphs.count <= row.paragraph { paragraphs.append([]) }
            paragraphs[row.paragraph].append(Transcript.Word(text, over: row.start..<row.end))
        }
        return paragraphs
    }

    public var transcript: Transcript {
        Transcript(rows.compactMap { row in row.heard.map { Transcript.Word($0, over: row.start..<row.end) } })
    }
}

extension Transcript.Heard {

    public init(_ transcript: Transcript) {
        rows = transcript.words.map {
            Row(paragraph: 0, heard: $0.text, start: $0.span.lowerBound, end: $0.span.upperBound)
        }
    }

    public var json: [Byte] {
        func seconds(_ instant: Rational) -> IETF.RFC.`8259`.Value {
            IETF.RFC.`8259`.Value(floatLiteral: (instant.approximation * 1000).rounded() / 1000)
        }
        var paragraphs: [[IETF.RFC.`8259`.Value]] = []
        for row in rows {
            while paragraphs.count <= row.paragraph { paragraphs.append([]) }
            var word: [(key: Swift.String, value: IETF.RFC.`8259`.Value)] = []
            if let text = row.word { word.append(("word", .string(text))) }
            if let text = row.text { word.append(("text", .string(text))) }
            if let text = row.heard { word.append(("heard", .string(text))) }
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
