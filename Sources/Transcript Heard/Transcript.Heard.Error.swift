public import IETF_RFC_8259
public import Transcript

extension Transcript.Heard {
    /// Why bytes are no heard file: they are no JSON, or hold no words.
    public enum Error: Swift.Error {
        case json(IETF.RFC.`8259`.Error)
        case words
    }
}
