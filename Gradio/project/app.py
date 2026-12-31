import gradio as gr

with gr.Blocks(title="Gradio") as demo:
    gr.Markdown(f"# Gradio\nGradio {gr.__version__}")

if __name__ == "__main__":
    demo.launch()
