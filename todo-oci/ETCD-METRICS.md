# Private etcd metrics in the single-master lab

`ansible/playbooks/etcd-metrics.yml` makes the existing Prometheus collector on
the infra node able to scrape etcd on the master. It does not move monitoring,
change client/peer ports, restore data, or run a load test. This is an explicit
maintenance operation, not part of `site.yml`.

## The failure is a listener/discovery mismatch

Kubeadm v1.35.11 defaults `listen-metrics-urls` to loopback. The chart's existing
etcd Service/EndpointSlice discovers the host-networked pod at its private node
IP. Consequently `http://10.0.1.60:2381/metrics` refuses connections although
`http://127.0.0.1:2381/metrics` works on the master. Moving an ordinary Prometheus
pod onto that node would not make its loopback the host's loopback.

The mismatch was recorded on 7 December, before the 15 December placement
rebalance. It is not evidence that etcd died or that recent placement broke a
previously working scrape.

## One metrics change, with persistence and rollback

The playbook preserves the loopback listener used by etcd's health probes and
adds `http://<master-private-ip>:2381`. It changes just this flag in the current
static manifest and stores the same override in `kubeadm-config` under
`etcd.local.extraArgs`. Other arguments/settings remain unchanged. Kubeadm
upgrades can then retain the override; a fresh cluster must explicitly run this
playbook after bootstrap. Do not rerun cluster initialization to enable metrics.

Changing the static manifest restarts etcd. With one master, API requests can
fail temporarily. Before that change the playbook saves the original manifest,
kubeadm ConfigMap, a local archive of `/etc/kubernetes/`, and an integrity-checked
etcd snapshot in a root-only directory under `/var/backups/etcd-metrics/`, outside
`/etc/kubernetes/manifests/`. The archive and snapshot contain cluster secrets:
never download them to Git, logs, or the lab evidence. Only their location/status
belongs in evidence.

If the new listener/API health checks fail, the playbook restores the original
manifest and kubeadm configuration, then fails. It does **not** restore any etcd
data. The dedicated network guard and backups remain for diagnosis. A failed
snapshot is a stop, not permission to continue without a backup.

## The dedicated guard does not rewrite Kubernetes networking

The metrics endpoint uses HTTP without authentication. It is intended for this
trusted lab network, not untrusted tenants or the public Internet. No etcd
client private key is copied into Prometheus.

Before opening the listener, the playbook validates and installs an atomic nft
transaction scoped to table `inet etcd_metrics_guard`. Its input hook runs
before the existing filter hook and only handles TCP 2381: loopback, the VCN
CIDR, and the Pod CIDR are allowed; other sources receive a TCP reset. An accept
in this base chain does not bypass later Calico/host chains. It does not flush
the whole ruleset or reload netfilter-persistent, Calico, or kube-proxy.

This guard matters because the existing host firewall also accepts packets
whose **destination** is the VCN CIDR. Binding a private address alone does not
prove a public-NAT path is blocked. The enabled systemd unit reloads the guard
before kubelet on boot; a reboot is not part of this procedure and must not be
claimed as tested merely because the unit is enabled. OCI security rules are
not changed by this playbook.

## Execute only in a separately approved UI window

Use the existing local inventory/key. Check mode reads API/manifest state and
runs `nft --check` but does not install rules, back up data, patch configuration,
or restart etcd. From the Ansible directory on a controller with Ansible:

```sh
ansible-playbook playbooks/etcd-metrics.yml --limit masters --syntax-check
ansible-playbook playbooks/etcd-metrics.yml --limit masters --check --diff
```

After reviewing the diff, accepting the interruption, and opening Rancher
`kube-system` (etcd/apiserver), Grafana Explore/Targets (`job="kube-etcd"`), and
Argo monitoring, the separately approved live command is:

```sh
ansible-playbook playbooks/etcd-metrics.yml --limit masters -e etcd_metrics_approved=true
```

Verify three fresh successful Prometheus scrapes, `etcd_server_has_leader=1`,
WAL-fsync/backend-commit histograms, proposal failures/leader changes, API
readiness, node memory, and unchanged application replicas/restarts. Check the
guard and reject access to public TCP 2381. Re-run check mode to establish a
no-op. Missing metrics are not zeros. Keep rollback/snapshot-restore testing
distinct from checks actually executed. Do not start baseline automatically.

## Official contracts used

- [etcd 3.6 monitoring](https://etcd.io/docs/v3.6/op-guide/monitoring/):
  `/metrics`, `--listen-metrics-urls`, health/readiness endpoints.
- [kubeadm v1.35.11 source](https://github.com/kubernetes/kubernetes/blob/v1.35.11/cmd/kubeadm/app/phases/etcd/local.go):
  the exact loopback default used by this cluster.
- [Kubeadm reconfiguration](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-reconfigure/):
  persist ClusterConfiguration changes and reflect them in static manifests.
- [Static Pods](https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/):
  keep backups outside the watched manifest directory.
- [etcd snapshot/recovery](https://etcd.io/docs/v3.6/op-guide/recovery/):
  `etcdctl snapshot save` and `etcdutl snapshot status`; restore is a different operation.
- [Official nft manual](https://netfilter.org/projects/nftables/manpage.html):
  `--check`, file input, tables, base-chain hooks/priorities and verdicts. Apply
  only the dedicated table in one file transaction, before later filters.

The listener/configuration behavior comes from the vendor documents. The
private-network allowlist, maintenance gate, and rollback sequence are this
lab's operating decisions, not claims of a vendor-mandated production design.
