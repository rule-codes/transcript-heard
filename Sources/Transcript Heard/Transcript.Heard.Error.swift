public import IETF_RFC_8259
public import Transcript

extension Transcript.Heard {
    public enum Error: Swift.Error {
        case json(IETF.RFC.`8259`.Error)
        case words
        case paragraph(Int)
    }
}

extension Transcript.Heard.Error: Swift.Equatable {}
extension Transcript.Heard.Error: Swift.Hashable {}
