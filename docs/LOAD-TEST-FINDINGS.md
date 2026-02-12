# Load Test Findings

> **Instructions:** Fill in each section after running the Gatling load tests against Microcks.
> Replace all `[placeholder]` text with actual data. Keep this document in the repo as a
> record of test results for team review.

---

## 1. Environment

| Parameter | Value |
|-----------|-------|
| **Host OS** | [Fill in after running tests — e.g., macOS 15.x, Ubuntu 24.04] |
| **Docker version** | [Fill in — e.g., Docker Desktop 4.x] |
| **Docker resource limits** | [Fill in — e.g., CPUs: 4, Memory: 8 GB] |
| **Kubernetes** | KIND [Fill in version — e.g., v0.25.x, node image v1.31.x] |
| **Microcks version** | [Fill in — e.g., 1.10.x, from Helm chart version X.Y.Z] |
| **Microcks pod count** | [Fill in — e.g., 1 webapp replica, 1 MongoDB, 1 Keycloak] |
| **Microcks resource limits** | [Fill in — e.g., webapp requests/limits for CPU and memory] |
| **Ingress controller** | NGINX Ingress Controller [Fill in version] |
| **JDK version** | [Fill in — e.g., JDK 25-open via SDKMAN!] |
| **Gatling version** | [Fill in — e.g., 3.x from io.gatling.gradle plugin] |
| **Gradle version** | [Fill in — e.g., 8.x] |

### Notes

[Add any relevant environment notes — e.g., other workloads running on the machine,
Docker Desktop settings, anything that might affect results.]

---

## 2. Test Parameters

### Simulation: PetstoreSimulation

| Parameter | Value |
|-----------|-------|
| **Target base URL** | [Fill in — e.g., `https://microcks.127.0.0.1.nip.io`] |
| **Endpoints tested** | [Fill in — e.g., `GET /rest/Petstore/1.0/pets`, `GET /rest/Petstore/1.0/pets/{id}`] |
| **Injection profile** | [Fill in — e.g., rampUsers(X) over Y seconds, constantUsersPerSec(Z)] |
| **Total duration** | [Fill in — e.g., 60 seconds] |
| **Think time** | [Fill in — e.g., none, or X ms between requests] |

### Simulation: PaymentGatewaySimulation

| Parameter | Value |
|-----------|-------|
| **Target base URL** | [Fill in — e.g., `https://microcks.127.0.0.1.nip.io`] |
| **Endpoints tested** | [Fill in — e.g., `POST /rest/Payment+Gateway/1.0/payments`, `GET /rest/Payment+Gateway/1.0/payments/{id}`] |
| **Injection profile** | [Fill in — e.g., rampUsers(X) over Y seconds] |
| **Total duration** | [Fill in — e.g., 120 seconds] |
| **Think time** | [Fill in — e.g., X ms pause between POST and GET] |
| **Request pattern** | [Fill in — e.g., POST to create, then GET to poll status] |

---

## 3. Results

### PetstoreSimulation

| Metric | Value |
|--------|-------|
| **Total requests** | [Fill in after running tests] |
| **Throughput (req/sec)** | [Fill in — mean requests per second] |
| **Latency p50** | [Fill in — median response time in ms] |
| **Latency p90** | [Fill in — 90th percentile in ms] |
| **Latency p99** | [Fill in — 99th percentile in ms] |
| **Max latency** | [Fill in — maximum response time in ms] |
| **Error rate** | [Fill in — percentage of failed requests] |
| **Error details** | [Fill in — e.g., types of errors if any: timeouts, 5xx, etc.] |

**Gatling HTML report:** [Fill in path — e.g., `loadtest/build/reports/gatling/petstoresimulation-YYYYMMDDHHMMSS/index.html`]

### PaymentGatewaySimulation

| Metric | Value |
|--------|-------|
| **Total requests** | [Fill in after running tests] |
| **Throughput (req/sec)** | [Fill in — mean requests per second] |
| **Latency p50** | [Fill in — median response time in ms] |
| **Latency p90** | [Fill in — 90th percentile in ms] |
| **Latency p99** | [Fill in — 99th percentile in ms] |
| **Max latency** | [Fill in — maximum response time in ms] |
| **Error rate** | [Fill in — percentage of failed requests] |
| **Error details** | [Fill in — e.g., types of errors if any: timeouts, 5xx, etc.] |

**Gatling HTML report:** [Fill in path — e.g., `loadtest/build/reports/gatling/paymentgatewaysimulation-YYYYMMDDHHMMSS/index.html`]

---

## 4. Observations

### What Worked Well

- [Fill in after running tests — e.g., mock response consistency, ease of setup, etc.]
- [Add additional observations]

### Issues or Limitations

- [Fill in after running tests — e.g., memory pressure at high concurrency, slow cold starts, etc.]
- [Add additional observations]

### Microcks-Specific Behaviors

- [Fill in after running tests — e.g., how dynamic templates performed under load,
  dispatcher routing accuracy, response delay behavior, etc.]
- [Note any differences between Microcks mock behavior and what a real service would do]
- [Note any Microcks error messages or warnings observed in pod logs]

---

## 5. Conclusions

### Suitability Assessment

[Fill in after running tests — Is Microcks suitable as a mock target under the tested load?
Consider: Was throughput acceptable? Were latencies reasonable for a mock? Were there
stability issues?]

### Production Recommendations

[Fill in after running tests — Based on the results, what would you recommend for running
Microcks as a shared mock service in a real lower environment?]

- **Replicas:** [Fill in — e.g., increase webapp replicas to N for expected traffic]
- **Resource limits:** [Fill in — e.g., set CPU/memory requests and limits to X/Y]
- **MongoDB sizing:** [Fill in — e.g., persistent volume size, connection pool tuning]
- **Ingress tuning:** [Fill in — e.g., rate limiting, connection timeouts]
- **Monitoring:** [Fill in — e.g., metrics to watch, alerting thresholds]

### Next Steps

- [ ] [Fill in — e.g., test with async/Kafka mocks enabled]
- [ ] [Fill in — e.g., test with multiple concurrent API specs loaded]
- [ ] [Fill in — e.g., evaluate Microcks Operator for production deployment]
- [ ] [Fill in — e.g., integrate spec import into CI pipeline]
- [ ] [Fill in — e.g., test with team's actual API specs]

---

*Generated from the Microcks KIND POC. See the [TEAM-PITCH](TEAM-PITCH.md) for an overview
of Microcks and its capabilities.*
