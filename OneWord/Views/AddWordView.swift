//
//  AddWordView.swift
//  OneWord
//
//  The collection's plus button: take a photo, see every word found in it, pick the one
//  you want. Nothing is collected until you say so. A Mac has no camera worth holding a
//  book up to, so there it asks for a photo file instead.
//

import SwiftUI
import UniformTypeIdentifiers   // UTType.image, for the Mac's file picker
#if os(iOS)
import AVFoundation             // the camera permission
import UIKit
#endif

struct AddWordView: View {
    /// Words you've already added: shown, but not offered again.
    let collected: Set<String>
    let onAdd: (String) -> Void

    @State private var model = AddWordViewModel()
    /// iOS: you said no to the camera, now or earlier.
    @State private var cameraOff = false
    /// Mac: the file picker.
    @State private var choosing = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.doodle) private var doodle

    var body: some View {
        let t = Theme.of(scheme, doodle)
        Group {
            switch model.phase {
            case .waiting: waiting(t)
            case .reading:
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Reading the photo\u{2026}").foregroundStyle(t.ink)
                    Text("The first one can take a minute.").font(.system(size: 13)).foregroundStyle(t.muted)
                    closeButton(t)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .found(let words):
                if words.isEmpty {
                    message("No words in that photo", "Fill the frame with the text, hold steady, and try again.", t)
                } else {
                    picker(words, t)
                }
            }
        }
        .paneBackground(t)
        .environment(\.paneGlow, false)
        .task { await Task.detached(priority: .utility) { AddWordViewModel.warmUp() }.value }
    }

    // MARK: - The photo

    #if os(iOS)
    @ViewBuilder private func waiting(_ t: Theme) -> some View {
        if cameraOff {
            message("The camera is off for One Word", "Turn it on in Settings to add words from a photo.", t)
        } else {
            CameraPicker { photo in
                if let photo { Task { await model.read(photo) } } else { dismiss() }
            }
            .ignoresSafeArea()
            .background(.black)
            .task {
                // Asks the first time, answers at once after that. A Simulator has no
                // camera and picks from the photo library, which needs no permission.
                guard UIImagePickerController.isSourceTypeAvailable(.camera) else { return }
                cameraOff = await !AVCaptureDevice.requestAccess(for: .video)
            }
        }
    }
    #else
    private func waiting(_ t: Theme) -> some View {
        message("Add a word from a photo", "Choose a picture of a page, a sign or a screen.", t)
            .onAppear { choosing = true }
            .fileImporter(isPresented: $choosing, allowedContentTypes: [.image]) { result in
                guard case .success(let url) = result else { return }
                // The importer hands back a security-scoped URL in the sandbox.
                let scoped = url.startAccessingSecurityScopedResource()
                let photo = try? Data(contentsOf: url)
                if scoped { url.stopAccessingSecurityScopedResource() }
                Task { await model.read(photo) }
            }
    }
    #endif

    /// Back to the camera; on the Mac, to the file picker.
    private func again() {
        #if os(iOS)
        if cameraOff {
            if let settings = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(settings) }
            return
        }
        #endif
        model.retake()
        choosing = true
    }

    private var againTitle: String {
        #if os(iOS)
        cameraOff ? "Open Settings" : "Take another photo"
        #else
        model.phase == .waiting ? "Choose a photo" : "Choose another photo"
        #endif
    }

    // MARK: - The words in it

    private func picker(_ words: [String], _ t: Theme) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 18) {
                Text("Which word?")
                    .font(doodle.face(28)).tracking(doodle.tracking(28))
                    .foregroundStyle(t.ink)
                // The ticket you're about to get, in the place it will be printed.
                ZStack {
                    if let word = model.picked {
                        TicketView(term: word, date: .now)
                            .id(word)
                            .transition(.scale(scale: 0.9).combined(with: .opacity))
                    } else {
                        BlankTicket(t: t)
                    }
                }
                .frame(width: 210, height: 210 / TicketView.aspect)
            }
            .padding(.top, 28)
            .padding(.bottom, 20)

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)], spacing: 8) {
                    ForEach(words, id: \.self) { word in chip(word, t) }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 4)
            }

            VStack(spacing: 4) {
                wideButton("Add to collection", t) {
                    guard let word = model.picked else { return }
                    onAdd(word)
                    dismiss()
                }
                .disabled(model.picked == nil)
                .opacity(model.picked == nil ? 0.35 : 1)
                .keyboardShortcut(.defaultAction)
                quietButtons(t)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 10)
        }
        .animation(.snappy(duration: 0.22), value: model.picked)
        .sensoryFeedback(.selection, trigger: model.picked)
    }

    private func chip(_ word: String, _ t: Theme) -> some View {
        let have = collected.contains(word)
        let on = model.picked == word
        return Button { model.picked = word } label: {
            HStack(spacing: 5) {
                if have { Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)) }
                Text(word).font(.system(size: 15)).lineLimit(1).minimumScaleFactor(0.6)
            }
            .foregroundStyle(on ? t.background : have ? t.muted : t.ink)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(on ? t.ink : t.surface, in: RoundedRectangle(cornerRadius: t.radius(10)))
            .overlay(RoundedRectangle(cornerRadius: t.radius(10)).strokeBorder(t.hairline))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(have)
        .accessibilityLabel(have ? "\(word), already in your collection" : word)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: - Pieces

    /// Nothing to pick from: why, and the way on.
    private func message(_ title: String, _ note: String, _ t: Theme) -> some View {
        VStack(spacing: 14) {
            BlankTicket(t: t).frame(width: 150)
            Text(title)
                .font(doodle.face(24)).tracking(doodle.tracking(24))
                .foregroundStyle(t.ink)
                .multilineTextAlignment(.center)
            Text(note)
                .font(.system(size: 14))
                .foregroundStyle(t.muted)
                .multilineTextAlignment(.center)
            wideButton(againTitle, t, action: again).padding(.top, 10)
            closeButton(t)
        }
        .frame(maxWidth: 320)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }

    private func quietButtons(_ t: Theme) -> some View {
        HStack {
            closeButton(t)
            Spacer()
            quiet(againTitle, t, action: again)
        }
    }

    private func closeButton(_ t: Theme) -> some View {
        quiet("Cancel", t) { dismiss() }.keyboardShortcut(.cancelAction)
    }

    private func quiet(_ title: String, _ t: Theme, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(t.muted)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func wideButton(_ title: String, _ t: Theme, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .frame(maxWidth: .infinity, minHeight: 46)
                .foregroundStyle(t.background)
                .background(t.ink, in: RoundedRectangle(cornerRadius: t.radius(16)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#if os(iOS)
/// The system camera, with its own shutter, retake and use-photo steps. Nil is Cancel.
private struct CameraPicker: UIViewControllerRepresentable {
    let onPhoto: (Data?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(onPhoto: onPhoto) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onPhoto: (Data?) -> Void
        init(onPhoto: @escaping (Data?) -> Void) { self.onPhoto = onPhoto }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            // An empty photo, not nil: a picture that won't encode should say so, not close.
            onPhoto((info[.originalImage] as? UIImage)?.jpegData(compressionQuality: 0.9) ?? Data())
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onPhoto(nil) }
    }
}
#endif

#Preview {
    AddWordView(collected: []) { _ in }
}
