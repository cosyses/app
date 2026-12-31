package app;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.forwardedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.redirectedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import javax.sql.DataSource;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.junit.jupiter.web.SpringJUnitWebConfig;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/** Without Tomcat, so the pages are only named, not shown */
@SpringJUnitWebConfig({AppConfig.class, NoteControllerTest.Database.class})
class NoteControllerTest {

    /** A database in memory, never that of the settings */
    @Configuration
    static class Database {

        @Bean
        @Primary
        DataSource testDataSource() {
            return new DriverManagerDataSource("jdbc:h2:mem:test;DB_CLOSE_DELAY=-1", "sa", "");
        }

    }

    @Autowired
    private WebApplicationContext context;

    @Autowired
    private NoteRepository notes;

    @Autowired
    private JdbcClient database;

    private MockMvc mvc;

    @BeforeEach
    void prepare() {
        this.database.sql("DELETE FROM note").update();
        this.mvc = MockMvcBuilders.webAppContextSetup(this.context).addFilters(new SameOriginFilter()).build();
    }

    @Test
    void showsThePage() throws Exception {
        this.mvc.perform(get("/")).andExpect(status().isOk()).andExpect(forwardedUrl("/WEB-INF/index.jsp"));
    }

    @Test
    void addsANote() throws Exception {
        this.mvc.perform(post("/notes").param("text", " First note ")).andExpect(redirectedUrl("/"));
        assertEquals("First note", this.notes.latest().get(0).getText());
    }

    @Test
    void refusesAnEmptyNote() throws Exception {
        this.mvc.perform(post("/notes").param("text", " ")).andExpect(status().is(422));
        assertTrue(this.notes.latest().isEmpty());
    }

    @Test
    void refusesOtherSites() throws Exception {
        this.mvc
            .perform(post("/notes").header("Host", "app.test").header("Origin", "http://evil.example").param("text", "Note"))
            .andExpect(status().isForbidden());
        assertTrue(this.notes.latest().isEmpty());
    }

}
