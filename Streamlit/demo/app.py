import platform

import streamlit as st

from database import add_note, database_name, latest_notes

st.set_page_config(page_title="Streamlit demo")
st.title("Streamlit demo")
st.text(f"Streamlit {st.__version__}")
st.text(f"Python {platform.python_version()}")
st.text(f"Database {database_name}")

with st.form("note", clear_on_submit=True):
    text = st.text_input("Note", max_chars=200)
    if st.form_submit_button("Add") and not add_note(text):
        st.error("A note has 1 to 200 characters.")

st.header("Notes")
notes = latest_notes()
for note in notes:
    # Shown as it is, other elements would read it as Markdown
    st.text(note.text)
    st.caption(f"{note.created:%d %b %Y, %H:%M}")
if not notes:
    st.caption("No notes yet.")
