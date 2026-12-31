import platform

import gradio as gr

from database import add_note, database_name, latest_notes


def rows() -> list[list[str]]:
    return [[note.text, f"{note.created:%d %b %Y, %H:%M}"] for note in latest_notes()]


def add(text: str) -> tuple[str, list[list[str]]]:
    if not add_note(text):
        raise gr.Error("A note has 1 to 200 characters.")
    return "", rows()


with gr.Blocks(title="Gradio demo") as demo:
    gr.Markdown("# Gradio demo")
    gr.Markdown(f"- Gradio {gr.__version__}\n- Python {platform.python_version()}\n- Database {database_name}")
    text = gr.Textbox(label="Note", max_length=200)
    button = gr.Button("Add")
    gr.Markdown("## Notes")
    notes = gr.Dataframe(headers=["Text", "Added"], datatype="str", interactive=False, show_label=False)
    demo.load(rows, outputs=notes)
    gr.on([button.click, text.submit], add, inputs=text, outputs=[text, notes])

if __name__ == "__main__":
    demo.launch()
