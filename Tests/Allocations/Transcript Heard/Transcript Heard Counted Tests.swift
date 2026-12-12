#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Transcript
    import Transcript_Heard
    import Testing

    extension Allocations {
        @Test
        func `Heard file of two words`() throws {
            let transcript = Transcript([Transcript.Word("won", over: 0..<1), Transcript.Word("two", over: 1..<2)])
            let heard = Transcript.Heard(transcript)
            let json = heard.json
            Self.record("Transcript.Heard.init(_:)", expected: 1) { Benchmark.consume(Transcript.Heard(transcript)) }
            Self.record("Transcript.Heard.init(json:)", expected: 30) {
                do throws(Transcript.Heard.Error) {
                    Benchmark.consume(try Transcript.Heard(json: json))
                } catch {}
            }
            Self.record("Transcript.Heard.json", expected: 16) { Benchmark.consume(heard.json) }
            Self.record("Transcript.Heard.transcript", expected: 5) { Benchmark.consume(heard.transcript) }
            Self.record("Transcript.Heard.written", expected: 6) { Benchmark.consume(heard.written) }
        }
    }
#endif
