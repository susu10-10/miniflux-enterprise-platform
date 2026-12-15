# SEC-006 — Falco Runtime Detection (`modern_ebpf`)

- **Experiment ID:** SEC-006
- **Date (UTC):** 2026-12-14
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`, WSL2 Linux `6.6.87.2-microsoft-standard-WSL2`, Falco chart `9.2.2` / app `0.45.2` in namespace `security` with `driver.kind=modern_ebpf`)
- **Objective:** Prove runtime security detection captures an interactive shell spawned inside a running application container (`postgres-0` in `miniflux`).
- **Hypothesis:** Installing Falco with `modern_ebpf` attaches to kernel syscalls on both cluster nodes and logs a `Notice` alert naming the exact pod, namespace, UID, and command when `kubectl exec -it postgres-0 -- sh -c 'id'` runs.
- **Test:** Installed pinned Falco chart `9.2.2` into `security`, verified both DaemonSet pods reached `2/2 Running`, executed `sh -c 'id'` inside `postgres-0`, and queried all Falco pods (`-l app.kubernetes.io/name=falco -c falco`).
- **Expected:** Falco logs `"A shell was spawned in a container with an attached terminal"` identifying `k8s_pod_name=postgres-0`, `k8s_ns_name=miniflux`, `user_uid=70`, and `command=sh -c id`.
- **Actual:** PASS — Falco `modern_ebpf` ran cleanly on WSL2 (no deferral needed) and logged the exact shell-spawn alert with full Kubernetes pod/namespace/UID metadata.
- **Analysis:** Even if admission controls and RBAC are bypassed, kernel-level eBPF syscall monitoring detects anomalous container execution (like interactive shells) in real time; querying the DaemonSet by label selector (`-l`) rather than `ds/falco` was required to inspect the worker node running `postgres-0`.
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
