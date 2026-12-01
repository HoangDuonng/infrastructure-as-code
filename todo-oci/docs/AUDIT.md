# Todo OCI — Audit & Handover Notes

_Ngày audit: 2026-11-30. Mục đích: lưu lại toàn bộ thay đổi và các anti-pattern còn mở để đối chiếu giữa GCP (`todo-gcp/`) và OCI (`todo-oci/`), tránh mất context giữa các phiên làm việc._

---

## 1. Trạng thái hiện tại (để đối chiếu nhanh)

| Item | Giá trị / vị trí |
|---|---|
| Repo | `infrastructure-as-code`, remote `github.com/HoangDuonng/infrastructure-as-code.git`, branch `main` |
| Terraform dev | `todo-oci/environments/dev/` |
| Terraform state | **local**: `todo-oci/environments/dev/terraform.tfstate` (+ `.backup`), bị git ignore |
| Provider | `oracle/oci` `9.15.0` (lock file), constraint `~> 9.15.0`; Terraform `~> 1.5` (local 1.15.7) |
| Region | `ap-singapore-1` |
| VCN / subnet | `10.0.0.0/16` / public `10.0.1.0/24` |
| Pod CIDR (Calico VXLAN) | `192.168.0.0/16` |
| 5 VM (đều Ready) | master `161.118.225.215` / `10.0.1.60`; infra `168.107.85.101` / `10.0.1.178`; workers `213.35.126.76` / `.202`, `213.35.116.125` / `.167`, `161.118.211.139` / `.141` |
| MySQL MDS | private `10.0.1.163`, port 3306 |
| OCIR namespace | `axdl687u3fuw`, repos `todo-dev/{auth-service,profile-service,task-service,todo-fe}` |
| Ansible | `todo-oci/ansible/`, inventory `inventory/hosts.ini` (**gitignored**), secrets `inventory/group_vars/vault.yml` (**gitignored**) |
| SSH key | public `~/Workspace/Key/todo-oracle/id_rsa.pub` (trong tfvars); private `~/Workspace/Key/todo-oracle/id_rsa` (đã `chmod 600`, cấu hình trong `hosts.ini`) |
| OCI API key | `~/Workspace/Key/todo-oracle/oracle-todo.pem` (đã `chmod 600`), config `~/.oci/config` (đã `chmod 600`, trỏ thẳng tới pem) |
| Firewall host | `ansible/templates/iptables_rules_v4.j2` → `/etc/iptables/rules.v4` → handler `netfilter-persistent reload` |

**Files phải giữ ngoài git (đã đúng):** `terraform.tfvars`, `terraform.tfstate*`, `.terraform/`, `inventory/hosts.ini`, `inventory/group_vars/vault.yml`, `~/.oci/config`, `*.pem`, `id_rsa*`.

---

## 2. Đã sửa trong phiên này (đối chiếu trước/sau)

### Terraform

| File | Trước | Sau | Lý do / docs |
|---|---|---|---|
| `versions.tf` (dev + 4 module) | `required_version = ">= 1.5.0"`, `oci version = ">= 5.0.0"` | `~> 1.5`, `~> 9.15.0` | HashiCorp khuyên dùng `~>` để tránh upgrade major ngoài ý muốn; lock đang ở 9.15.0 |
| `environments/dev/providers.tf` | chỉ có `config_file_profile` | thêm `region = var.region` | `var.region` trước đó là biến chết (không ai dùng) |
| `environments/dev/outputs.tf` | `ssh -i ../../../../Key/id_rsa ubuntu@...` | `ssh ubuntu@...` | Output hardcode đường dẫn local, không portable |
| `modules/oci/mysql/main.tf` | `automatic_backup_retention = DELETE`, `final_backup = SKIP_FINAL_BACKUP`, không có `backup_policy` | `RETAIN` + `REQUIRE_FINAL_BACKUP` + `backup_policy { is_enabled, retention_in_days=7 }` | Oracle: mặc định `RETAIN`, khuyến nghị bật automatic backup; `REQUIRE_FINAL_BACKUP` lấy backup trước khi xoá |

> `terraform plan` sau sửa: **0 add, 1 in-place change, 0 destroy** (duy nhất là MySQL DB System). Chưa `apply` — cần user quyết định.

### Ansible / host firewall

| File | Trước | Sau | Lý do / docs |
|---|---|---|---|
| `ansible/ansible.cfg` | `host_key_checking = False`, `private_key_file = ../../../../key/id_rsa` | `host_key_checking = True`, bỏ key khỏi file tracked | `False` là anti-pattern MITM; key relative path dễ vỡ |
| `inventory/hosts.ini` | không có `[all:vars]` | thêm `ansible_private_key_file` (absolute) + `StrictHostKeyChecking=accept-new` | OpenSSH tự thêm host key lần đầu, sau đó vẫn verify |
| `inventory/hosts.ini.example` | CIDR cũ `10.0.0.x`, thiếu `[infra_nodes]` | cập nhật `10.0.1.x` + infra + comment về secrets | Example phải khớp cấu trúc thật |
| SSH key `id_rsa` | `0666` | `0600` | SSH từ chối key world-readable (đã gặp lỗi thực tế) |
| `playbooks/k8s-setup.yml` | apt repo hardcode `v1.35`; `containerd config` `changed_when: true`; `get_url force: yes`; patch Calico hardcode `10.0.0.0/16` / `192.168.0.0/16`; join hardcode `todo-master` | dùng `{{ k8s_version }}`, `args: creates:`, bỏ `force`, dùng `{{ vcn_cidr }}` / `{{ pod_network_cidr }}`, `groups['masters'][0]` | Idempotency + single source of truth |
| host firewall (ban đầu) | shell `nft -a ... \| awk` lấy handle + `lineinfile` chèn rule | **bỏ hẳn**, dùng `ansible.builtin.template` + handler `netfilter-persistent reload` | Ansible docs: "template the iptables restore file"; Oracle docs: sửa `/etc/iptables/rules.v4` rồi reload. Hết shell/awk/handle |
| `playbooks/infra-node-setup.yml` | `kubectl get nodes ... \| grep infra` bằng shell | `ansible.builtin.command` + biến `infra_node_name` | Không phụ thuộc output/format của kubectl |
| `playbooks/rancher-ingress.yml` | `--set bootstrapPassword={{ ... }}` | ghi file values `0600` + `no_log: true`, xoá file sau | Tránh lộ password trong argv/process list/log |
| `templates/iptables_rules_v4.j2` | file mới, chưa track | sẽ commit cùng doc này | Giữ nguyên chain `InstanceServices` của Oracle để metadata service không hỏng |

### Kiểm tra sau sửa

- `terraform fmt -check -recursive`: pass
- `terraform validate`: pass
- `ansible-playbook --syntax-check` (6 file): pass
- `ansible all -m ping`: 5/5 SUCCESS
- `ansible-playbook playbooks/k8s-setup.yml` chạy lại: **changed=0, failed=0**
- Cụm: 5/5 node Ready, pod `kube-system` không có pod lỗi

---

## 2b. Sự cố External Secrets Helm (2026-11-30) — đã sửa playbook

**Triệu chứng:** `helm upgrade --install external-secrets ... --wait` chạy đúng 5 phút rồi fail: `Error: context deadline exceeded`. Helm release ở trạng thái `failed`, 3 pod kẹt ở `ContainerCreating`, event chỉ có `Pulling image "ghcr.io/external-secrets/external-secrets:v2.15.0"` (không có `Pulled`/`Failed`).

**Chẩn đoán (chỉ đọc):**
- `helm upgrade --help` → `--timeout` mặc định **5m0s**, khớp chính xác thời gian fail → đây là Helm wait timeout, không phải API server chết.
- `kubectl`/API server vẫn ok; token `https://ghcr.io/token?...` trả `200` trong ~0.3s từ mọi node.
- Log containerd trên worker kẹt đúng tại `PullImage "ghcr.io/external-secrets/external-secrets:v2.15.0"` từ 15:25:44 → 15:30:44, không có error.
- `ctr -n k8s.io images pull ghcr.io/external-secrets/external-secrets:v2.15.0` chạy tay trên worker → **xong trong ~3s**.
- → CRI `PullImage` của containerd 2.2.1 bị treo (có issue tương tự trên containerd: pull hang), 3 pod cùng pull một image. Chart vốn đã dùng `image.pullPolicy: IfNotPresent`.

**Đã sửa `playbooks/external-secrets-setup.yml`:**
1. Thêm play đầu tiên: **pre-pull image bằng `ctr` trên tất cả node** (`k8s_cluster`) → image có sẵn trong cache, pod dùng `IfNotPresent` không cần pull qua CRI.
2. Thêm task xoá các pod `Pending` bị kẹt của release trước (`kubectl delete pods ... --field-selector=status.phase=Pending`).
3. Pin chart version qua biến `external_secrets_chart_version: "2.15.0"` và image qua `external_secrets_image` trong `group_vars/all.yml`.
4. Thêm `--timeout 10m` cho `helm upgrade --install`.
5. `Ensure Helm is installed` đổi sang `creates: /usr/local/bin/helm` để idempotent; thêm wait cho `external-secrets-cert-controller`.

> Mình **không tự chạy lại** — user tự rerun playbook. Cần dọn state cũ: pod Pending sẽ bị task số 2 xoá; nếu vẫn kẹt, restart containerd trên node đó là phương án cuối.

---

## 3. Anti-pattern / hạng mục còn mở

> **#6 bị bỏ qua theo yêu cầu:** `prod/main.tf` và `staging/main.tf` là placeholder — thiết kế có chủ đích, không làm.

1. **Terraform state local** — không có `backend` block. Nên chuyển remote state + locking (OCI Object Storage backend hoặc Terraform Cloud) trước khi làm việc nhóm/prod.
2. **Root compartment** trong `terraform.tfvars.example` — nên tạo compartment riêng, least privilege theo Oracle CAF.
3. **Public subnet + public IP cho mọi resource**; security list mở `22/80/443/6443/30000-32767` từ `0.0.0.0/0`. Oracle khuyên SSH chỉ từ CIDR authorized, DB ở private subnet, dùng NSG theo role. (Đây là lý do phải mở firewall host ở mục 2.)
4. **Image `images[0]`** (latest) — image mới của OCI có thể làm đổi `source_id` → recreate VM. Nên pin OCID image qua biến.
5. **OCIR public + thiếu lifecycle policy** — bên GCP có `gar-cleanup-policy.json`; OCI thì không. Rủi ro bảo mật & chi phí lưu trữ không giới hạn.
6. ~~Placeholder prod/staging~~ — **bỏ qua (cố ý)**.
7. **Ansible dùng `shell` + `kubectl`/`helm`** thay vì `kubernetes.core.k8s` / `kubernetes.core.helm`. Collection `kubernetes.core` **chưa cài**.Muốn chuẩn cần `requirements.yml` + refactor.
8. **`argocd-setup.yml`**: manifest lấy từ nhánh `stable` (không pin version), bật `server.insecure: true`; Grafana ingress trỏ `prometheus-monitoring-grafana` nhưng **không có playbook cài monitoring stack** → ingress sẽ chết. Cần pin manifest + thêm kube-prometheus-stack hoặc bỏ ingress.
9. `templates/iptables_rules_v4.j2` lúc audit là untracked — **sẽ commit cùng file này**, coi như đã xử lý.

### Đề xuất thứ tự làm tiếp

- **Hôm nay:** chạy nốt 4 playbook còn lại (`infra-node-setup`, `external-secrets-setup`, `argocd-setup`, `rancher-ingress`) — cụm đang ổn, không nên refactor khi chưa xong deploy.
- **Mai / đợt 2:** xử lý 1→5, 7, 8. Tách commit riêng, có `terraform plan` + test lại cụm sau mỗi thay đổi. Ý 3/4/5 đổi resource thật nên cần user duyệt từng cái.

---

## 4. Commit hay ignore?

| Nhóm | Quyết định | Lý do |
|---|---|---|
| `todo-oci/docs/AUDIT.md` (file này) | **Commit** | Không chứa credential, là runbook cho người sau. Đã thêm ngoại lệ trong `.gitignore` vì rule `docs/` đang ignore tất cả thư mục docs |
| `templates/iptables_rules_v4.j2` | **Commit** | Là source-of-truth của firewall config |
| `*.tf`, `*.yml`, `ansible.cfg`, `hosts.ini.example` | **Commit** | Code/config, không có secret |
| `terraform.tfvars`, `terraform.tfstate*`, `.terraform/` | **Ignore** | Chứa OCID, password MySQL, IP, state |
| `inventory/hosts.ini`, `inventory/group_vars/vault.yml` | **Ignore** | IP nội bộ + bootstrap password Rancher |
| `~/.oci/config`, `*.pem`, `id_rsa*` | **Ignore / ngoài repo** | Credential OCI API + SSH |

---

## 5. So sánh nhanh GCP vs OCI (để đối chiếu sau này)

| Khía cạnh | `todo-gcp` | `todo-oci` |
|---|---|---|
| Provider / region | `hashicorp/google`, `asia-southeast1` / zone `-a` | `oracle/oci`, `ap-singapore-1`, AD[0] |
| Mạng | VPC + subnet, firewall do GCP quản lý (không sửa host iptables theo kiểu OCI) | VCN `10.0.0.0/16`, public subnet `10.0.1.0/24`, security list + **host firewall nftables riêng** |
| SSH | key path `../../../../Key/id_rsa.pub`, repo Ansible cũng dùng `host_key_checking=False` | key `~/Workspace/Key/todo-oracle/id_rsa.pub`; đã đổi sang `accept-new` + key `0600` |
| Secret | Secret Manager + GSA (`external-secrets-sa-*`) cho External Secrets | **chưa có OCI Vault / SecretStore**; password MySQL nằm trong tfvars, Rancher password trong `vault.yml` |
| Registry | Artifact Registry `todo-repo-dev` + cleanup policy | OCIR `todo-dev/*`, **public**, chưa có lifecycle policy |
| DB | Cloud SQL `db-f1-micro`, password trong Secret Manager | OCI MySQL MDS `MySQL.2`, private IP, backup policy mới được bật |
| IaC modules | `vpc`, `iam`, `vms`, `artifact-registry`, `secrets`, `sql` | `vcn`, `compute`, `ocir`, `mysql` (thiếu `iam`/`secrets` tương đương) |
| Terraform state | local (chưa có backend) | local (chưa có backend) — giống nhau |
| `group_vars/all.yml` | `gcp_project_id`, `gcp_region`, `gcp_sa_email`, `environment` | `env_name`, `oci_region`, `vcn_cidr`, IP/public, `ocir_*`, `infra_node_name` |
| Ansible playbooks | cùng 5 playbook, gốc của bản OCI | copy từ GCP, đã sửa firewall/host/key/label như mục 2 |

---

## 6. Lệnh tham chiếu nhanh

```bash
# Kiểm tra sau khi sửa
cd infrastructure-as-code/todo-oci
terraform fmt -check -recursive
cd environments/dev && terraform validate && terraform plan

# Ansible
cd ../../ansible
ansible all -m ping
ansible-playbook --syntax-check site.yml
ansible-playbook playbooks/k8s-setup.yml          # idempotent, changed=0

# Tiếp tục deploy
ansible-playbook playbooks/infra-node-setup.yml
ansible-playbook playbooks/external-secrets-setup.yml
ansible-playbook playbooks/argocd-setup.yml
ansible-playbook playbooks/rancher-ingress.yml
```
