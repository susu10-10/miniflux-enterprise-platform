# Network Rules

default-deny for ingress and egress in miniflux;
DNS egress to kube-system on port 53, UDP and TCP;
web, scheduler and the migrate Job to postgres on 5432;
web and scheduler egress to the internet on 443 and 80 (fetching feeds);
the monitoring namespace to web on 8080 (metrics).

| Source | Destination | Port/Protocol | Status | filename |
|--- | --- | --- | --- | --- |
|  any | miniflux | any | Denied (ingress on miniflux) | default-deny.yaml |
| miniflux | any | any | Denied (egress on miniflux) | default-deny.yaml |
| miniflux-web | postgres | 5432/TCP | Allowed (Egress on web) + (ingress on postgres) | miniflux-web-policy.yaml |
| miniflux-scheduler | postgres | 5432/TCP | Allowed (Ingress on postgres) + (Egress on scheduler) | miniflux-scheduler-policy.yaml |
| miniflux-migrate | postgres | 5432/TCP | Allowed (Ingress on postgres) + (Egress on migrate) | miniflux-migrate-policy.yaml |
| Dns Egress | Kube-System | 53/UDP, 53/TCP | Allowed (DNS egress) | allow-dns-egress.yaml |
| miniflux-web | Internet (0.0.0.0/0) | 443/TCP, 80/TCP | Allowed (Egress on web) | miniflux-web-policy.yaml |
| miniflux-scheduler | Internet (0.0.0.0/0) | 443/TCP, 80/TCP| Allowed (Egress on scheduler)| miniflux-scheduler-policy.yaml |
| monitoring | miniflux-web | 8080/TCP | Allowed (Ingress on web) + (Egress on monitoring)|