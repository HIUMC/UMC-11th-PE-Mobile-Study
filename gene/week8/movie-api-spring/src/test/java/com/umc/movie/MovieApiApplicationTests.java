package com.umc.movie;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;

@SpringBootTest(properties = {
		"jwt.secret=test-secret-key-that-is-at-least-32-characters",
		"jwt.access-expiration=3600"
})
class MovieApiApplicationTests {

	@Test
	void contextLoads() {
	}
}
