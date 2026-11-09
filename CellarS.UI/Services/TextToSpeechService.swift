//
//  TextToSpeechService.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2026-10-02.
//

import Foundation

import AVFoundation

@MainActor
final class TextToSpeechService: NSObject, ObservableObject {

    @Published var isPlaying = false
    @Published var isLoading = false

    private var audioPlayer: AVAudioPlayer?
    private var playbackRequestID = UUID()

    func speak(
        _ text: String,
        voice: String = "Joanna",
        language: String = "en-US"
    ) async {

        let cleanedText = text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanedText.isEmpty else {
            print("TTS: No text to speak")
            return
        }
        
        stop()
        let requestID = playbackRequestID
        
        guard let url = URL(
            string: "https://epinions-interstate-ceramic-vary.trycloudflare.com/api/tts/synthesize"
        ) else {
            print("TTS: Invalid backend URL")
            return
        }

        isLoading = true

        defer {
            if playbackRequestID == requestID {
                isLoading = false
            }
        }

        do {
            var request = URLRequest(url: url)

            request.httpMethod = "POST"

            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type"
            )

            let body = TtsRequest(
                text: cleanedText,
                voice: voice,
                language: language
            )

            request.httpBody = try JSONEncoder().encode(body)

            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let httpResponse = response as? HTTPURLResponse else {
                print("TTS: Invalid server response")
                return
            }

            guard httpResponse.statusCode == 200 else {
                let errorText =
                    String(data: data, encoding: .utf8) ?? "Unknown error"

                print(
                    "TTS request failed:",
                    httpResponse.statusCode,
                    errorText
                )

                return
            }
            
            guard playbackRequestID == requestID,
                  !Task.isCancelled else {
                return
            }

            try playAudio(data: data)

        } catch {
            print("TTS error:", error)
        }
    }

    func stop() {
        playbackRequestID = UUID()
        isLoading = false

        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
    }

    private func playAudio(data: Data) throws {

        audioPlayer = try AVAudioPlayer(data: data)

        audioPlayer?.delegate = self

        audioPlayer?.prepareToPlay()

        guard audioPlayer?.play() == true else {
            print("TTS: Failed to start audio playback")
            return
        }

        isPlaying = true

        print("TTS playback started")
    }
}


// MARK: - Request Model

private struct TtsRequest: Codable {

    let text: String

    let voice: String

    let language: String
}


// MARK: - AVAudioPlayerDelegate

extension TextToSpeechService: AVAudioPlayerDelegate {

    nonisolated func audioPlayerDidFinishPlaying(
        _ player: AVAudioPlayer,
        successfully flag: Bool
    ) {

        Task { @MainActor in
            self.isPlaying = false
            self.audioPlayer = nil

            print("TTS playback finished")
        }
    }
}
