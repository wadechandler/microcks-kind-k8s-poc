package mockload;

import static io.gatling.javaapi.core.CoreDsl.*;
import static io.gatling.javaapi.http.HttpDsl.*;

import io.gatling.javaapi.core.*;
import io.gatling.javaapi.http.*;

/**
 * Gatling simulation exercising the Microcks Payment Gateway API mocks.
 *
 * Demonstrates a POST-then-GET polling pattern:
 *   1. POST /payments to create a transaction
 *   2. Pause briefly (simulating a real client wait)
 *   3. GET /payments/{id} to retrieve the transaction status
 */
public class PaymentGatewaySimulation extends Simulation {

    private static final String BASE_URL = System.getProperty(
            "baseUrl", "http://microcks.127.0.0.1.nip.io");

    private final HttpProtocolBuilder httpProtocol = http
            .baseUrl(BASE_URL)
            .acceptHeader("application/json")
            .contentTypeHeader("application/json");

    private final ScenarioBuilder paymentFlow = scenario("Payment Flow")
            .exec(
                    http("Create Payment")
                            .post("/rest/Payment+Gateway+API/1.0.0/payments")
                            .body(StringBody(
                                    "{\"amount\": 99.99, \"currency\": \"USD\", \"reference\": \"order-123\"}"))
                            .check(status().in(200, 201, 202))
                            .check(jsonPath("$.transactionId").optional().saveAs("transactionId"))
            )
            .pause(1, 2)
            .exec(
                    http("Get Payment Status")
                            // Use an actual example ID from the spec — Microcks dispatches
                            // responses based on matching the path parameter to named examples.
                            .get("/rest/Payment+Gateway+API/1.0.0/payments/txn-7c3f9a2e-4b1d-4e8a-9f6c-3d2e1a0b5c8d")
                            .check(status().is(200))
            );

    {
        setUp(
                paymentFlow.injectOpen(
                        rampUsers(10).during(30),
                        constantUsersPerSec(5).during(60)
                )
        ).protocols(httpProtocol)
         .assertions(
                 global().successfulRequests().percent().gt(95.0),
                 global().responseTime().mean().lt(500)
         );
    }
}
