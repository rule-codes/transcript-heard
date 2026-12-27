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
        func add(_ word: IETF.RFC.`8259`.Value, _ paragraph: Int?) throws(Error) {
            guard let item = word.object, let place = paragraph ?? item["paragraph"]?.number?.int, place >= 0,
                let start = item["start"]?.number?.double, let end = item["end"]?.number?.double
            else { return }
            guard place < Self.limit, let number = UInt32(exactly: place) else { throw .paragraph(place) }
            let span: Range<Rational>
            do throws(Rational.Error) {
                let from = try Rational(exactly: start)
                let until = try Rational(exactly: end)
                guard from < until else { throw .unrepresentable }
                span = from..<until
            } catch {
                return
            }
            rows.append(
                Row(
                    paragraph: number,
                    word: item["word"]?.string,
                    text: item["text"]?.string,
                    heard: item["heard"]?.string,
                    span: span
                )
            )
        }
        if let paragraphs = value.object?["paragraphs"]?.array {
            for (place, paragraph) in paragraphs.enumerated() {
                guard let words = paragraph.object?["words"]?.array else { continue }
                for word in words { try add(word, place) }
            }
        } else if let words = value.object?["words"]?.array {
            for word in words { try add(word, nil) }
        } else {
            throw .words
        }
    }

    public var written: [[Transcript.Word]] {
        paragraphs { row in (row.word ?? row.text ?? row.heard).map { Transcript.Word($0, over: row.span) } }
    }

    public var transcript: Transcript {
        Transcript(rows.compactMap { row in row.heard.map { Transcript.Word($0, over: row.span) } })
    }
}

extension Transcript.Heard {

    public init(_ transcript: Transcript) {
        rows = transcript.words.map {
            Row(paragraph: 0, heard: $0.text, span: $0.span)
        }
    }

    public var json: [Byte] {
        func seconds(_ instant: Rational) -> IETF.RFC.`8259`.Value {
            IETF.RFC.`8259`.Value(floatLiteral: (instant.approximation * 1000).rounded() / 1000)
        }
        let paragraphs = paragraphs { row in
            var word: [(key: Swift.String, value: IETF.RFC.`8259`.Value)] = []
            if let text = row.word { word.append(("word", .string(text))) }
            if let text = row.text { word.append(("text", .string(text))) }
            if let text = row.heard { word.append(("heard", .string(text))) }
            word.append(("start", seconds(row.span.lowerBound)))
            word.append(("end", seconds(row.span.upperBound)))
            return IETF.RFC.`8259`.Value.object(IETF.RFC.`8259`.Object(word))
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

extension Transcript.Heard {

    static let limit = 1_048_576

    func paragraphs<Element>(_ element: (Row) -> Element?) -> [[Element]] {
        var paragraphs: [[Element]] = []
        for row in rows {
            guard let element = element(row) else { continue }
            let place = Int(row.paragraph)
            while paragraphs.count < place { paragraphs.append([]) }
            if place < paragraphs.count { paragraphs[place].append(element) } else { paragraphs.append([element]) }
        }
        return paragraphs
    }
}
