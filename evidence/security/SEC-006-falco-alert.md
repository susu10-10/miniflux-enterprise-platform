# SEC-006 — Falco Runtime Detection (`modern_ebpf`)

- **Experiment ID:** SEC-006
- **Date (UTC):** 2026-12-14
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`, WSL2 Linux `6.6.87.2-microsoft-standard-WSL2`, Falco chart `9.2.2` / app `0.45.2` in namespace `security` with `driver.kind=modern_ebpf`)
- **Objective:** To prove Falco runtime detection catches an interactive shell opened inside a running container (`postgres-0` in `miniflux`).
- **Hypothesis:** Installing Falco with `modern_ebpf` should watch syscalls on both cluster nodes and log a `Notice` alert with the pod name, namespace, UID, and command when `kubectl exec -it postgres-0 -- sh -c 'id'` runs.
- **Test:** Installed pinned Falco chart `9.2.2` into `security`, waited for both DaemonSet pods to hit `2/2 Running`, ran `sh -c 'id'` inside `postgres-0`, and checked logs across all Falco pods (`-l app.kubernetes.io/name=falco -c falco`).
- **Expected:** Falco logs `"A shell was spawned in a container with an attached terminal"` showing `k8s_pod_name=postgres-0`, `k8s_ns_name=miniflux`, `user_uid=70`, and `command=sh -c id`.
- **Actual:** PASS — Falco `modern_ebpf` worked on WSL2 (did not need to defer it) and logged the alert with the exact pod, namespace, and UID details.
- **Analysis:** Even if someone gets past RBAC and admission controls, eBPF syscall monitoring still catches suspicious runtime commands like interactive shells. Querying with `-l` instead of `ds/falco` was important because `ds/falco` only reads one pod, which could be on the wrong node.
- **Remediation:** None
- **Retest:** N/A (passed on first run)

## Evidence

```text
$ kubectl -n security get pods -l app.kubernetes.io/name=falco -o wide
NAME          READY   STATUS    RESTARTS   AGE    IP            NODE
falco-4p895   2/2     Running   0          149m   10.244.0.5    miniflux-control-plane
falco-q8nxg   2/2     Running   0          149m   10.244.1.62   miniflux-worker

$ kubectl -n miniflux exec -it postgres-0 -- sh -c 'id'
uid=70(postgres) gid=70(postgres) groups=70(postgres)

$ kubectl -n security logs -l app.kubernetes.io/name=falco -c falco --tail=50 | grep -i -E "shell|notice|warning"
22:25:05.443181249: Notice A shell was spawned in a container with an attached terminal | evt_type=execve user=<NA> user_uid=70 user_loginuid=-1 process=sh proc_exepath=/bin/busybox parent=<NA> command=sh -c id terminal=34816 exe_flags=EXE_LOWER_LAYER container_id=c0f130918382 container_name=postgres container_image_repository=docker.io/library/postgres container_image_tag=7ca836c067afa3803fd1bdfe759372265d0b1918a1cae475a16f4490034b3408 k8s_pod_name=postgres-0 k8s_ns_name=miniflux
```
