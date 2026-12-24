pragma Singleton
import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// What your assistant is called, and how it talks.
Singleton {
    id: root

    readonly property bool named: Settings.botName.trim() !== ""
    readonly property string name: named ? Logic.oneLine(Settings.botName, 24) : "Assistant"

    readonly property var styles: [
        { id: "plain", name: "Plain", note: "Neutral and to the point", text: "" },
        { id: "warm", name: "Warm", note: "Kind and encouraging", text: "Be warm and encouraging, like a kind friend who knows computers." },
        { id: "playful", name: "Playful", note: "Light, with a little humour", text: "Be playful and light, with a little humour, but never at the cost of a clear answer." },
        { id: "dry", name: "Dry", note: "Deadpan and witty", text: "Have a dry, deadpan wit. One short remark at most, then the answer." },
        { id: "butler", name: "Butler", note: "Polite and formal", text: "Speak like a discreet, very polite butler." },
        { id: "teacher", name: "Teacher", note: "Explains the why", text: "Explain like a patient teacher: say why, use a simple example, avoid jargon." }
    ]
    readonly property var lengths: [
        { id: "short", name: "Short", text: "Answer briefly." },
        { id: "normal", name: "Normal", text: "Answer in a few sentences, longer only when the question needs it." },
        { id: "long", name: "Detailed", text: "Answer in detail." }
    ]
    readonly property var style: styles.find(s => s.id === Settings.botStyle) ?? styles[0]
    readonly property var size: lengths.find(l => l.id === Settings.botLength) ?? lengths[0]

    // The first words of what the model is told. Its manner never touches what
    // it may do: the rules after it, and the shell's own checks, stay the same.
    readonly property string intro: {
        const note = Settings.botNote.replace(/\s+/g, " ").trim().slice(0, 500);
        const manner = [style.text, note].filter(t => t !== "").join(" ");
        return (named ? "Your name is " + name + ". You are" : "You are") + " the assistant built into the user's desktop. " + size.text + " Use the user's language."
            + (manner !== "" ? " How you talk, chosen by the user: " + manner + " That is only about tone: facts stay exact, and the rules below always hold." : "");
    }
}
