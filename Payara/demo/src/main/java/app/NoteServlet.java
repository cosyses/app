package app;

import java.io.IOException;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.ResourceBundle;

import javax.sql.DataSource;

import jakarta.annotation.Resource;
import jakarta.inject.Inject;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.validation.Validator;

/** The empty pattern is the start page only */
@WebServlet({"", "/notes"})
public class NoteServlet extends HttpServlet {

    @Inject
    private NoteRepository notes;

    @Inject
    private Validator validator;

    @Resource(lookup = "java:global/jdbc/app")
    private DataSource dataSource;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        show(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String text = request.getParameter("text");
        Note note = new Note(text == null ? "" : text.strip());
        if (!this.validator.validate(note).isEmpty()) {
            response.setStatus(422);
            request.setAttribute("error", "A note has 1 to 200 characters");
            show(request, response);
            return;
        }
        this.notes.add(note);
        response.setStatus(HttpServletResponse.SC_SEE_OTHER);
        response.setHeader("Location", request.getContextPath() + "/");
    }

    private void show(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        try (Connection connection = this.dataSource.getConnection()) {
            request.setAttribute("database", connection.getMetaData().getDatabaseProductName());
        } catch (SQLException ex) {
            throw new ServletException(ex);
        }
        request.setAttribute("java", Runtime.version().feature());
        // Payara does not tell its version
        request.setAttribute("server", ResourceBundle.getBundle("version").getString("payara"));
        request.setAttribute("notes", this.notes.latest());
        request.getRequestDispatcher("/WEB-INF/index.jsp").forward(request, response);
    }

}
