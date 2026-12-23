package app;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

import static org.hamcrest.Matchers.containsString;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.redirectedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

// With a database of its own in memory, not that of config/application.properties
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:notes")
class NoteControllerTests {

	@Autowired
	private WebApplicationContext context;

	@Autowired
	private NoteRepository notes;

	private MockMvc mvc;

	@BeforeEach
	void prepare() {
		this.notes.deleteAll();
		this.mvc = MockMvcBuilders.webAppContextSetup(this.context).addFilters(new SameOriginFilter()).build();
	}

	@Test
	void addsANote() throws Exception {
		this.mvc.perform(post("/notes").param("text", "First <note>")).andExpect(redirectedUrl("/"));
		this.mvc.perform(get("/")).andExpect(content().string(containsString("First &lt;note&gt;")));
	}

	@Test
	void refusesAnEmptyNote() throws Exception {
		this.mvc.perform(post("/notes").param("text", " ")).andExpect(status().is(422));
		assertEquals(0, this.notes.count());
	}

	@Test
	void refusesOtherSites() throws Exception {
		this.mvc
			.perform(post("/notes").header("Host", "localhost").header("Origin", "http://evil.example").param("text", "Note"))
			.andExpect(status().isForbidden());
		assertEquals(0, this.notes.count());
	}

}
