package app;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record NoteForm(@NotBlank @Size(max = 200) String text) {
}
