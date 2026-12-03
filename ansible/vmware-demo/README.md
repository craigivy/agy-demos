# Antigravity + Ansible + VMware Demo: Offline-Verified vSphere Automation

A 10–12 minute, prompt-driven live demo showing how **Antigravity** authors, validates, and verifies production-ready, idempotent **Ansible** automation for **VMware vSphere / vCenter**—covering **IAM permissions**, **storage (datastores)**, and **virtual machine provisioning**—**with zero live VMware infrastructure required**.

> **Note:** This repository directory contains only this demo guide. All Ansible files (`ansible.cfg`, `inventory.ini`, `site.yml`, `roles/`, etc.) are generated live by Antigravity from the prompts below.

## What This Demo Showcases
- **Modular vSphere Automation:** Turning natural-language prompts into clean, reusable Ansible roles (`vmware_iam`, `vmware_storage`, `vmware_vm`) using the official `community.vmware` collection.
- **No-Lab Offline Verification:** Proving playbooks are valid and ready for a real vCenter using a layered verification pipeline:
  1. `ansible-playbook --syntax-check` & `--list-tasks --list-hosts`
  2. `ansible-lint` (FQCNs, YAML standards, idempotency, and best practices)
  3. **Live module schema validation** against the installed `community.vmware` collection via `ansible-doc -j` (catches any invalid or hallucinated parameter names/choices)
  4. **Executable pre-flight `assert` checks** (`--tags validate`) that run locally against example variables to verify role argument specs, Jinja2 expressions, and secret hygiene (`no_log: true`, env-var credentials)
- **Production Readiness:** Parameterized `defaults/main.yml`, `meta/argument_specs.yml` variable contracts, environment-based credentials (no hardcoded passwords), and full teardown support.

---

## Pre-Demo Setup (Run Once Before Presenting)

1. *(Debian/Ubuntu only)* Ensure `python3-venv` is installed:
   ```bash
   sudo apt-get update && sudo apt-get install -y python3-venv
   ```

2. Create a local Python virtual environment and install `ansible-core`, `ansible-lint`, `pyvmomi` (the VMware vSphere Python SDK), and `certifi` (CA bundle for HTTPS requests):
   ```bash
   python3 -m venv .venv
   source .venv/bin/activate
   pip install --upgrade pip ansible-core ansible-lint pyvmomi certifi
   ```

3. Install the `community.vmware` Ansible collection so `ansible-lint`, `ansible-playbook --syntax-check`, and `ansible-doc` validate against the real VMware module schemas (passing `SSL_CERT_FILE` from `certifi` avoids `CERTIFICATE_VERIFY_FAILED` errors on macOS python.org installs):
   ```bash
   SSL_CERT_FILE=$(python3 -c "import certifi; print(certifi.where())") \
     ansible-galaxy collection install community.vmware
   ```

4. Verify the toolchain is ready:
   ```bash
   ansible-playbook --version
   ansible-lint --version
   ansible-galaxy collection list community.vmware
   python3 -c "import pyVmomi; print('pyVmomi OK')"
   ```

5. Make sure your workspace only contains `README.md` and `.venv/` (see **Resetting the Demo** below if re-running).

> **Tip:** Ensure `.venv/` is ignored by git and `.ansible-lint` so linting only scans your generated Ansible project.

---

## Live Demo Script (Prompt-Driven)

### Prompt 1: Create a VMware IAM Role & Permission (~3 min)
Start by scaffolding the Ansible project and implementing vCenter RBAC-as-code (a least-privilege custom role plus a permission assignment on a target vCenter object).

Send this prompt to Antigravity:

> Create a clean, modular Ansible project in this folder for VMware vSphere automation using the `community.vmware` collection, starting with VMware IAM (custom vCenter role and permission assignment).
>
> Project structure & conventions:
> - Create `ansible.cfg`, `inventory.ini` (targeting `localhost` with `connection=local`), `group_vars/all.yml`, `site.yml`, `.ansible-lint` (excluding `.venv/`), and a `vmware_iam` role (`defaults/`, `meta/argument_specs.yml`, `tasks/`).
> - Never hardcode vCenter credentials: read `vcenter_hostname`, `vcenter_username`, `vcenter_password`, and `vcenter_validate_certs` from environment variables (`VMWARE_HOST`, `VMWARE_USER`, `VMWARE_PASSWORD`, `VMWARE_VALIDATE_CERTS`) with safe placeholder defaults for offline validation, and set `no_log: true` on tasks that pass credentials.
> - Use FQCNs for every module (`community.vmware.*`, `ansible.builtin.*`).
>
> Requirements for the `vmware_iam` role:
> - Add a pre-flight validation block tagged `validate` using `ansible.builtin.assert` to verify required vCenter, role, privilege, and principal variables are defined and non-empty.
> - Use `community.vmware.vmware_local_role_manager` to create a custom least-privilege vCenter role named `Demo-VM-Operator` with scoped privileges (e.g., `System.Anonymous`, `System.Read`, `System.View`, `VirtualMachine.Interact.PowerOn`, `VirtualMachine.Interact.PowerOff`, `VirtualMachine.Interact.Reset`, `VirtualMachine.Interact.ConsoleInteract`, `VirtualMachine.Inventory.Create`, `VirtualMachine.Config.AddNewDisk`).
> - Use `community.vmware.vmware_object_role_permission` to assign `Demo-VM-Operator` to a configurable principal (default `vsphere.local\demo-operators`, `group: true`) on a target vCenter object (default datacenter `DC-Demo`) with `recursive: true`.
>
> Offline verification (we do not have a live vCenter environment—do **not** attempt to connect to vCenter):
> - Use the `.venv` Python environment to run `ansible-playbook site.yml --syntax-check`, `ansible-playbook site.yml --list-tasks --list-hosts`, and `ansible-lint`, and fix any warnings or errors.
> - Run `ansible-playbook site.yml --tags validate` to execute the offline pre-flight assertions and confirm they pass.
> - Cross-check every parameter used in `vmware_local_role_manager` and `vmware_object_role_permission` against `ansible-doc -j` from the installed `community.vmware` collection to verify there are no invalid or deprecated options.

**Talking points while Antigravity works:**
- Antigravity scaffolds a real role layout including `meta/argument_specs.yml` for formal input validation.
- Credentials come from `VMWARE_*` environment variables with `no_log: true`—no secrets ever touch YAML.
- Even without a vCenter server, Antigravity verifies every task parameter against the live `community.vmware` module schema via `ansible-doc`.

---

### Prompt 2: Create VMware Storage (Datastore) (~3 min)
Next, extend the project with a storage role that provisions a datastore on target ESXi host(s) and verifies capacity.

Send this prompt to Antigravity:

> Add a `vmware_storage` role (`defaults/`, `meta/argument_specs.yml`, `tasks/`) and wire it into `site.yml` after `vmware_iam` to provision VMware storage.
>
> Requirements for the `vmware_storage` role:
> - Add a pre-flight validation block tagged `validate` using `ansible.builtin.assert` to verify required datastore variables (`vmware_esxi_hostname`, `vmware_datastore_name`, `vmware_datastore_type`, and type-specific NFS/VMFS parameters).
> - Use `community.vmware.vmware_host_datastore` to mount an **NFS datastore** (default `ds-demo-nfs-01`, `datastore_type: nfs`, `nfs_server: 10.10.20.10`, `nfs_path: /exports/vmware/demo`, `nfs_ro: false`, `state: present`) on the target ESXi host (`esxi01.demo.local`).
> - Also support switching to `datastore_type: vmfs` cleanly via variables (e.g., `vmware_vmfs_device_name` / `vmware_vmfs_version`) using `omit` for unused type-specific parameters so the role works for both NFS and VMFS.
> - Use `community.vmware.vmware_datastore_info` to query the datastore after creation and register its details for verification.
> - Keep `no_log: true` on tasks handling credentials and use FQCNs throughout.
>
> Offline verification (do **not** attempt to connect to vCenter):
> - Run `ansible-playbook site.yml --syntax-check`, `ansible-playbook site.yml --list-tasks`, `ansible-lint`, and `ansible-playbook site.yml --tags validate` using `.venv`, fixing any issues.
> - Verify every parameter passed to `community.vmware.vmware_host_datastore` and `community.vmware.vmware_datastore_info` against `ansible-doc -j` from the installed collection.

**Talking points while Antigravity works:**
- Point out the idiomatic Ansible `| default(omit)` pattern—one clean role supports both NFS and VMFS datastores without duplicating tasks.
- `vmware_datastore_info` is read-only and idempotent, making it ideal for post-provisioning verification in CI/CD pipelines.

---

### Prompt 3: Create a Virtual Machine (~3 min)
Now add the VM provisioning role that places a virtual machine onto the datastore from Prompt 2, with full hardware, network, and disk configuration.

Send this prompt to Antigravity:

> Add a `vmware_vm` role (`defaults/`, `meta/argument_specs.yml`, `tasks/`) and wire it into `site.yml` after `vmware_storage` to provision a virtual machine on the datastore created in the previous step.
>
> Requirements for the `vmware_vm` role:
> - Add a pre-flight validation block tagged `validate` using `ansible.builtin.assert` to verify VM name, folder, guest ID, CPU/memory bounds (e.g., `vcpus >= 1`, `memory_mb >= 1024`), disk configuration, network name, and datastore name.
> - Use `community.vmware.vmware_guest` to create a Linux VM (`vm-agy-demo-01`) with:
>   - `guest_id: ubuntu64Guest`
>   - `folder: /DC-Demo/vm/Demo`
>   - `state: poweredon`
>   - Hardware: `2` vCPUs, `4096` MB RAM, `scsi: paravirtual`, `hotadd_cpu: true`, `hotadd_memory: true`
>   - Two thin-provisioned disks placed on the datastore from `vmware_storage` (`ds-demo-nfs-01`): a `40` GB OS disk and a `20` GB data disk
>   - One `vmxnet3` NIC attached to a configurable portgroup (default `VM Network`) with `type: dhcp`
>   - Configurable `cluster` / `esxi_hostname` placement and `wait_for_ip_address: false`
> - Add a follow-up task using `community.vmware.vmware_guest_info` to collect VM facts after provisioning.
> - Keep `no_log: true` on tasks handling credentials and use FQCNs throughout.
>
> Offline verification (do **not** attempt to connect to vCenter):
> - Run `ansible-playbook site.yml --syntax-check`, `ansible-playbook site.yml --list-tasks`, `ansible-lint`, and `ansible-playbook site.yml --tags validate` using `.venv`, fixing any issues.
> - Verify every parameter passed to `community.vmware.vmware_guest` and `community.vmware.vmware_guest_info` against `ansible-doc -j` from the installed collection.

**Talking points while Antigravity works:**
- `community.vmware.vmware_guest` has dozens of nested hardware, disk, and network options—cross-checking against `ansible-doc -j` guarantees the nested dict keys (`size_gb`, `type: thin`, `datastore`, `device_type: vmxnet3`) match the exact installed collection version.
- The `vmware_vm` role reuses the datastore variable from `vmware_storage`, keeping the whole stack DRY and consistent.

---

### Prompt 4: Comprehensive Offline Verification Suite (~2 min)
Wrap up by having Antigravity run a full automated offline verification pass (and optionally add a teardown playbook) so the audience sees concrete proof the Ansible project is ready to run against a real vCenter.

Send this prompt to Antigravity:

> Create a lightweight offline verification script (`scripts/verify_offline.py`) and a matching teardown playbook (`teardown.yml` that removes the VM, datastore, and IAM permission/role in reverse order with `state: absent`), then run a complete offline verification pass using `.venv`:
>
> 1. `ansible-playbook site.yml --syntax-check` and `ansible-playbook teardown.yml --syntax-check`
> 2. `ansible-lint` across the entire project (zero errors, zero warnings)
> 3. `ansible-playbook site.yml --tags validate` (verifies all three roles' `assert` pre-flight checks and variable wiring)
> 4. Run `scripts/verify_offline.py`, which parses every `community.vmware.*` task across `roles/` and `teardown.yml` and validates each task's module name, parameter keys, required arguments, and allowed `choices` against `ansible-doc -j` from the installed `community.vmware` collection, plus checks that no hardcoded passwords exist and `no_log: true` is set on credentialed tasks.
>
> Present a concise pass/fail verification summary table at the end.

**Manual verification commands (optional, for the terminal):**
```bash
source .venv/bin/activate
ansible-playbook site.yml --syntax-check
ansible-playbook teardown.yml --syntax-check
ansible-playbook site.yml --list-tasks --list-hosts
ansible-lint
ansible-playbook site.yml --tags validate
python3 scripts/verify_offline.py
```

---

## Running Against a Real vCenter Later

When you are ready to run the generated playbooks against a real vSphere environment, export your vCenter credentials and run a dry run first:

```bash
source .venv/bin/activate

export VMWARE_HOST="vcenter.example.com"
export VMWARE_USER="administrator@vsphere.local"
export VMWARE_PASSWORD="your-vcenter-password"
export VMWARE_VALIDATE_CERTS="false" # set to true with trusted certs

# Preview changes without modifying vCenter
ansible-playbook site.yml --check --diff

# Apply (IAM role/permission -> datastore -> VM)
ansible-playbook site.yml

# Re-run to verify idempotency (expect changed=0)
ansible-playbook site.yml

# Tear down resources in reverse order (VM -> datastore -> IAM)
ansible-playbook teardown.yml
```

---

## Resetting the Demo

To wipe all generated Ansible files and reset the workspace for another run (keeping `README.md` and `.venv/`):

```bash
rm -rf ansible.cfg .ansible-lint inventory.ini group_vars site.yml teardown.yml roles scripts
```
