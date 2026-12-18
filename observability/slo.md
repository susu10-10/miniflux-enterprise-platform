# SLIs and SLOs (Draft)

Service Level Objectives (SLOs) are measurable targets for how reliable and fast the app needs to be. These targets are drafts from Week 1 and will be measured under real load on 29 Dec.

## Availability

- **What it measures:** The share of `/healthcheck` requests that succeed during k6 load runs.
- **How it is measured:** k6 tracks `http_req_failed` across all test requests.
- **Draft target:** `99.9%` (error budget: `0.1%`, the share of failed time allowed while still meeting the SLO).
- **Evidence:** Measured `100%` (`0.00%` failed) in `evidence/performance/PERF-000-smoke.json`.

## Latency

- **What it measures:** How long Miniflux takes to answer a request.
- **Why p95 instead of average:** `p95` means 95% of requests finished at or below that time and only the slowest 5% took longer. Averages hide slow requests behind fast ones, while `p95` surfaces tail latency without letting a single freak spike skew the number.
- **Draft target:** `p(95) < 500ms`.
- **Evidence:** Measured `16.35ms` in `evidence/performance/PERF-000-smoke.json`.

## Freshness

- **What it measures:** Whether threat-intel feeds are actually staying up to date.
- **How it is measured:** Miniflux exposes `miniflux_broken_feeds` to Prometheus, which shows right away if any feed stops refreshing.
- **Draft target:** `100%` of feeds healthy (`miniflux_broken_feeds == 0`).
- **Evidence:** Measured `0` broken feeds in `evidence/monitoring/MON-001-dashboard.png`.
