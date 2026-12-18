# Network Policy Matrix (`miniflux` Namespace)

All traffic inside `miniflux` is denied by default (both Ingress and Egress), and only these flows are allowed:

- DNS egress to `kube-system` on port 53 (UDP and TCP).
- `miniflux-web`, `miniflux-scheduler`, and `miniflux-migrate` to `postgres` on port 5432/TCP.
- `miniflux-web` and `miniflux-scheduler` egress to the public internet on ports 443 and 80 (fetching feeds, with RFC1918 and IMDS `169.254.169.254/32` excluded).
- `monitoring` namespace ingress to `miniflux-web` on port 8080/TCP (Prometheus scraping).

```mermaid
flowchart LR
    DEF["default namespace pods"] -. "DENIED (default-deny)" .-> WEB
    DEF -. "DENIED (default-deny)" .-> PG
    MON["monitoring namespace (Prometheus)"] -- "8080/TCP" --> WEB

    subgraph NS["miniflux namespace (default-deny Ingress + Egress)"]
        WEB["miniflux-web"] -- "5432/TCP" --> PG["postgres"]
        SCH["miniflux-scheduler"] -- "5432/TCP" --> PG
        MIG["miniflux-migrate Job"] -- "5432/TCP" --> PG
    end

    NS -- "53 UDP/TCP" --> DNS["kube-system CoreDNS"]
    WEB -- "80/443 TCP (public only)" --> NET["Public Internet Feeds"]
    SCH -- "80/443 TCP (public only)" --> NET
```

| Source | Destination | Port / Protocol | Expected | Policy File |
| :--- | :--- | :--- | :--- | :--- |
| Any | `miniflux` | Any | Denied (default-deny Ingress) | `default-deny.yaml` |
| `miniflux` | Any | Any | Denied (default-deny Egress) | `default-deny.yaml` |
| `miniflux-web` | `postgres` | `5432/TCP` | Allowed (web Egress + postgres Ingress) | `miniflux-web-policy.yaml`, `postgres-ingress.yaml` |
| `miniflux-scheduler` | `postgres` | `5432/TCP` | Allowed (scheduler Egress + postgres Ingress) | `miniflux-scheduler-policy.yaml`, `postgres-ingress.yaml` |
| `miniflux-migrate` | `postgres` | `5432/TCP` | Allowed (migrate Egress + postgres Ingress) | `miniflux-migrate-policy.yaml`, `postgres-ingress.yaml` |
| All `miniflux` pods | `kube-system` CoreDNS | `53/UDP`, `53/TCP` | Allowed (DNS Egress) | `dns-egress-allow.yaml` |
| `miniflux-web` | Internet (public CIDRs) | `443/TCP`, `80/TCP` | Allowed (web Egress) | `miniflux-web-policy.yaml` |
| `miniflux-scheduler` | Internet (public CIDRs) | `443/TCP`, `80/TCP` | Allowed (scheduler Egress) | `miniflux-scheduler-policy.yaml` |
| `monitoring` | `miniflux-web` | `8080/TCP` | Allowed (web Ingress) | `miniflux-web-policy.yaml` |
