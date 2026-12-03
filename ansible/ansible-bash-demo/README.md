# Antigravity + Ansible Demo: Bash Script → Idempotent Ansible Role

A straightforward, zero-cloud, 5–7 minute live demo showing how **Antigravity** converts a messy legacy bash script into a clean, linted, idempotent Ansible role and verifies it end-to-end.

## What This Demo Showcases
- **Code modernization:** Refactoring imperative bash into declarative Ansible (`defaults/`, `tasks/`, `templates/`, `handlers/`).
- **Agentic verification:** Running `ansible-playbook --syntax-check`, `ansible-lint`, and `--check --diff`, then fixing issues automatically.
- **Idempotency proof:** Running the playbook twice against `localhost` and observing `changed=0` on the second run.

---

## Pre-Demo Setup (Run Once Before Presenting)

1. *(Debian/Ubuntu only)* Ensure `python3-venv` is installed:
   ```bash
   sudo apt-get update && sudo apt-get install -y python3-venv
   ```

2. Create a local Python virtual environment and install `ansible-core` and `ansible-lint`:
   ```bash
   python3 -m venv .venv
   source .venv/bin/activate
   pip install --upgrade pip ansible-core ansible-lint
   ```

3. Verify the tools are available:
   ```bash
   ansible-playbook --version
   ansible-lint --version
   ```

4. Make sure your workspace only contains `README.md`, `legacy_setup.sh`, and `.venv/` (see **Resetting the Demo** below if you are re-running).

> **Tip:** Add `.venv/` to a `.gitignore` if you turn this folder into a git repo so `ansible-lint` ignores virtual environment files.

---

## Live Demo Script (Step-by-Step)

### Step 1: Show the "Before" (~1 min)
Open `legacy_setup.sh` and point out a few classic bash automation headaches:
- Hardcoded variables (`APP_NAME`, `APP_ENV`, `APP_PORT`, `APP_DIR`).
- Inline heredocs (`cat <<EOF`) instead of reusable templates.
- Non-idempotent patterns (appending with `>>`, unconditionally reloading the service and rewriting `reload.log` on every run).

---

### Step 2: Ask Antigravity to Convert It (~2 min)
Send this prompt to Antigravity:

> Convert `legacy_setup.sh` into a clean, idempotent Ansible project targeting `localhost` (`connection: local`).
>
> Requirements:
> - Create `ansible.cfg`, `inventory.ini`, `site.yml`, and a `webapp` role (`defaults/`, `tasks/`, `templates/`, `handlers/`).
> - Move hardcoded values into `roles/webapp/defaults/main.yml`.
> - Convert `app.conf` and `index.html` into Jinja2 templates (`.j2`) and fix the non-idempotent config append.
> - Replace the unconditional reload with an Ansible handler that only triggers when `app.conf` or `index.html` changes.
> - Use the `.venv` Python environment to run `ansible-playbook --syntax-check` and `ansible-lint`, and fix any warnings.

**Talking points while Antigravity works:**
- It doesn't just dump YAML—it scaffolds standard Ansible role layout, extracts Jinja2 templates, and wires up `notify` handlers.
- It executes `ansible-lint` directly in the terminal and self-corrects any style or FQCN (`ansible.builtin.*`) warnings.

---

### Step 3: Dry Run (`--check --diff`) & Apply (~1.5 min)
Ask Antigravity (or run in the terminal):

> Run `site.yml` with `--check --diff` first to preview the changes, then apply it.

```bash
source .venv/bin/activate
ansible-playbook site.yml --check --diff
ansible-playbook site.yml
```

**Point out to the audience:**
- `--check --diff` previews every directory and templated file before touching the system.
- On the first real run, tasks report `changed` and the reload handler fires once.

---

### Step 4: Prove Idempotency — The Finale (~1 min)
Run the playbook a second time:

```bash
ansible-playbook site.yml
```

**Point out to the audience:**
- Every task reports `ok` with **`changed=0`**.
- The reload handler does **not** run because nothing changed—unlike `legacy_setup.sh`.

---

### Bonus Step (Optional, ~1 min): Parameterized Override
Show how easy it is to change configuration cleanly with extra vars:

```bash
ansible-playbook site.yml -e app_port=9090 -e app_env=staging --diff
```

**Point out:**
- Only the templated files (`app.conf`, `index.html`) change, the exact diff is shown, and the reload handler triggers automatically.

---

## Running and Serving the Site

The Ansible role deploys static files to `/tmp/demo-webapp/public/` and logs simulated reloads to `/tmp/demo-webapp/logs/reload.log`; it does not start a web server process on its own.

### Serve the site locally
Serve `/tmp/demo-webapp/public` using Python's built-in HTTP server (matching `webapp_port` in `roles/webapp/defaults/main.yml`):

```bash
python3 -m http.server 8080 --directory /tmp/demo-webapp/public
```

Then open **http://localhost:8080** in your browser (or run `curl http://localhost:8080`).

### Update or revert configuration via Ansible
```bash
source .venv/bin/activate

# Override defaults (updates app.conf and index.html and triggers the reload handler)
ansible-playbook site.yml -e webapp_port=9090 -e webapp_env=staging --diff

# Serve the updated staging site on the new port
python3 -m http.server 9090 --directory /tmp/demo-webapp/public

# Revert back to defaults (production / 8080)
ansible-playbook site.yml --diff
```

---

## Resetting the Demo
To wipe generated files and reset the workspace for another run (keeping `.venv/`, `README.md`, and `legacy_setup.sh`):

```bash
rm -rf ansible.cfg inventory.ini site.yml roles /tmp/demo-webapp
```

