package app;

import java.sql.Connection;
import java.sql.SQLException;

import javax.sql.DataSource;

import jakarta.servlet.http.HttpServletResponse;
import jakarta.validation.Valid;

import org.springframework.core.SpringVersion;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;

@Controller
public class NoteController {

    private final NoteRepository notes;

    private final DataSource dataSource;

    public NoteController(NoteRepository notes, DataSource dataSource) {
        this.notes = notes;
        this.dataSource = dataSource;
    }

    @GetMapping("/")
    public String index(Model model) throws SQLException {
        return page(model);
    }

    @PostMapping("/notes")
    public String add(@Valid NoteForm form, BindingResult result, Model model, HttpServletResponse response)
        throws SQLException {
        if (result.hasErrors()) {
            response.setStatus(422);
            model.addAttribute("error", "A note has 1 to 200 characters");
            return page(model);
        }
        this.notes.add(form.text().strip());
        return "redirect:/";
    }

    private String page(Model model) throws SQLException {
        try (Connection connection = this.dataSource.getConnection()) {
            model.addAttribute("database", connection.getMetaData().getDatabaseProductName());
        }
        model.addAttribute("spring", SpringVersion.getVersion());
        model.addAttribute("java", Runtime.version().feature());
        model.addAttribute("notes", this.notes.latest());
        return "index";
    }

}
