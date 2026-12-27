import IETF_RFC_8259
import Rational
import Transcript

extension Transcript.Heard {
    struct Row: Sendable {
        var paragraph: UInt32
        var word: Swift.String?
        var text: Swift.String?
        var heard: Swift.String?
        var span: Range<Rational>
    }
}
