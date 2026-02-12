package mockload;

import static io.gatling.javaapi.core.CoreDsl.*;
import static io.gatling.javaapi.http.HttpDsl.*;

import io.gatling.javaapi.core.*;
import io.gatling.javaapi.http.*;

/**
 * Gatling simulation exercising the Microcks Petstore API mocks.
 *
 * A simple smoke test that lists pets and then fetches a single pet by ID.
 */
public class PetstoreSimulation extends Simulation {

    private static final String BASE_URL = System.getProperty(
            "baseUrl", "http://microcks.127.0.0.1.nip.io");

    private final HttpProtocolBuilder httpProtocol = http
            .baseUrl(BASE_URL)
            .acceptHeader("application/json")
            .contentTypeHeader("application/json");

    private final ScenarioBuilder browsePets = scenario("Browse Pets")
            .exec(
                    http("List Pets")
                            .get("/rest/Petstore+API/1.0.0/pets")
                            .check(status().is(200))
            )
            .pause(1)
            .exec(
                    http("Get Pet by ID")
                            .get("/rest/Petstore+API/1.0.0/pets/1")
                            .check(status().is(200))
            );

    {
        setUp(
                browsePets.injectOpen(
                        rampUsers(5).during(15)
                )
        ).protocols(httpProtocol)
         .assertions(
                 global().successfulRequests().percent().gt(95.0)
         );
    }
}
