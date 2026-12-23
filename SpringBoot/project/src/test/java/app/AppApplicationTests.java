package app;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;

// With a database of its own in memory, not that of config/application.properties
@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:context")
class AppApplicationTests {

	@Test
	void contextLoads() {
	}

}
