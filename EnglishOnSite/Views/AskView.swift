import SwiftUI
import SwiftData
import PhotosUI
import UIKit

/// «Спросить»: вопрос по-русски, можно с фото. Ответ — что это и как по-английски.
struct AskView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var question = ""
    @State private var pickedItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var photoImage: UIImage?
    @State private var showCamera = false
    @State private var showPhotoSource = false
    @State private var showLibraryPicker = false
    @State private var isWorking = false
    @State private var note = ""
    @State private var answer: AskEnglishAnswer?
    @State private var speaker: SpeechSpeaker?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Спроси по-русски: как сказать, как называется, что это. Можно приложить фото.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                TextEditor(text: $question)
                    .frame(minHeight: 110)
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.secondary.opacity(0.35))
                    )

                HStack(spacing: 10) {
                    Button { showPhotoSource = true } label: {
                        Label(photoData == nil ? "Фото" : "Другое фото", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered)

                    if photoData != nil {
                        Button("Убрать фото") { clearPhoto() }
                            .buttonStyle(.bordered)
                    }
                }

                if let photoImage {
                    Image(uiImage: photoImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 200)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                Button {
                    Task { await runAsk() }
                } label: {
                    Group {
                        if isWorking { ProgressView() }
                        else { Text("Спросить").font(.system(size: 20, weight: .bold)) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isWorking)

                if !note.isEmpty {
                    Text(note)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.orange)
                }

                if let answer {
                    answerCard(answer)
                }
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Спросить")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Готово") { NavChrome.dismissKeyboard() }
            }
        }
        .confirmationDialog("Фото", isPresented: $showPhotoSource, titleVisibility: .visible) {
            Button("Снять") { showCamera = true }
            Button("Выбрать") { showLibraryPicker = true }
            Button("Отмена", role: .cancel) {}
        }
        .photosPicker(isPresented: $showLibraryPicker, selection: $pickedItem, matching: .images)
        .sheet(isPresented: $showCamera) {
            AskCameraPicker { image in
                if let image {
                    photoImage = image
                    photoData = image.jpegData(compressionQuality: 0.72)
                }
                showCamera = false
            }
            .ignoresSafeArea()
        }
        .onChange(of: pickedItem) { _, item in
            Task { await loadPicked(item) }
        }
        .onAppear {
            speaker = SpeechSpeaker(settings: settings)
        }
        .onDisappear { speaker?.stop() }
    }

    private func answerCard(_ a: AskEnglishAnswer) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if a.unclear {
                Text(a.whatRu.isEmpty ? "Не уверена. Спроси иначе или сними ближе." : a.whatRu)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.orange)
            } else {
                Text("Что это")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(a.whatRu.isEmpty ? "—" : a.whatRu)
                    .font(.title3.weight(.semibold))

                Text("По-английски")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(a.nameEn.isEmpty ? "—" : a.nameEn)
                    .font(.title2.weight(.bold))

                if !a.sayEn.isEmpty {
                    Text("Как сказать")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(a.sayEn)
                        .font(.title3.weight(.semibold))
                }
                if !a.noteRu.isEmpty {
                    Text(a.noteRu)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if !a.explainRu.isEmpty {
                    Text("Почему так")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(a.explainRu)
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Button {
                let line = a.sayEn.isEmpty ? a.nameEn : a.sayEn
                guard !line.isEmpty else { return }
                speaker?.updateSettings(settings)
                speaker?.speakEN(line) { note = speaker?.statusNote ?? "" }
            } label: {
                Label("Слушать EN", systemImage: "speaker.wave.2.fill")
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.bordered)
            .disabled(a.nameEn.isEmpty && a.sayEn.isEmpty)

            if !a.unclear, !(a.nameEn.isEmpty && a.sayEn.isEmpty) {
                Text("Сохранить")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Button("В мои фразы") { save(a, to: .phrase) }
                    .buttonStyle(.borderedProminent)
                Button("Во фразовые") { save(a, to: .phrasal) }
                    .buttonStyle(.bordered)
                Button("В лесенку") { save(a, to: .ladder) }
                    .buttonStyle(.bordered)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }

    private enum SavePlace { case phrase, phrasal, ladder }

    private func save(_ a: AskEnglishAnswer, to place: SavePlace) {
        let name = a.nameEn.trimmingCharacters(in: .whitespacesAndNewlines)
        let say = a.sayEn.trimmingCharacters(in: .whitespacesAndNewlines)
        let ru = a.whatRu.trimmingCharacters(in: .whitespacesAndNewlines)
        let phrase = say.isEmpty ? name : say
        guard !phrase.isEmpty else { return }
        switch place {
        case .phrase:
            LibraryStore.add(
                context: modelContext,
                source: .manual,
                en: phrase,
                ru: ru,
                tipRu: a.noteRu,
                tag: .other,
                itemType: .myPhrase
            )
            note = "Сохранено в мои фразы"
        case .phrasal:
            let head = name.isEmpty ? phrase : name
            if AskSaveStore.savePhrasal(en: head, ru: ru, exampleEn: phrase, exampleRu: ru) {
                TutorBankStore.reload()
                note = "Сохранено во фразовые"
            } else {
                note = "Не сохранилось"
            }
        case .ladder:
            let head = name.isEmpty ? phrase : name
            if AskSaveStore.saveSentence(en: head, ru: ru, exampleEn: phrase, exampleRu: ru) {
                TutorBankStore.reload()
                note = "Сохранено в лесенку"
            } else {
                note = "Не сохранилось"
            }
        }
    }

    private func clearPhoto() {
        photoData = nil
        photoImage = nil
        pickedItem = nil
    }

    private func loadPicked(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        if let data = try? await item.loadTransferable(type: Data.self),
           let img = UIImage(data: data) {
            await MainActor.run {
                photoImage = img
                photoData = img.jpegData(compressionQuality: 0.72)
            }
        }
    }

    private func runAsk() async {
        let text = question.trimmingCharacters(in: .whitespacesAndNewlines)
        note = ""
        answer = nil
        if text.isEmpty && photoData == nil {
            note = "Напиши вопрос или добавь фото"
            return
        }
        guard settings.geminiEnabledAndReady else {
            note = settings.useGemini ? "Нет ключа Gemini в Настройках" : "Включи Gemini в Настройках"
            return
        }
        isWorking = true
        defer { isWorking = false }
        do {
            answer = try await GeminiSiteCoachService.shared.askEnglish(
                question: text,
                imageJPEG: photoData
            )
        } catch let e as GeminiRequestError {
            note = e.shortRU
        } catch {
            note = "Нет сети / таймаут Gemini"
        }
    }
}

private struct AskCameraPicker: UIViewControllerRepresentable {
    var onFinish: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        p.delegate = context.coordinator
        p.allowsEditing = false
        return p
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (UIImage?) -> Void
        init(onFinish: @escaping (UIImage?) -> Void) { self.onFinish = onFinish }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish(nil)
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            onFinish(info[.originalImage] as? UIImage)
        }
    }
}
