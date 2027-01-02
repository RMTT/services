# Agent Guidelines

Welcome to the infrastructure configuration repository. This project manages Kubernetes workloads via FluxCD, Terraform DNS/tunnel configuration, and NixOS hosts via Colmena.

## 1. Kubernetes Services

Tip: When manipulating the Kubernetes cluster, you must get permission from the user first. For sensitive data, put it into `values.yaml` and encrypt it with sops.

### Structure

The `kubernetes/apps/` directory uses a base/cluster split:

- `kubernetes/apps/base/<app>/` — app definitions (namespace, HelmRelease, database, ingress), shared and reusable across clusters.
- `kubernetes/apps/<cluster>/kustomization.yaml` — selects which base apps are deployed to that cluster by referencing `../base/<app>`. For example, `kubernetes/apps/public/` lists the apps deployed to the `public` cluster. Each cluster's Flux `Kustomization` (in `kubernetes/clusters/<cluster>/`) syncs the corresponding `kubernetes/apps/<cluster>/` path with `prune: true`.

### Adding a Service

1. Create a subdirectory under `kubernetes/apps/base/`.
2. Include a `README.md` documenting the service.
3. Always add a `nodeSelector` for application deployments.
4. Remind the user to update traefik and DNS.
5. When creating a `HelmRelease`, use the app folder name as both the release name and the namespace.
6. For `valuesFrom` in a `HelmRelease`, use `helm-values` as the name for the referenced `Secret` or `ConfigMap`.
7. Enable the app on a cluster by adding `- ../base/<app>` to `kubernetes/apps/<cluster>/kustomization.yaml`. An app is not deployed anywhere until it is listed in a cluster.
8. Add the new app's namespace to `telegram-alert.spec.eventSources` in `kubernetes/infra/base/flux-system/notifications.yaml` to ensure Flux alerts monitor the new service.

### Protecting Persistent Data Across App Removal

When an app is removed from Git (e.g. commented out in `kubernetes/apps/public/kustomization.yaml`), the parent `Kustomization` (`prune: true`) deletes every resource in the build output. **Deleting a Namespace cascades — Kubernetes wipes every resource inside it, bypassing all Helm and operator-level annotations.** To protect data across app removal, two layers are required:

**Layer 1 — Namespace** (always): add to `namespace.yaml`:

```yaml
metadata:
  annotations:
    kustomize.toolkit.fluxcd.io/prune: disabled
```

This stops the kustomize-controller from pruning the Namespace, preventing the cascade. The annotation is effective here because the kustomize-controller manages the Namespace directly (it is in the build output).

**Layer 2 — data resources**: the annotation depends on which controller manages the resource:

| Resource | Managed by | Annotation | Where to add it |
|----------|-----------|------------|-----------------|
| PVC (Helm chart) | helm-controller | `helm.sh/resource-policy: keep` | chart PVC template |
| PVC (Kustomization) | kustomize-controller | `kustomize.toolkit.fluxcd.io/prune: disabled` | the PVC manifest |
| CNPG `Cluster` + `ScheduledBackup` | kustomize-controller | `kustomize.toolkit.fluxcd.io/prune: disabled` | `db.yaml` |

> **Pitfall:** Do NOT put `kustomize.toolkit.fluxcd.io/prune: disabled` on a Helm-created PVC. The kustomize-controller does not track it (Helm created it), so the annotation is inert there. Only `helm.sh/resource-policy: keep` works for Helm PVCs, and it only protects against `helm uninstall` — which is why the Namespace (Layer 1) must also be protected.

### CloudNative-PG Databases

When creating a PostgreSQL database, use cloudnative-pg and ensure a scheduled backup for the cluster is created by default:

- Schedule the backup at 2am and keep 7 days of data.
- Enable WAL archiving.
- Create a secret named `cnpg-s3` for the S3 credentials (with keys `cnpg-s3-id`, `cnpg-s3-key`, and `region`) in the file `cnpg-s3.yaml`.
- Reference the shared `postgresql-system-trixie` `ClusterImageCatalog` via `spec.imageCatalogRef` (do not set `spec.imageName`, as CNPG enforces mutual exclusivity).
- Protect the `Cluster` and `ScheduledBackup` with `kustomize.toolkit.fluxcd.io/prune: disabled` (see [Protecting Persistent Data](#protecting-persistent-data-across-app-removal)).

## 2. Custom Helm Charts

When creating or modifying custom Helm charts in the `kubernetes/charts/` directory:

- **Image Repositories**: Hardcode the image repository directly in the template manifest (e.g. `deployment.yaml` or `daemonset.yaml`), instead of parameterizing it in `values.yaml`.
- **Image Tags**: Use the chart's `appVersion` from `Chart.yaml` as the container image tag via `{{ .Chart.AppVersion }}` in the template. Do not define or use an `image.tag` value in `values.yaml`.
- **Renovate Annotations**: Place a `# renovate: datasource=docker depName=<image-repo>` comment directly above `appVersion` in `Chart.yaml` so Renovate tracks and updates the container image tag automatically.

## 3. NixOS Infrastructure

The `nixos/` directory manages the `oracle` and `kube-runner` NixOS hosts using Nix Flakes and [Colmena](https://github.com/nix-community/colmena):

- `nixos/default.nix` — Colmena hive definition (`oracle`, `kube-runner`), also exported as `nixosConfigurations`.
- `nixos/hosts/<host>/` — host configuration, host-specific modules (e.g., `oracle`'s `dns.nix`), and host-scoped `sops-nix` secrets (`oracle`, `kube-runner`).
- `nixos/modules/` — shared NixOS modules (`base`, `networking`, `tailscale`, `k3s`, `alloy`).

### Deployment & Validation

- Deploy all hosts (skipping key upload, no YubiKey needed): `colmena apply --no-keys`
- Deploy one host: `colmena apply --no-keys --on oracle` (or `kube-runner`)
- Bootstrap or rotate `/var/lib/sops-nix/key.txt` on hosts: `colmena upload-keys` (or `--on <host>`) — uses `.bin/colmena-sops-key` to decrypt host keys from `secrets/age-keys.yaml`
- Build without activating: `colmena build`
- Evaluate a host closure: `nix eval .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath --raw`
- Secrets are encrypted with `sops-nix` (binary format under `nixos/**/secrets/`). Never decrypt or commit plaintext secrets.

### Key Distribution

- Per-case post-quantum (`age1pq1...`) private keys (`flux-public`, `nixos-oracle`, `nixos-kube-runner`, `terraform`) are escrowed in `secrets/age-keys.yaml` (encrypted to the admin YubiKeys) for host provisioning (`colmena upload-keys`) and recovery.
- Workload secrets under `terraform/`, `kubernetes/secrets/`, and `nixos/` are encrypted to their corresponding per-case PQC key(s) **and** the admin YubiKeys (`*admin-yk-23191664`, `*admin-yk-16808981`), so `sops` and `terraform` work directly with `SOPS_AGE_KEY_CMD="age-plugin-yubikey --identity"`.

