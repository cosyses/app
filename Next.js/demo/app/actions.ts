"use server";

import { revalidatePath } from "next/cache";
import { addNote } from "@/lib/notes";

export async function createNote(formData: FormData) {
  const text = String(formData.get("text") ?? "").trim();
  if (text === "" || text.length > 200) {
    return;
  }
  await addNote(text);
  revalidatePath("/");
}
