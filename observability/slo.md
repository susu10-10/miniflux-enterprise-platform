# SLO

Service Level Objectives (SLOs) are measurable targets that define the desired level of service for a particular application or system.

## SLIs and SLOs

### Availability: 

- what does it measure? this measures the percentage of time a service was fully up and functioning as expected.
- k6 measures this (althought it does not have a built in tool for it) it uses failure rate to measure if during the test, there was an error rate in the http request.
- what draft target? 99.9%
- Error Budget is what? The amount of time a service is allowed to be unavailable while still meeting its SLO. so for me it will be 0.1%

> Availability: 99.9% draft (measured 100% / 0.00% failed in evidence/performance/PERF-000-smoke.json)


### Latency:

- what does it measure? this measures the time it takes for a service to respond to a request.
- what does p95 mean? it means the 95% (percentile) of the response times. ie 95% of your request where faster than or equal to that duration and the 5% took much longer.
- teams uses it instead of averages, because p95 can help remove extreme outliers, use indiviual instaed of average which can hide or amplify the impact of outliers. and it can help make slo more granual, where you can see the individual performance of each request. and know where the issues are. 

> Latency: p(95) < 500ms draft (measured 16.35ms in PERF-000-smoke.json)


### Freshness:

- what does it measure? this measures how up-to-date the data is in the system.
- miniflux own prometheus metrics, will alert me via the broken feeds metric if any is down. this way i know if the feeds are updating. and the entries over time. 

> Freshness: 100% feeds healthy / miniflux_broken_feeds == 0 (measured 0 broken feeds in evidence/monitoring/MON-001-dashboard.png)
