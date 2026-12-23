package app;

import java.sql.Connection;
import java.sql.SQLException;

import javax.sql.DataSource;

import jakarta.servlet.http.HttpServletResponse;
import jakarta.validation.Valid;

import org.springframework.boot.SpringBootVersion;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;

@Controller
public class NoteController {

	private final NoteRepository notes;

	private final String database;

	public NoteController(NoteRepository notes, DataSource dataSource) throws SQLException {
		this.notes = notes;
		try (Connection connection = dataSource.getConnection()) {
			this.database = connection.getMetaData().getDatabaseProductName();
		}
	}

	@GetMapping("/")
	public String index(Model model) {
		model.addAttribute("noteForm", new NoteForm(""));
		return page(model);
	}

	@PostMapping("/notes")
	public String add(@Valid NoteForm noteForm, BindingResult result, Model model, HttpServletResponse response) {
		if (result.hasErrors()) {
			response.setStatus(422);
			return page(model);
		}
		this.notes.save(new Note(noteForm.text().strip()));
		return "redirect:/";
	}

	private String page(Model model) {
		model.addAttribute("springBoot", SpringBootVersion.getVersion());
		model.addAttribute("java", Runtime.version().feature());
		model.addAttribute("database", this.database);
		model.addAttribute("notes", this.notes.findTop20ByOrderByIdDesc());
		return "index";
	}

}
