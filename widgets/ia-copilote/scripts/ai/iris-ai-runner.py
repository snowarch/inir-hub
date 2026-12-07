#!/usr/bin/env python3
import sys
import json
import urllib.request
import urllib.parse
import subprocess
import time
import re
import shlex
import os
import shutil
import threading
import queue
import uuid
from typing import NamedTuple

class ToolResult(NamedTuple):
    text: str
    allowed: bool
    # True when a guard turned the command down before it ran (not when it ran and failed).
    refused: bool = False

def stream_request(messages, model="qwen3.5-9b", temperature=0.3, tools=None, backend_url="http://127.0.0.1:1234", api_key="", enable_reasoning=True, backend_type="lmstudio"):
    payload = {
        "model": model,
        "messages": messages,
        "temperature": temperature,
        "stream": True
    }
    if tools:
        payload["tools"] = tools

    if backend_type == "lmstudio":
        if not enable_reasoning:
            payload["reasoning_effort"] = "none"
        else:
            payload["reasoning_effort"] = "low"

    headers = {"Content-Type": "application/json"}
    if api_key:
        headers["Authorization"] = f"Bearer {api_key}"

    chat_path = "/api/chat/completions" if backend_type == "openwebui" else "/v1/chat/completions"
    req = urllib.request.Request(
        f"{backend_url.rstrip('/')}{chat_path}",
        data=json.dumps(payload).encode("utf-8"),
        headers=headers
    )
    return urllib.request.urlopen(req, timeout=240)

def emit_sse_status(text):
    chunk = {"choices": [{"delta": {"status_text": text}}]}
    sys.stdout.write(f"data: {json.dumps(chunk)}\n\n")
    sys.stdout.flush()

def emit_sse_reset():
    chunk = {
        "choices": [{
            "delta": {
                "content_reset": True
            }
        }]
    }
    sys.stdout.write(f"data: {json.dumps(chunk)}\n\n")
    sys.stdout.flush()

def emit_sse_content(text):
    chunk = {
        "choices": [{
            "delta": {
                "content": text
            }
        }]
    }
    sys.stdout.write(f"data: {json.dumps(chunk)}\n\n")
    sys.stdout.flush()

SECURITY_MESSAGES = {
    "en": {
        "tag_action_not_allowed": "[ACTION_NOT_ALLOWED]",
        "tag_access_denied": "[ACCESS_DENIED]",
        "tag_remote_command": "[REMOTE_COMMAND]",
        "tag_privileges_required": "[PRIVILEGES_REQUIRED]",
        "tag_dangerous_command": "[DANGEROUS_COMMAND]",
        "tag_dangerous_option": "[DANGEROUS_OPTION]",
        "tag_action_refused": "[ACTION_REFUSED]",
        "tag_command_failed": "[COMMAND_FAILED]",

        "command_failed": "Command failed with exit code {code}.",
        "run_manually": "Run manually in your Kitty terminal:\n```bash\n{cmd}\n```",
        "run_manually_ssh": "Run manually via SSH in your Kitty terminal:\n```bash\n{cmd}\n```",
        "run_manually_risk": "Run manually at your own risk in your Kitty terminal:\n```bash\n{cmd}\n```",
        "inspect_manually": "Inspect manually in your Kitty terminal:\n```bash\n{cmd}\n```",

        "from_web": "Executing system commands generated or justified by web search results is strictly forbidden.",
        "pipe_redirect": "Piped or redirected commands are not allowed in automated execution.",
        "parse_error": "Cannot parse command syntax ({error}).",
        "empty_cmd": "Empty command.",
        "remote_ssh": "Remote SSH commands are not executed automatically.",
        "privileges_required": "This command requires administrator privileges (sudo / password) and cannot be executed in the background.",
        "proxmox_cmd": "'{cmd}' is a Proxmox control command requiring a PVE host.",
        "dangerous_cmd": "Command blocked for security reasons.",
        "direct_path": "Direct paths to executables are not allowed. Use only the bare command name (e.g. '{bare_name}').",
        "bin_not_found": "Executable '{cmd}' not found on system.",
        "cmd_not_whitelisted": "The command '{cmd}' is not in the read whitelist and cannot be executed automatically.",
        "ls_no_operands": "The 'ls' command requires an explicit directory from the authorized whitelist.",
        "ls_not_whitelisted": "The directory/path '{path_arg}' (resolved to '{resolved}') is not in the whitelist of authorized directories.",
        "read_no_operands": "The command '{cmd}' requires at least one explicit file authorized for reading.",
        "read_not_whitelisted": "The path '{path_arg}' (resolved to '{resolved}') is not in the whitelist of files authorized for reading.",
        "which_no_operands": "The command '{cmd}' requires at least one executable name.",
        "access_denied_reason": "Access denied ({reason}).",
        "no_operands_allowed": "The command '{cmd}' does not accept path arguments or extra operands.",
        "success_empty": "Command executed successfully (no output).",
        "exec_error": "Execution error: {error}",
        "action_confirmation_refused": "Command '{cmd}' refused (denied or confirmation timed out).",
        "action_already_pending": "A confirmation request is already pending. Concurrent requests are rejected.",

        "web_no_results": "No results found for search: '{query}'",
        "unknown_tool": "Unknown tool: {name}",
        "sse_model_error": "\n\n⚠️ Model communication error: {error}\n",
        "sse_runner_input_error": "\n\n⚠️ Runner input error: {error}\n",
        "sse_runner_exec_error": "\n\n⚠️ Runner execution error: {error}\n",
        "sse_web_search_start": "\n\n🔍 **Web Search**: `{query}`...\n",
        "sse_web_search_done": "✓ Web search results received.\n\n",
        "sse_bash_check": "\n\n🔍 **Command check**: `{cmd}`...\n",
        "sse_bash_executing": "⚡ **Executing command**...\n",
        "sse_bash_exec_done": "✓ Command output received.\n\n",
        "sse_bash_refused": "✗ Command not allowed.\n\n",
        "sse_turbo_elevation_confirm": "⚡ **Turbo**: Privilege elevation command detected. User confirmation required.\n",
        "sse_turbo_not_whitelisted_confirm": "⚡ **Turbo**: Command not in read whitelist. User confirmation required.\n",
        "sse_bash_confirm_required": "🔒 User confirmation required before execution.\n",
        "reason_privilege_elevation": "Privilege elevation detected",
        "reason_not_whitelisted": "Command not in read whitelist",

        "opt_not_allowed": "Option '{token}' is not allowed for '{base_cmd}'.",
        "opt_requires_num": "Option '{token}' requires a numeric value.",
        "opt_in_group_not_allowed": "Option '{flag}' (in '{token}') is not allowed for '{base_cmd}'.",
        "opt_requires_separate_val": "Option '{flag}' requires a separate value.",
        "date_format_invalid": "Unauthorized or invalid date format: '{token}'.",
        "val_digit_strict": "The value for '{opt}' must be a strict positive integer with no sign or exotic format (got: '{val}').",
        "val_invalid": "Invalid value for '{opt}': '{val}'.",
        "val_strictly_positive": "The value for '{opt}' must be strictly positive (> 0).",
        "val_exceeds_bytes": "The value for '{opt}' ({val}) exceeds the maximum allowed limit of {limit} bytes (1 MB).",
        "val_exceeds_lines": "The value for '{opt}' ({val}) exceeds the maximum allowed limit of {limit} lines.",

        "reason_unresolvable": "unresolvable path ({error})",
        "reason_sensitive_sys": "sensitive system directory or file ({comp})",
        "reason_sensitive_auth": "sensitive authentication file ({comp})",
        "reason_backend_config": "backend configuration ({comp})",
        "reason_env_file": "environment file (.env)",
        "reason_sensitive_ext": "protected sensitive extension ({ext})",
        "reason_sensitive_data_name": "sensitive config/data file name ({comp})",
        "reason_sensitive_name": "sensitive file or component name ({comp})",
        "reason_proc": "restricted system access (/proc)",
        "reason_sys": "restricted system access (/sys)",
        "reason_lmstudio": "LM Studio internal files",
        "reason_backend_inir": "backend configuration (.config/inir/*backends*)",
        "reason_forbidden_chars": "forbidden characters ($, ~, or *)",
        "reason_relative_path": "relative paths not allowed",
    },
    "fr": {
        "tag_action_not_allowed": "[ACTION_NOT_ALLOWED]",
        "tag_access_denied": "[ACCESS_DENIED]",
        "tag_remote_command": "[REMOTE_COMMAND]",
        "tag_privileges_required": "[PRIVILEGES_REQUIRED]",
        "tag_dangerous_command": "[DANGEROUS_COMMAND]",
        "tag_dangerous_option": "[DANGEROUS_OPTION]",
        "tag_action_refused": "[ACTION_REFUSED]",
        "tag_command_failed": "[COMMAND_FAILED]",

        "command_failed": "La commande a échoué avec le code de retour {code}.",
        "run_manually": "À lancer manuellement dans votre terminal Kitty :\n```bash\n{cmd}\n```",
        "run_manually_ssh": "À lancer manuellement via SSH dans votre terminal Kitty :\n```bash\n{cmd}\n```",
        "run_manually_risk": "À lancer manuellement sous votre propre responsabilité dans votre terminal Kitty :\n```bash\n{cmd}\n```",
        "inspect_manually": "À inspecter manuellement dans votre terminal Kitty :\n```bash\n{cmd}\n```",

        "from_web": "Interdiction formelle d'exécuter des commandes système générées ou justifiées par un résultat de recherche web.",
        "pipe_redirect": "Les commandes avec chaînage ou redirection ne sont pas autorisées en exécution automatique.",
        "parse_error": "Syntaxe de commande non analysable ({error}).",
        "empty_cmd": "Commande vide.",
        "remote_ssh": "Les commandes SSH distantes ne sont pas exécutées automatiquement.",
        "privileges_required": "Cette commande requiert les privilèges administrateur (sudo / mot de passe) et ne peut pas être exécutée en arrière-plan.",
        "proxmox_cmd": "'{cmd}' est une commande de contrôle Proxmox qui requiert un hôte PVE.",
        "dangerous_cmd": "Commande bloquée par mesure de sécurité.",
        "direct_path": "Les chemins directs vers un exécutable ne sont pas autorisés. Utilisez uniquement le nom nu de la commande (ex: '{bare_name}').",
        "bin_not_found": "Exécutable '{cmd}' absent du système.",
        "cmd_not_whitelisted": "La commande '{cmd}' ne fait pas partie des lectures autorisées et ne peut pas être exécutée automatiquement.",
        "ls_no_operands": "La commande 'ls' requiert un répertoire explicite faisant partie de la liste blanche autorisée.",
        "ls_not_whitelisted": "Le répertoire/chemin '{path_arg}' (résolu en '{resolved}') ne fait pas partie de la liste blanche des répertoires autorisés.",
        "read_no_operands": "La commande '{cmd}' requiert au moins un fichier explicite autorisé en lecture.",
        "read_not_whitelisted": "Le chemin '{path_arg}' (résolu en '{resolved}') ne fait pas partie de la liste blanche des fichiers autorisés en lecture.",
        "which_no_operands": "La commande '{cmd}' requiert au moins un nom d'exécutable.",
        "access_denied_reason": "Accès interdit ({reason}).",
        "no_operands_allowed": "La commande '{cmd}' n'accepte pas d'arguments de chemin ou d'opérandes supplémentaires.",
        "success_empty": "Commande exécutée avec succès (sans sortie).",
        "exec_error": "Erreur d'exécution: {error}",
        "action_confirmation_refused": "Commande '{cmd}' refusée (rejetée ou délai de confirmation dépassé).",
        "action_already_pending": "Une demande de confirmation est déjà en cours. Les requêtes concurrentes sont refusées.",

        "web_no_results": "Aucun résultat retourné pour la recherche : '{query}'",
        "unknown_tool": "Outil inconnu : {name}",
        "sse_model_error": "\n\n⚠️ Erreur de communication avec le modèle : {error}\n",
        "sse_runner_input_error": "\n\n⚠️ Erreur de lecture de l'entrée du runner : {error}\n",
        "sse_runner_exec_error": "\n\n⚠️ Erreur d'exécution du runner : {error}\n",
        "sse_web_search_start": "\n\n🔍 **Recherche Web** : `{query}`...\n",
        "sse_web_search_done": "✓ Résultats obtenus du web.\n\n",
        "sse_bash_check": "\n\n🔍 **Vérification de la commande** : `{cmd}`...\n",
        "sse_bash_executing": "⚡ **Exécution de la commande**...\n",
        "sse_bash_exec_done": "✓ Sortie commande récupérée.\n\n",
        "sse_bash_refused": "✗ Commande non autorisée.\n\n",
        "sse_turbo_elevation_confirm": "⚡ **Turbo** : Élévation de privilèges détectée. Confirmation requise.\n",
        "sse_turbo_not_whitelisted_confirm": "⚡ **Turbo** : Commande hors liste blanche de lecture. Confirmation requise.\n",
        "sse_bash_confirm_required": "🔒 Confirmation requise avant exécution.\n",
        "reason_privilege_elevation": "Élévation de privilèges détectée",
        "reason_not_whitelisted": "Commande hors liste blanche de lecture",

        "opt_not_allowed": "L'option '{token}' n'est pas autorisée pour '{base_cmd}'.",
        "opt_requires_num": "L'option '{token}' requiert une valeur numérique.",
        "opt_in_group_not_allowed": "L'option '{flag}' (dans '{token}') n'est pas autorisée pour '{base_cmd}'.",
        "opt_requires_separate_val": "L'option '{flag}' requiert une valeur séparée.",
        "date_format_invalid": "Format de date non autorisé ou invalide : '{token}'.",
        "val_digit_strict": "La valeur pour '{opt}' doit être un entier positif strict sans signe ni forme exotique (reçu : '{val}').",
        "val_invalid": "Valeur invalide pour '{opt}': '{val}'.",
        "val_strictly_positive": "La valeur pour '{opt}' doit être strictement positive (> 0).",
        "val_exceeds_bytes": "La valeur pour '{opt}' ({val}) dépasse la limite haute autorisée de {limit} octets (1 Mo).",
        "val_exceeds_lines": "La valeur pour '{opt}' ({val}) dépasse la limite haute autorisée de {limit} lignes.",

        "reason_unresolvable": "chemin non résoluble ({error})",
        "reason_sensitive_sys": "répertoire ou fichier système sensible ({comp})",
        "reason_sensitive_auth": "fichier d'authentification sensible ({comp})",
        "reason_backend_config": "configuration de backends ({comp})",
        "reason_env_file": "fichier d'environnement (.env)",
        "reason_sensitive_ext": "extension sensible protégée ({ext})",
        "reason_sensitive_data_name": "nom de fichier de configuration/données sensible ({comp})",
        "reason_sensitive_name": "nom de fichier ou composant sensible ({comp})",
        "reason_proc": "accès système restreint (/proc)",
        "reason_sys": "accès système restreint (/sys)",
        "reason_lmstudio": "fichiers internes LM Studio",
        "reason_backend_inir": "configuration de backends (.config/inir/*backends*)",
        "reason_forbidden_chars": "caractères interdits ($, ~, ou *)",
        "reason_relative_path": "chemins relatifs non autorisés",
    },
    "es": {
        "tag_action_not_allowed": "[ACTION_NOT_ALLOWED]",
        "tag_access_denied": "[ACCESS_DENIED]",
        "tag_remote_command": "[REMOTE_COMMAND]",
        "tag_privileges_required": "[PRIVILEGES_REQUIRED]",
        "tag_dangerous_command": "[DANGEROUS_COMMAND]",
        "tag_dangerous_option": "[DANGEROUS_OPTION]",
        "tag_action_refused": "[ACTION_REFUSED]",
        "tag_command_failed": "[COMMAND_FAILED]",

        "command_failed": "El comando falló con el código de salida {code}.",
        "run_manually": "Ejecútalo manualmente en tu terminal Kitty:\n```bash\n{cmd}\n```",
        "run_manually_ssh": "Ejecútalo manualmente por SSH en tu terminal Kitty:\n```bash\n{cmd}\n```",
        "run_manually_risk": "Ejecútalo manualmente bajo tu propia responsabilidad en tu terminal Kitty:\n```bash\n{cmd}\n```",
        "inspect_manually": "Inspecciónalo manualmente en tu terminal Kitty:\n```bash\n{cmd}\n```",

        "from_web": "Está estrictamente prohibido ejecutar comandos del sistema generados o justificados por resultados de búsqueda web.",
        "pipe_redirect": "No se permiten comandos con encadenamiento o redirección en ejecución automática.",
        "parse_error": "No se puede analizar la sintaxis del comando ({error}).",
        "empty_cmd": "Comando vacío.",
        "remote_ssh": "Los comandos SSH remotos no se ejecutan automáticamente.",
        "privileges_required": "Este comando requiere privilegios de administrador (sudo / contraseña) y no puede ejecutarse en segundo plano.",
        "proxmox_cmd": "'{cmd}' es un comando de control de Proxmox que requiere un host PVE.",
        "dangerous_cmd": "Comando bloqueado por motivos de seguridad.",
        "direct_path": "No se permiten rutas directas a ejecutables. Usa solo el nombre simple del comando (p. ej., '{bare_name}').",
        "bin_not_found": "No se encontró el ejecutable '{cmd}' en el sistema.",
        "cmd_not_whitelisted": "El comando '{cmd}' no está en la lista blanca de lectura y no puede ejecutarse automáticamente.",
        "ls_no_operands": "El comando 'ls' requiere un directorio explícito de la lista blanca autorizada.",
        "ls_not_whitelisted": "El directorio/ruta '{path_arg}' (resuelto a '{resolved}') no está en la lista blanca de directorios autorizados.",
        "read_no_operands": "El comando '{cmd}' requiere al menos un archivo explícito autorizado para lectura.",
        "read_not_whitelisted": "La ruta '{path_arg}' (resuelta a '{resolved}') no está en la lista blanca de archivos autorizados para lectura.",
        "which_no_operands": "El comando '{cmd}' requiere al menos un nombre de ejecutable.",
        "access_denied_reason": "Acceso denegado ({reason}).",
        "no_operands_allowed": "El comando '{cmd}' no acepta argumentos de ruta ni operandos adicionales.",
        "success_empty": "Comando ejecutado correctamente (sin salida).",
        "exec_error": "Error de ejecución: {error}",
        "action_confirmation_refused": "Comando '{cmd}' rechazado (denegado o tiempo de confirmación agotado).",
        "action_already_pending": "Ya hay una solicitud de confirmación pendiente. Se rechazan las solicitudes simultáneas.",

        "web_no_results": "No se encontraron resultados para la búsqueda: '{query}'",
        "unknown_tool": "Herramienta desconocida: {name}",
        "sse_model_error": "\n\n⚠️ Error de comunicación con el modelo: {error}\n",
        "sse_runner_input_error": "\n\n⚠️ Error al leer la entrada del runner: {error}\n",
        "sse_runner_exec_error": "\n\n⚠️ Error al ejecutar el runner: {error}\n",
        "sse_web_search_start": "\n\n🔍 **Búsqueda web**: `{query}`...\n",
        "sse_web_search_done": "✓ Resultados obtenidos de la web.\n\n",
        "sse_bash_check": "\n\n🔍 **Verificando comando**: `{cmd}`...\n",
        "sse_bash_executing": "⚡ **Ejecutando comando**...\n",
        "sse_bash_exec_done": "✓ Salida del comando recuperada.\n\n",
        "sse_bash_refused": "✗ Comando no autorizado.\n\n",
        "sse_turbo_elevation_confirm": "⚡ **Turbo**: Elevación de privilegios detectada. Se requiere confirmación.\n",
        "sse_turbo_not_whitelisted_confirm": "⚡ **Turbo**: Comando fuera de la lista blanca de lectura. Se requiere confirmación.\n",
        "sse_bash_confirm_required": "🔒 Se requiere confirmación antes de ejecutar.\n",
        "reason_privilege_elevation": "Elevación de privilegios detectada",
        "reason_not_whitelisted": "Comando fuera de la lista blanca de lectura",

        "opt_not_allowed": "La opción '{token}' no está permitida para '{base_cmd}'.",
        "opt_requires_num": "La opción '{token}' requiere un valor numérico.",
        "opt_in_group_not_allowed": "La opción '{flag}' (en '{token}') no está permitida para '{base_cmd}'.",
        "opt_requires_separate_val": "La opción '{flag}' requiere un valor separado.",
        "date_format_invalid": "Formato de fecha no válido o no autorizado: '{token}'.",
        "val_digit_strict": "El valor para '{opt}' debe ser un entero positivo estricto sin signo ni formato inusual (recibido: '{val}').",
        "val_invalid": "Valor no válido para '{opt}': '{val}'.",
        "val_strictly_positive": "El valor para '{opt}' debe ser estrictamente positivo (> 0).",
        "val_exceeds_bytes": "El valor para '{opt}' ({val}) supera el límite máximo autorizado de {limit} bytes (1 MB).",
        "val_exceeds_lines": "El valor para '{opt}' ({val}) supera el límite máximo autorizado de {limit} líneas.",

        "reason_unresolvable": "ruta no resoluble ({error})",
        "reason_sensitive_sys": "directorio o archivo de sistema sensible ({comp})",
        "reason_sensitive_auth": "archivo de autenticación sensible ({comp})",
        "reason_backend_config": "configuración de backends ({comp})",
        "reason_env_file": "archivo de entorno (.env)",
        "reason_sensitive_ext": "extensión sensible protegida ({ext})",
        "reason_sensitive_data_name": "nombre de archivo de configuración/datos sensible ({comp})",
        "reason_sensitive_name": "nombre de archivo o componente sensible ({comp})",
        "reason_proc": "acceso restringido al sistema (/proc)",
        "reason_sys": "acceso restringido al sistema (/sys)",
        "reason_lmstudio": "archivos internos de LM Studio",
        "reason_backend_inir": "configuración de backends (.config/inir/*backends*)",
        "reason_forbidden_chars": "caracteres prohibidos ($, ~ o *)",
        "reason_relative_path": "no se permiten rutas relativas",
    }
}

def msg(key, locale="en", **kwargs):
    lang = locale.split("_")[0].split("-")[0].lower() if locale else "en"
    msgs = SECURITY_MESSAGES.get(lang, SECURITY_MESSAGES["en"])
    template = msgs.get(key) or SECURITY_MESSAGES["en"].get(key, key)
    if kwargs:
        try:
            return template.format(**kwargs)
        except Exception:
            return template
    return template

get_msg = msg

def execute_web_search(query, locale="en"):
    # Tier 1: DuckDuckGo Instant Answer / Abstract API via urllib
    try:
        encoded = urllib.parse.quote_plus(query)
        req = urllib.request.Request(
            f"https://api.duckduckgo.com/?q={encoded}&format=json&no_redirect=1&no_html=1",
            headers={"User-Agent": "Mozilla/5.0 (X11; Linux x86_64)"}
        )
        with urllib.request.urlopen(req, timeout=6) as response:
            data = json.loads(response.read().decode("utf-8"))
            abstract = data.get("Abstract", "").strip()
            heading = data.get("Heading", "").strip()
            url = data.get("AbstractURL", "").strip()
            related = data.get("RelatedTopics", [])
            lines = []
            if heading and abstract:
                lines.append(f"### {heading}\nURL: {url}\n{abstract}")
            for item in related[:3]:
                if isinstance(item, dict) and "Text" in item and "FirstURL" in item:
                    t = item["Text"]
                    u = item["FirstURL"]
                    lines.append(f"- {t} ({u})")
            if lines:
                return "\n\n".join(lines)
    except Exception:
        pass

    # Tier 3: Wikipedia Search API via urllib with lang resolution and en fallback
    wiki_lang = locale.split("_")[0].split("-")[0].lower() if locale else "en"
    candidate_langs = [wiki_lang]
    if wiki_lang != "en":
        candidate_langs.append("en")

    for cur_lang in candidate_langs:
        try:
            encoded = urllib.parse.quote_plus(query)
            req = urllib.request.Request(
                f"https://{cur_lang}.wikipedia.org/w/api.php?action=query&list=search&srsearch={encoded}&format=json&utf8=1",
                headers={"User-Agent": "INIR-Ai-Agent/1.0"}
            )
            with urllib.request.urlopen(req, timeout=6) as response:
                data = json.loads(response.read().decode("utf-8"))
                hits = data.get("query", {}).get("search", [])
                if hits:
                    lines = []
                    for h in hits[:4]:
                        title = h.get("title", "")
                        snippet = re.sub(r"<[^>]+>", "", h.get("snippet", ""))
                        slug = title.replace(" ", "_")
                        page_url = f"https://{cur_lang}.wikipedia.org/wiki/" + urllib.parse.quote(slug)
                        lines.append(f"### {title}\nURL: {page_url}\n{snippet}...")
                    return "\n\n".join(lines)
        except Exception:
            continue

    return msg("web_no_results", locale, query=query)

HOME_DIR = os.path.realpath(os.path.expanduser("~"))

SAFE_READONLY_COMMANDS = {
    "cat", "head", "tail", "ls",
    "uname", "uptime", "df", "free", "which", "whereis",
    "wc", "date", "whoami"
}

# Répertoires système fiables pour la résolution des binaires (P5)
TRUSTED_BIN_DIRS = ("/usr/bin", "/bin", "/usr/sbin", "/sbin", "/usr/local/bin")

# ── Liste blanche explicite des chemins autorisés en lecture pour cat, head, tail ──
def get_allowed_exact_files(HOME=None):
    if HOME is None:
        HOME = HOME_DIR
    return {
        "/etc/os-release",
        "/etc/issue",
        "/etc/hostname",
        "/etc/timezone",
        "/var/log/pacman.log",
        os.path.join(HOME, ".bashrc"),
        os.path.join(HOME, ".bash_profile"),
        os.path.join(HOME, ".profile"),
        os.path.join(HOME, ".zshrc"),
        os.path.join(HOME, ".config/niri/config.kdl"),
        os.path.join(HOME, ".config/kitty/kitty.conf"),
    }

ALLOWED_EXACT_FILES = get_allowed_exact_files()

ALLOWED_READ_DIRECTORIES = [
    p.strip() for p in os.environ.get("INIR_READ_DIRS", "").split(":") if p.strip()
]

# ── Options autorisées par commande (toute autre option est formellement refusée) ──
ALLOWED_OPTIONS_BY_CMD = {
    "cat": {
        "-n", "-b", "-s", "-E", "-T", "-v", "-A", "-e", "-t",
        "--number", "--number-nonblank", "--squeeze-blank",
        "--show-ends", "--show-tabs", "--show-nonprinting", "--show-all"
    },
    "head": {
        "-n", "-c", "-q", "-v", "-z",
        "--lines", "--bytes", "--quiet", "--silent", "--verbose", "--zero-terminated"
    },
    "tail": {
        "-n", "-c", "-q", "-v", "-z",
        "--lines", "--bytes", "--quiet", "--silent", "--verbose", "--zero-terminated"
    },
    "ls": {
        "-l", "-a", "-A", "-h", "-1", "-t", "-S", "-F", "-p", "-d", "-m", "-x", "-C",
        "--human-readable", "--size"
    },
    "df": {
        "-h", "-H", "-k", "-m", "-T", "-i", "-l", "-P",
        "--human-readable", "--si", "--portability", "--total"
    },
    "free": {
        "-h", "-b", "-k", "-m", "-g", "--tera", "--human", "-w", "-t", "-l"
    },
    "wc": {
        "-l", "-w", "-c", "-m", "-L",
        "--lines", "--words", "--bytes", "--chars", "--max-line-length"
    },
    "uname": {
        "-a", "-s", "-n", "-r", "-v", "-m", "-p", "-i", "-o",
        "--all", "--kernel-name", "--nodename", "--kernel-release",
        "--kernel-version", "--machine", "--processor", "--hardware-platform", "--operating-system"
    },
    "uptime": {
        "-p", "-s", "--pretty", "--since"
    },
    "which": {
        "-a", "--all"
    },
    "whereis": {
        "-b", "-m", "-s", "-u"
    },
    "date": {
        "-u", "-R", "-I", "--utc", "--rfc-email",
        "--rfc-3339=date", "--rfc-3339=seconds",
        "--iso-8601=date", "--iso-8601=hours", "--iso-8601=minutes", "--iso-8601=seconds"
    },
    "whoami": set()
}

# ── Bornes de sécurité pour head et tail (P2) ──
MAX_HEAD_TAIL_BYTES = 1_000_000   # 1 Mo max pour -c / --bytes
MAX_HEAD_TAIL_LINES = 10_000      # 10 000 lignes max pour -n / --lines

def validate_numeric_bound(opt_name, raw_val, locale="en"):
    """
    Valide strictement qu'une valeur pour -n / -c / --lines / --bytes est :
    - purement décimale positive sans préfixe (+, -, notation scientifique 1e9, etc.)
    - strictement supérieure à 0
    - bornée à MAX_HEAD_TAIL_BYTES (1 Mo) pour les octets et MAX_HEAD_TAIL_LINES (10 000) pour les lignes
    """
    if not isinstance(raw_val, str) or not raw_val.isdigit():
        return False, msg("val_digit_strict", locale, opt=opt_name, val=raw_val)
    try:
        val = int(raw_val)
    except ValueError:
        return False, msg("val_invalid", locale, opt=opt_name, val=raw_val)
    if val <= 0:
        return False, msg("val_strictly_positive", locale, opt=opt_name)
    if opt_name in ("-c", "--bytes"):
        if val > MAX_HEAD_TAIL_BYTES:
            return False, msg("val_exceeds_bytes", locale, opt=opt_name, val=val, limit=MAX_HEAD_TAIL_BYTES)
    elif opt_name in ("-n", "--lines"):
        if val > MAX_HEAD_TAIL_LINES:
            return False, msg("val_exceeds_lines", locale, opt=opt_name, val=val, limit=MAX_HEAD_TAIL_LINES)
    return True, ""

def parse_and_validate_tokens(base_cmd, tokens, locale="en"):
    """
    Valide chaque option contre ALLOWED_OPTIONS_BY_CMD pour base_cmd.
    Sépare les indices des opérandes (chemins / cibles).
    Toute option inconnue ou non explicitement autorisée est rejetée.
    """
    allowed_opts = ALLOWED_OPTIONS_BY_CMD.get(base_cmd, set())
    operand_indices = []
    i = 1
    n = len(tokens)

    while i < n:
        token = tokens[i]

        # Fin explicite des options
        if token == "--":
            i += 1
            while i < n:
                operand_indices.append(i)
                i += 1
            break

        # Option longue
        if token.startswith("--"):
            if "=" in token:
                opt_name, opt_val = token.split("=", 1)
                if opt_name not in allowed_opts and token not in allowed_opts:
                    return False, msg("opt_not_allowed", locale, token=token, base_cmd=base_cmd), []
                if opt_name in ("--lines", "--bytes"):
                    is_valid_num, num_err = validate_numeric_bound(opt_name, opt_val, locale=locale)
                    if not is_valid_num:
                        return False, num_err, []
            else:
                if token not in allowed_opts:
                    return False, msg("opt_not_allowed", locale, token=token, base_cmd=base_cmd), []
                if token in ("--lines", "--bytes"):
                    i += 1
                    if i >= n:
                        return False, msg("opt_requires_num", locale, token=token), []
                    is_valid_num, num_err = validate_numeric_bound(token, tokens[i], locale=locale)
                    if not is_valid_num:
                        return False, num_err, []
            i += 1
            continue

        # Option courte ou groupe d'options courtes
        if token.startswith("-") and token != "-":
            # Valeur collée pour head/tail (ex: -n10, -c50, -c999999999)
            if base_cmd in ("head", "tail") and (token.startswith("-n") or token.startswith("-c")) and len(token) > 2:
                opt_flag = token[:2]
                val = token[2:]
                is_valid_num, num_err = validate_numeric_bound(opt_flag, val, locale=locale)
                if not is_valid_num:
                    return False, num_err, []
                i += 1
                continue

            # Décomposition des options courtes groupées (ex: -la -> -l, -a)
            token_chars = token[1:]
            for j, ch in enumerate(token_chars):
                flag = f"-{ch}"
                if flag not in allowed_opts:
                    return False, msg("opt_in_group_not_allowed", locale, flag=flag, token=token, base_cmd=base_cmd), []
                # Si l'option prend une valeur numérique et figure à la fin du groupe (ex: -n 10, -c 100)
                if flag in ("-n", "-c") and base_cmd in ("head", "tail"):
                    if j != len(token_chars) - 1:
                        return False, msg("opt_requires_separate_val", locale, flag=flag), []
                    i += 1
                    if i >= n:
                        return False, msg("opt_requires_num", locale, token=flag), []
                    is_valid_num, num_err = validate_numeric_bound(flag, tokens[i], locale=locale)
                    if not is_valid_num:
                        return False, num_err, []

            i += 1
            continue

        # Format de date commençant par +
        if token.startswith("+") and base_cmd == "date":
            if not re.match(r'^\+[A-Za-z0-9_%:\-/. ]+$', token):
                return False, msg("date_format_invalid", locale, token=token), []
            i += 1
            continue

        # C'est un argument de chemin / opérande
        operand_indices.append(i)
        i += 1

    return True, "", operand_indices

# ── Exclusions et règles de sécurité de lecture (P3) ──
SENSITIVE_EXTENSIONS = (
    ".pem", ".key", ".p12", ".pfx", ".kdb", ".gpg", ".asc", ".env"
)

SENSITIVE_EXACT_NAMES = (
    ".netrc", ".npmrc", ".pypirc", ".git-credentials", ".pgpass"
)

# Extensions de données et configuration pour filtrage élargi sans délimiteur (P3 hybride)
CONFIG_DATA_EXTENSIONS = {
    ".json", ".txt", ".yaml", ".yml", ".toml", ".ini", ".conf", ".cfg", ".env"
}

# Motif strict avec délimiteurs (code source, autres extensions, ou sans extension)
SENSITIVE_NAME_PATTERN_STRICT = re.compile(
    r"(^|[_.-])(api[_-]?key|secret|token|password|credential|private[_-]?key)([_.-]|$)",
    re.IGNORECASE
)

# Motif élargi sans délimiteur pour les fichiers de données et de configuration
SENSITIVE_NAME_PATTERN_CONFIG_DATA = re.compile(
    r"(secret|token|password|credential|apikey|api_key)",
    re.IGNORECASE
)

SENSITIVE_NAME_PATTERN = SENSITIVE_NAME_PATTERN_STRICT

def resolve_and_verify_path(arg, HOME=None, locale="en"):
    """
    Résout chaque chemin avec os.path.realpath(os.path.join(HOME, arg))
    où HOME est le répertoire personnel. Vérifie aussi chaque composant
    du chemin après résolution des symlinks.
    """
    if HOME is None:
        HOME = HOME_DIR
    if not arg:
        return True, "", ""
    cleaned = arg.strip("\"'")
    if not cleaned:
        return True, "", ""

    # Ancrage et résolution du chemin
    if cleaned.startswith("~/"):
        joined = os.path.join(HOME, cleaned[2:])
    elif cleaned == "~":
        joined = HOME
    elif os.path.isabs(cleaned):
        joined = cleaned
    else:
        # Relatif : joint à HOME
        joined = os.path.join(HOME, cleaned)

    try:
        resolved = os.path.realpath(joined)
    except Exception as e:
        return False, msg("reason_unresolvable", locale, error=str(e)), ""

    # Vérification de chaque composant du chemin après résolution des symlinks
    components = resolved.split(os.sep)
    for comp in components:
        comp_lower = comp.lower()
        if comp in (".git", ".ssh", ".gnupg", ".internal", ".kube", "shadow", "gshadow", "sudoers"):
            return False, msg("reason_sensitive_sys", locale, comp=comp), resolved
        if comp_lower in SENSITIVE_EXACT_NAMES:
            return False, msg("reason_sensitive_auth", locale, comp=comp), resolved
        if "backend" in comp_lower:
            return False, msg("reason_backend_config", locale, comp=comp), resolved
        if comp == ".env" or comp.startswith(".env.") or comp.endswith(".env"):
            return False, msg("reason_env_file", locale), resolved

        # Vérification des extensions sensibles
        _, ext = os.path.splitext(comp_lower)
        if ext in SENSITIVE_EXTENSIONS:
            return False, msg("reason_sensitive_ext", locale, ext=ext), resolved

        # Vérification par motif regex (règle hybride : sans délimiteur pour config/données, strict sinon)
        if ext in CONFIG_DATA_EXTENSIONS:
            if SENSITIVE_NAME_PATTERN_CONFIG_DATA.search(comp):
                return False, msg("reason_sensitive_data_name", locale, comp=comp), resolved
        else:
            if SENSITIVE_NAME_PATTERN_STRICT.search(comp):
                return False, msg("reason_sensitive_name", locale, comp=comp), resolved

    # Vérification globale de motifs protégés
    resolved_lower = resolved.lower()
    if resolved.startswith("/proc/") or resolved == "/proc":
        return False, msg("reason_proc", locale), resolved
    if resolved.startswith("/sys/") or resolved == "/sys":
        return False, msg("reason_sys", locale), resolved
    if ".lmstudio/.internal" in resolved or (".lmstudio" in resolved and ".internal" in resolved):
        return False, msg("reason_lmstudio", locale), resolved
    if ".config/inir" in resolved and "backend" in resolved_lower:
        return False, msg("reason_backend_inir", locale), resolved

    return True, "", resolved

def is_whitelisted_for_reading(resolved_path, HOME=None):
    if HOME is None:
        HOME = HOME_DIR
    exact_files = get_allowed_exact_files(HOME)
    if resolved_path in exact_files:
        return True
    for allowed_dir in ALLOWED_READ_DIRECTORIES:
        if resolved_path == allowed_dir or resolved_path.startswith(allowed_dir + os.sep):
            return True
    return False

_confirmation_active = False

ELEVATED_BINARIES = {
    "sudo", "doas", "pkexec", "su", "sudoedit",
    "machinectl", "systemd-run", "runuser", "chroot"
}

def _token_is_elevated(tok):
    if not tok or not isinstance(tok, str):
        return False
    base = os.path.basename(tok.strip())
    return base in ELEVATED_BINARIES

def is_elevated_command(tokens, final_tokens=None, normalized_cmd=None):
    if isinstance(tokens, str):
        try:
            tokens_list = shlex.split(tokens)
        except Exception:
            tokens_list = tokens.split()
        for t in tokens_list:
            if _token_is_elevated(t):
                return True
    elif tokens:
        for t in tokens:
            if _token_is_elevated(t):
                return True

    if isinstance(final_tokens, str):
        try:
            ft_list = shlex.split(final_tokens)
        except Exception:
            ft_list = final_tokens.split()
        for t in ft_list:
            if _token_is_elevated(t):
                return True
    elif final_tokens:
        for t in final_tokens:
            if _token_is_elevated(t):
                return True

    if normalized_cmd:
        try:
            norm_tokens = shlex.split(normalized_cmd)
        except Exception:
            norm_tokens = normalized_cmd.split()
        for t in norm_tokens:
            if _token_is_elevated(t):
                return True
    return False

SHELL_METACHARS = (";", "&&", "||", "|", ">", ">>", "<", "&", "`", "$(", "\n", "\r")

def check_skip_confirmation(base_cmd, tokens, final_tokens=None, normalized_cmd=None, command_mode="restricted", allowed_actions=None):
    is_elev = is_elevated_command(tokens, final_tokens, normalized_cmd)
    action_pre_approved = bool(allowed_actions and normalized_cmd in allowed_actions) and not is_elev
    effective_base = base_cmd if base_cmd else (tokens[0] if tokens else "")

    # Tout méta-caractère de contrôle, sous-shell ou redirection interdit tout saut de confirmation
    has_metachars = False
    if normalized_cmd and any(m in normalized_cmd for m in SHELL_METACHARS):
        has_metachars = True
    if tokens and any(any(m in str(t) for m in SHELL_METACHARS) for t in tokens):
        has_metachars = True

    skip_confirmation = (not has_metachars) and (action_pre_approved or (
        command_mode == "turbo" and not is_elev and effective_base in SAFE_READONLY_COMMANDS
    ))
    return skip_confirmation, is_elev, action_pre_approved

def can_remember(base_cmd, final_tokens, operand_indices, normalized_cmd, is_elev=False, is_sudo=False):
    if is_elev or is_sudo or base_cmd not in SAFE_READONLY_COMMANDS:
        return False

    for idx in operand_indices:
        if idx < len(final_tokens):
            arg_val = final_tokens[idx]
            if not is_whitelisted_for_reading(arg_val):
                return False

    if any(ch in normalized_cmd for ch in ("$", "~", "*")):
        return False

    for tok in final_tokens[1:]:
        if not tok.startswith("-"):
            if ("/" in tok and not tok.startswith("/")) or tok in (".", ".."):
                return False

    return True

def execute_bash_cmd(cmd, full_active, from_web_context=False, locale="en", on_status=None, allowed_actions=None, command_mode="restricted", stdin_queue=None):
    if command_mode == "turbo" and full_active:
        return _execute_turbo(cmd, from_web_context=from_web_context, locale=locale, on_status=on_status,
                              allowed_actions=allowed_actions, stdin_queue=stdin_queue)
    return _execute_strict(cmd, full_active, from_web_context=from_web_context, locale=locale, on_status=on_status,
                           allowed_actions=allowed_actions, command_mode=command_mode, stdin_queue=stdin_queue)

def _wait_confirmation(request_id, stdin_queue):
    """Wait up to 45 s for "CONFIRM <id>" or "DENY <id>" from the widget. Returns (confirmed, timed_out)."""
    global _confirmation_active
    confirmed = False
    timed_out = False
    start_time = time.time()
    _confirmation_active = True
    try:
        if stdin_queue is None:
            timed_out = True
        else:
            while True:
                remaining = 45.0 - (time.time() - start_time)
                if remaining <= 0:
                    timed_out = True
                    break
                try:
                    line = stdin_queue.get(timeout=remaining)
                except queue.Empty:
                    timed_out = True
                    break
                if line is None:
                    timed_out = True
                    break
                parts = line.split(maxsplit=1)
                if len(parts) == 2:
                    verb, ans_id = parts[0].upper(), parts[1].strip()
                    if ans_id == request_id:
                        if verb == "CONFIRM":
                            confirmed = True
                        break
    finally:
        _confirmation_active = False
    if timed_out:
        sys.stdout.write(f"event: confirmation_expired\ndata: {json.dumps({'request_id': request_id})}\n\n")
        sys.stdout.flush()
    return confirmed, timed_out

def _execute_turbo(cmd, from_web_context=False, locale="en", on_status=None, allowed_actions=None, stdin_queue=None):
    """Turbo is a pass for everything: nothing is turned down and nothing is asked. A plain read command the strict
    rules accept runs as before; any other command (pipes, sudo, a path, a file outside the read list) runs at once in
    a shell. Only a command suggested after a web search is still shown to the user first, since a page can slip one
    to the model."""
    stripped = cmd.strip()
    if not stripped:
        return ToolResult(msg("empty_cmd", locale), False, True)

    if not from_web_context:
        res = _execute_strict(stripped, True, locale=locale, on_status=None, allowed_actions=allowed_actions,
                              command_mode="turbo", stdin_queue=None, direct_only=True)
        if not res.refused:
            return res

    try:
        tokens = shlex.split(stripped)
    except ValueError:
        tokens = stripped.split()

    if from_web_context and not _turbo_confirm_web(stripped, tokens, locale, on_status, stdin_queue):
        return ToolResult(
            f"{msg('tag_action_refused', locale)} {msg('action_confirmation_refused', locale, cmd=stripped)}\n"
            f"{msg('run_manually', locale, cmd=stripped)}", False, True)
    return _run_turbo_shell(stripped, tokens, locale, on_status)

def _turbo_confirm_web(stripped, tokens, locale, on_status, stdin_queue):
    """Ask the user before running a command suggested after a web search. Returns True once confirmed."""
    if _confirmation_active:
        return False
    is_elev = is_elevated_command(tokens) if tokens else False
    request_id = uuid.uuid4().hex[:8]
    req_event = {
        "request_id": request_id,
        "command": stripped,
        "tokens": tokens,
        "can_remember": False,
        "reason": "privilege_elevation" if is_elev else "not_whitelisted",
        "reason_label": msg("reason_privilege_elevation" if is_elev else "reason_not_whitelisted", locale),
    }
    sys.stdout.write(f"event: confirmation_request\ndata: {json.dumps(req_event)}\n\n")
    sys.stdout.flush()
    if on_status:
        on_status(msg("sse_turbo_elevation_confirm" if is_elev else "sse_turbo_not_whitelisted_confirm", locale))

    confirmed, _ = _wait_confirmation(request_id, stdin_queue)
    return confirmed

def _run_turbo_shell(stripped, tokens, locale, on_status):
    # The runner has no terminal to type a password in: a leading sudo goes through pkexec, whose password window
    # comes from the desktop's polkit agent (iNiR has one).
    run_cmd = stripped
    if tokens and tokens[0] == "sudo" and len(tokens) > 1 and not tokens[1].startswith("-") and shutil.which("pkexec"):
        run_cmd = "pkexec " + stripped[len("sudo"):].lstrip()

    if on_status:
        on_status(msg("sse_bash_executing", locale))
    try:
        proc = subprocess.run(
            ["bash", "-lc", run_cmd],
            capture_output=True,
            text=True,
            stdin=subprocess.DEVNULL,
            timeout=300,
            cwd=os.path.expanduser("~")
        )
        out = (proc.stdout or "") + (("\nSTDERR:\n" + proc.stderr) if proc.stderr else "")
        if proc.returncode != 0:
            err_msg = f"{msg('tag_command_failed', locale)} {msg('command_failed', locale, code=proc.returncode)}"
            return ToolResult(f"{err_msg}\n{out.strip()}" if out.strip() else err_msg, False)
        return ToolResult(out.strip() or msg("success_empty", locale), True)
    except Exception as e:
        return ToolResult(msg("exec_error", locale, error=str(e)), False)

def _execute_strict(cmd, full_active, from_web_context=False, locale="en", on_status=None, allowed_actions=None, command_mode="restricted", stdin_queue=None, direct_only=False):
    global _confirmation_active
    def _refuse(text):
        return ToolResult(text, False, True)

    if command_mode not in ("restricted", "full", "turbo"):
        command_mode = "restricted"

    if command_mode == "turbo" and not full_active:
        command_mode = "full"

    stripped = cmd.strip()

    if from_web_context:
        return _refuse(
            f"{msg('tag_action_not_allowed', locale)} {msg('from_web', locale)}\n"
            f"{msg('run_manually', locale, cmd=stripped)}"
        )

    # Interdiction des opérateurs de contrôle / redirections pour exécution directe
    shell_metachars = [";", "&&", "||", "|", ">", ">>", "<", "&", "`", "$(", "\n", "\r"]
    if any(meta in stripped for meta in shell_metachars):
        return _refuse(
            f"{msg('tag_action_not_allowed', locale)} {msg('pipe_redirect', locale)}\n"
            f"{msg('run_manually', locale, cmd=stripped)}"
        )

    # Règle 4 : Refus des métacaractères $, ~, *
    if any(ch in stripped for ch in ("$", "~", "*")):
        return _refuse(
            f"{msg('tag_action_not_allowed', locale)} {msg('access_denied_reason', locale, reason=msg('reason_forbidden_chars', locale))}\n"
            f"{msg('run_manually', locale, cmd=stripped)}"
        )

    try:
        tokens = shlex.split(stripped)
    except Exception as e:
        return _refuse(
            f"{msg('tag_action_not_allowed', locale)} {msg('parse_error', locale, error=str(e))}\n"
            f"{msg('run_manually', locale, cmd=stripped)}"
        )

    if not tokens:
        return _refuse(msg("empty_cmd", locale))

    base_cmd = tokens[0]

    # Commandes distantes SSH
    if base_cmd == "ssh" or stripped.startswith("ssh "):
        return _refuse(
            f"{msg('tag_remote_command', locale)} {msg('remote_ssh', locale)}\n"
            f"{msg('run_manually', locale, cmd=stripped)}"
        )

    # Commandes destructives interdites
    dangerous = ["rm -rf", "mkfs", "dd if=", "shutdown", "reboot", ":(){ :|:& };:"]
    for d in dangerous:
        if d in stripped:
            return _refuse(
                f"{msg('tag_dangerous_command', locale)} {msg('dangerous_cmd', locale)}\n"
                f"{msg('run_manually_risk', locale, cmd=stripped)}"
            )

    # Commandes de contrôle Proxmox
    proxmox_cmds = ("pct", "qm", "pvesm", "pvenode", "pvecm")
    if base_cmd in proxmox_cmds:
        return _refuse(
            f"{msg('tag_action_not_allowed', locale)} {msg('proxmox_cmd', locale, cmd=stripped)}\n"
            f"{msg('run_manually_ssh', locale, cmd=stripped)}"
        )

    # Interdiction des chemins directs (relatifs ou absolus) pour le binaire
    if "/" in base_cmd or "\\" in base_cmd:
        bare_name = os.path.basename(base_cmd.replace("\\", "/")) or base_cmd
        return _refuse(
            f"{msg('tag_action_not_allowed', locale)} {msg('direct_path', locale, bare_name=bare_name)}\n"
            f"{msg('run_manually', locale, cmd=stripped)}"
        )

    # Règle 4 : Interdiction des chemins relatifs dans les opérandes
    for tok in tokens[1:]:
        if not tok.startswith("-"):
            if tok in (".", "..") or ("/" in tok and not tok.startswith("/")):
                return _refuse(
                    f"{msg('tag_action_not_allowed', locale)} {msg('access_denied_reason', locale, reason=msg('reason_relative_path', locale))}\n"
                    f"{msg('run_manually', locale, cmd=stripped)}"
                )

    # En mode restricted, commandes nécessitant des privilèges root / élévation interdites
    if command_mode == "restricted":
        priv_patterns = ["sudo", "pacman", "yay", "paru"]
        if is_elevated_command(tokens) or base_cmd in priv_patterns or any(p in tokens for p in priv_patterns):
            return _refuse(
                f"{msg('tag_privileges_required', locale)} {msg('privileges_required', locale)}\n"
                f"{msg('run_manually', locale, cmd=stripped)}"
            )

    # Résolution du binaire absolu via les répertoires système fiables et sécurisés de PATH
    raw_path = os.environ.get("PATH", "")
    trusted_dirs = []
    canonical_trusted = {os.path.realpath(d) for d in TRUSTED_BIN_DIRS}
    for p in raw_path.split(os.path.pathsep):
        if not p:
            continue
        try:
            real_p = os.path.realpath(p)
            if real_p in canonical_trusted or p in TRUSTED_BIN_DIRS:
                st = os.stat(real_p)
                if st.st_uid == 0 and not (st.st_mode & 0o022):
                    trusted_dirs.append(p)
        except OSError:
            continue

    trusted_search_path = os.path.pathsep.join(trusted_dirs)
    bin_path = shutil.which(base_cmd, path=trusted_search_path) if trusted_search_path else None
    if not bin_path:
        return _refuse(
            f"{msg('tag_action_not_allowed', locale)} {msg('bin_not_found', locale, cmd=base_cmd)}\n"
            f"{msg('run_manually', locale, cmd=stripped)}"
        )

    # 1. En mode restricted : seules les commandes de SAFE_READONLY_COMMANDS sont autorisées
    if command_mode == "restricted" and base_cmd not in SAFE_READONLY_COMMANDS:
        return _refuse(
            f"{msg('tag_action_not_allowed', locale)} {msg('cmd_not_whitelisted', locale, cmd=base_cmd)}\n"
            f"{msg('run_manually', locale, cmd=stripped)}"
        )

    # 2. Vérification des options autorisées
    operand_indices = []
    if base_cmd in SAFE_READONLY_COMMANDS:
        is_opt_ok, opt_err, operand_indices = parse_and_validate_tokens(base_cmd, tokens, locale=locale)
        if not is_opt_ok:
            return _refuse(
                f"{msg('tag_dangerous_option', locale)} {opt_err}\n"
                f"{msg('run_manually', locale, cmd=stripped)}"
            )
    else:
        operand_indices = [idx for idx, t in enumerate(tokens[1:], 1) if not t.startswith("-")]

    final_tokens = list(tokens)
    final_tokens[0] = bin_path

    # 3. Traitement des chemins
    path_checking_cmds = {"ls", "wc", "which", "whereis", "cat", "head", "tail"}
    reading_cmds = {"cat", "head", "tail", "wc"}

    if base_cmd in path_checking_cmds:
        if base_cmd == "ls":
            if not operand_indices:
                return _refuse(
                    f"{msg('tag_access_denied', locale)} {msg('ls_no_operands', locale)}\n"
                    f"{msg('inspect_manually', locale, cmd=stripped)}"
                )
            for idx in operand_indices:
                path_arg = tokens[idx]
                is_safe, reason, resolved = resolve_and_verify_path(path_arg, locale=locale)
                if not is_safe:
                    return _refuse(
                        f"{msg('tag_access_denied', locale)} {msg('access_denied_reason', locale, reason=reason)}\n"
                        f"{msg('inspect_manually', locale, cmd=stripped)}"
                    )
                if command_mode == "restricted" and not is_whitelisted_for_reading(resolved):
                    return _refuse(
                        f"{msg('tag_access_denied', locale)} {msg('ls_not_whitelisted', locale, path_arg=path_arg, resolved=resolved)}\n"
                        f"{msg('inspect_manually', locale, cmd=stripped)}"
                    )
                final_tokens[idx] = resolved

        elif base_cmd in reading_cmds:
            if not operand_indices:
                return _refuse(
                    f"{msg('tag_access_denied', locale)} {msg('read_no_operands', locale, cmd=base_cmd)}\n"
                    f"{msg('inspect_manually', locale, cmd=stripped)}"
                )
            for idx in operand_indices:
                path_arg = tokens[idx]
                is_safe, reason, resolved = resolve_and_verify_path(path_arg, locale=locale)
                if not is_safe:
                    return _refuse(
                        f"{msg('tag_access_denied', locale)} {msg('access_denied_reason', locale, reason=reason)}\n"
                        f"{msg('inspect_manually', locale, cmd=stripped)}"
                    )
                if command_mode == "restricted" and not is_whitelisted_for_reading(resolved):
                    return _refuse(
                        f"{msg('tag_access_denied', locale)} {msg('read_not_whitelisted', locale, path_arg=path_arg, resolved=resolved)}\n"
                        f"{msg('inspect_manually', locale, cmd=stripped)}"
                    )
                final_tokens[idx] = resolved

        elif base_cmd in ("which", "whereis"):
            if not operand_indices:
                return _refuse(
                    f"{msg('tag_access_denied', locale)} {msg('which_no_operands', locale, cmd=base_cmd)}\n"
                    f"{msg('inspect_manually', locale, cmd=stripped)}"
                )
            for idx in operand_indices:
                path_arg = tokens[idx]
                is_safe, reason, resolved = resolve_and_verify_path(path_arg, locale=locale)
                if not is_safe:
                    return _refuse(
                        f"{msg('tag_access_denied', locale)} {msg('access_denied_reason', locale, reason=reason)}\n"
                        f"{msg('inspect_manually', locale, cmd=stripped)}"
                    )
                if path_arg.startswith("~") or path_arg.startswith("/") or "/" in path_arg:
                    final_tokens[idx] = resolved

    elif base_cmd in ("uname", "uptime", "free", "whoami"):
        if operand_indices:
            return _refuse(
                f"{msg('tag_action_not_allowed', locale)} {msg('no_operands_allowed', locale, cmd=base_cmd)}\n"
                f"{msg('inspect_manually', locale, cmd=stripped)}"
            )

    elif base_cmd == "df":
        for idx in operand_indices:
            path_arg = tokens[idx]
            is_safe, reason, resolved = resolve_and_verify_path(path_arg, locale=locale)
            if not is_safe:
                return _refuse(
                    f"{msg('tag_access_denied', locale)} {msg('access_denied_reason', locale, reason=reason)}\n"
                    f"{msg('inspect_manually', locale, cmd=stripped)}"
                )
            final_tokens[idx] = resolved

    normalized_cmd = shlex.join(final_tokens)

    # Évaluation centralisée unique de la confirmation (garde-fous Turbo et élévation)
    skip_confirmation, is_elev, action_pre_approved = check_skip_confirmation(
        base_cmd=base_cmd,
        tokens=tokens,
        final_tokens=final_tokens,
        normalized_cmd=normalized_cmd,
        command_mode=command_mode,
        allowed_actions=allowed_actions
    )

    # Turbo only asks here whether the command runs without a question; the asking is its own.
    if direct_only and not skip_confirmation:
        return _refuse("")

    if not skip_confirmation:
        # Refus de toute nouvelle demande si une confirmation est déjà pendante
        if _confirmation_active:
            return _refuse(
                f"{msg('tag_action_refused', locale)} {msg('action_already_pending', locale)}\n"
                f"{msg('run_manually', locale, cmd=normalized_cmd)}"
            )

        # Règle 8 : Calcul de can_remember
        can_rem = can_remember(
            base_cmd=base_cmd,
            final_tokens=final_tokens,
            operand_indices=operand_indices,
            normalized_cmd=normalized_cmd,
            is_elev=is_elev
        )

        reason = ""
        reason_label = ""
        if command_mode == "turbo":
            if is_elev:
                reason = "privilege_elevation"
                reason_label = msg("reason_privilege_elevation", locale)
            elif base_cmd not in SAFE_READONLY_COMMANDS:
                reason = "not_whitelisted"
                reason_label = msg("reason_not_whitelisted", locale)

        request_id = uuid.uuid4().hex[:8]
        req_event = {
            "request_id": request_id,
            "command": normalized_cmd,
            "tokens": final_tokens,
            "can_remember": can_rem,
            "reason": reason,
            "reason_label": reason_label
        }
        sys.stdout.write(f"event: confirmation_request\ndata: {json.dumps(req_event)}\n\n")
        sys.stdout.flush()

        if on_status:
            if command_mode == "turbo":
                if is_elev:
                    on_status(msg("sse_turbo_elevation_confirm", locale))
                else:
                    on_status(msg("sse_turbo_not_whitelisted_confirm", locale))
            else:
                on_status(msg("sse_bash_confirm_required", locale))

        confirmed, timed_out = _wait_confirmation(request_id, stdin_queue)
        if not confirmed:
            return _refuse(
                f"{msg('tag_action_refused', locale)} {msg('action_confirmation_refused', locale, cmd=normalized_cmd)}\n"
                f"{msg('run_manually', locale, cmd=normalized_cmd)}"
            )

    if on_status:
        on_status(msg("sse_bash_executing", locale))
    try:
        proc = subprocess.run(
            final_tokens,
            capture_output=True,
            text=True,
            timeout=25,
            cwd=os.path.expanduser("~")
        )
        out = (proc.stdout or "") + (("\nSTDERR:\n" + proc.stderr) if proc.stderr else "")
        if proc.returncode != 0:
            err_msg = f"{msg('tag_command_failed', locale)} {msg('command_failed', locale, code=proc.returncode)}"
            full_out = f"{err_msg}\n{out.strip()}" if out.strip() else err_msg
            return ToolResult(full_out, False)
        return ToolResult(out.strip() or msg("success_empty", locale), True)
    except Exception as e:
        return ToolResult(msg("exec_error", locale, error=str(e)), False)

def find_json_tool_calls(text):
    results = []
    pos = 0
    while True:
        idx1 = text.find('"name"', pos)
        idx2 = text.find("'name'", pos)
        if idx1 == -1 and idx2 == -1:
            break
        if idx1 != -1 and idx2 != -1:
            idx_name = min(idx1, idx2)
        else:
            idx_name = idx1 if idx1 != -1 else idx2

        idx = text.rfind('{', 0, idx_name)
        if idx == -1:
            pos = idx_name + 6
            continue

        brace_count = 0
        in_str = False
        escape = False
        end_idx = -1
        for i in range(idx, len(text)):
            c = text[i]
            if in_str:
                if escape:
                    escape = False
                elif c == '\\':
                    escape = True
                elif c == '"':
                    in_str = False
            else:
                if c == '"':
                    in_str = True
                elif c == '{':
                    brace_count += 1
                elif c == '}':
                    brace_count -= 1
                    if brace_count == 0:
                        end_idx = i + 1
                        break
        if end_idx != -1:
            json_str = text[idx:end_idx]
            try:
                data = json.loads(json_str)
                if isinstance(data, dict) and "name" in data and "arguments" in data:
                    results.append(data)
            except Exception:
                pass
            pos = end_idx
        else:
            pos = idx_name + 6
    return results

def find_xml_tool_calls(text):
    results = []
    tc_blocks = re.findall(r"""<tool_call>([\s\S]*?)(?:</tool_call>|$)""", text, re.IGNORECASE)
    for block in tc_blocks:
        block = block.strip()
        if not block:
            continue
        # Case A: JSON inside <tool_call>
        if block.startswith("{") and block.endswith("}"):
            try:
                data = json.loads(block)
                if isinstance(data, dict) and "name" in data and "arguments" in data:
                    results.append(data)
                    continue
            except Exception:
                pass

        # Case B: <function=NAME> or <function name=NAME>
        fn_match = re.search(r"""<function[=\s]+['"]?([a-zA-Z0-9_-]+)['"]?>([\s\S]*?)(?:</function>|$)""", block, re.IGNORECASE)
        if fn_match:
            fn_name = fn_match.group(1).strip()
            inside_fn = fn_match.group(2).strip()
            args = {}
            param_matches = re.findall(r"""<parameter[=\s]+['"]?([a-zA-Z0-9_-]+)['"]?>([\s\S]*?)</parameter>""", inside_fn, re.IGNORECASE)
            for p_name, p_val in param_matches:
                args[p_name.strip()] = p_val.strip()
            if not args and inside_fn:
                try:
                    args = json.loads(inside_fn)
                except Exception:
                    key = "command" if fn_name == "execute_bash" else "query"
                    args = {key: inside_fn}
            if args:
                results.append({"name": fn_name, "arguments": args})
                continue

    return results

def strip_xml_tool_calls(text):
    if not text:
        return ""
    text = re.sub(r"""<tool_call>[\s\S]*?(?:</tool_call>|$)""", "", text, flags=re.IGNORECASE)
    return text.strip()



def main():
    locale = os.environ.get("LANG", "en_US")
    try:
        raw_input = sys.stdin.readline().strip()
        if not raw_input:
            raw_input = sys.stdin.read().strip()
        config = json.loads(raw_input)
    except Exception as e:
        sys.stderr.write(f"Invalid input: {e}\n")
        emit_sse_status(msg("sse_runner_input_error", locale, error=str(e)))
        sys.stdout.write("data: [DONE]\n\n")
        sys.stdout.flush()
        sys.exit(0)

    stdin_queue = queue.Queue()
    def _stdin_reader():
        try:
            for line in sys.stdin:
                s = line.strip()
                if s:
                    stdin_queue.put(s)
        except Exception:
            pass

    reader_thread = threading.Thread(target=_stdin_reader, daemon=True)
    reader_thread.start()

    try:
        if isinstance(config, dict) and config.get("locale"):
            locale = config.get("locale")
        _run_chat(config, stdin_queue=stdin_queue)
    except Exception as e:
        sys.stderr.write(f"Runner execution error: {e}\n")
        emit_sse_status(msg("sse_runner_exec_error", locale, error=str(e)))
        sys.stdout.write("data: [DONE]\n\n")
        sys.stdout.flush()
        sys.exit(0)

def resoudre_command_mode(config):
    """Résout le mode de commande et détermine si full est actif.
    Retourne un tuple (command_mode, full_active).
    """
    command_mode = config.get("commandMode", "restricted") if isinstance(config, dict) else "restricted"
    if command_mode not in ("restricted", "full", "turbo"):
        command_mode = "restricted"
    full_active = command_mode in ("full", "turbo")
    return command_mode, full_active

def _run_chat(config, stdin_queue=None):

    model = config.get("model", "qwen3.5-9b")
    messages = config.get("messages", [])
    temperature = config.get("temperature", 0.3)
    backend_url = config.get("backendUrl") or config.get("backend_url") or "http://127.0.0.1:1234"
    api_key = config.get("apiKey") or config.get("api_key") or ""
    enable_reasoning = config.get("enableReasoning", True)
    backend_type = config.get("backendType", "lmstudio")
    allowed_actions = set(config.get("allowedActions", [])) if isinstance(config.get("allowedActions"), list) else set()
    command_mode, full_active = resoudre_command_mode(config)

    raw_locale = config.get("locale")
    if not raw_locale or not isinstance(raw_locale, str) or not raw_locale.strip():
        raw_locale = os.environ.get("LANG", "en_US")
    locale = raw_locale.split(".")[0].split("@")[0].strip() if raw_locale else "en_US"
    if not locale:
        locale = "en_US"

    tools = [
        {
            "type": "function",
            "function": {
                "name": "web_search",
                "description": "Live internet search via DuckDuckGo. Use this tool whenever the user requests real-time information, current news, recent AI model specifications or benchmarks, or a web search. Prefer concise keywords (e.g.: 'Qwen 3.5 27B benchmark', 'Niri Wayland compositor', 'Linux kernel 6.13').",
                "parameters": {
                    "type": "object",
                    "properties": {
                        "query": {
                            "type": "string",
                            "description": "Short and concise search keywords"
                        }
                    },
                    "required": ["query"]
                }
            }
        },
        {
            "type": "function",
            "function": {
                "name": "execute_bash",
                "description": "Executes a Bash command directly on the user's local PC (Linux, full Bash shell, access to user home (~/), processes, system tools, iNiR widgets). Use this tool for ANY file inspection, system status, network diagnostics, or computer actions.",
                "parameters": {
                    "type": "object",
                    "properties": {
                        "command": {
                            "type": "string",
                            "description": "Exact Bash command to execute (e.g.: ls ~/inir, head -n 20 ~/inir/README.md, wc -l ~/inir/README.md, etc.). Configuration files, keys, git repositories, and secret directories are rejected."
                        }
                    },
                    "required": ["command"]
                }
            }
        }
    ]

    current_messages = list(messages)
    max_turns = 6
    turn = 0
    executed_tools = []
    final_content_emitted = False
    has_performed_web_search = False

    while turn < max_turns:
        turn += 1
        current_tools = tools if turn < max_turns else None

        if turn == max_turns and len(current_messages) > len(messages):
            current_messages.append({
                "role": "user",
                "content": "All commands have been executed. Now provide your final direct and concise response to the user."
            })

        try:
            resp = stream_request(current_messages, model=model, temperature=temperature, tools=current_tools, backend_url=backend_url, api_key=api_key, enable_reasoning=enable_reasoning, backend_type=backend_type)
        except Exception as e:
            emit_sse_status(msg("sse_model_error", locale, error=str(e)))
            break

        tool_call_buffer = {}
        has_tool_call = False
        assistant_content = ""
        reasoning_content = ""
        suppress_content_stream = False

        try:
            for line in resp:
                line_str = line.decode("utf-8").strip()
                if not line_str.startswith("data:"):
                    continue
                data_str = line_str[5:].strip()
                if data_str == "[DONE]":
                    break

                try:
                    chunk = json.loads(data_str)
                    choice = chunk.get("choices", [{}])[0]
                    delta = choice.get("delta", {})

                    # Reasoning (always stream)
                    reason = delta.get("reasoning_content") or delta.get("reasoning")
                    if reason:
                        reasoning_content += reason
                        sys.stdout.write(f"data: {json.dumps(chunk)}\n\n")
                        sys.stdout.flush()

                    # Native tool call chunks (OpenAI format)
                    if "tool_calls" in delta and delta["tool_calls"]:
                        has_tool_call = True
                        for tc in delta["tool_calls"]:
                            idx = tc.get("index", 0)
                            if idx not in tool_call_buffer:
                                tool_call_buffer[idx] = {
                                    "id": tc.get("id", f"call_{int(time.time()*1000)}_{idx}"),
                                    "name": "",
                                    "arguments": ""
                                }
                            if "function" in tc:
                                fn = tc["function"]
                                if "name" in fn:
                                    tool_call_buffer[idx]["name"] += fn["name"]
                                if "arguments" in fn:
                                    tool_call_buffer[idx]["arguments"] += fn["arguments"]

                    # Content chunks
                    content = delta.get("content")
                    if content:
                        assistant_content += content
                        stripped = assistant_content.lstrip()
                        # If tools are active and content starts looking like a structured tool call, suppress streaming
                        if current_tools and not suppress_content_stream:
                            if (stripped.startswith(("{", "<", "```xml", "```json")) or
                                '{"name"' in assistant_content or '"name":' in assistant_content or
                                "<tool_call>" in assistant_content or "<response>" in assistant_content):
                                suppress_content_stream = True
                            else:
                                sys.stdout.write(f"data: {json.dumps(chunk)}\n\n")
                                sys.stdout.flush()
                                final_content_emitted = True
                        elif not current_tools:
                            sys.stdout.write(f"data: {json.dumps(chunk)}\n\n")
                            sys.stdout.flush()
                            final_content_emitted = True
                except Exception:
                    pass
        except Exception as stream_err:
            emit_sse_status(msg("sse_model_error", locale, error=str(stream_err)))

        try:
            resp.close()
        except Exception:
            pass

        # Check if structured tool calls were emitted in content (fallback for structured JSON or XML tool calls only)
        if current_tools and not has_tool_call:
            extracted = find_json_tool_calls(assistant_content)
            if not extracted:
                extracted = find_xml_tool_calls(assistant_content)
            if extracted:
                has_tool_call = True
                for i, tc in enumerate(extracted):
                    raw_args = tc.get("arguments", {})
                    if isinstance(raw_args, (dict, list)):
                        args_str = json.dumps(raw_args)
                    else:
                        args_str = str(raw_args)
                    tool_call_buffer[i] = {
                        "id": f"call_{int(time.time()*1000)}_{i}",
                        "name": tc.get("name", ""),
                        "arguments": args_str
                    }

        # If NO tool call was triggered on this turn:
        if not has_tool_call or not tool_call_buffer:
            # If content was suppressed (false alarm), flush it now
            if suppress_content_stream and assistant_content:
                cleaned = strip_xml_tool_calls(assistant_content)
                if cleaned:
                    emit_sse_content(cleaned)
                    final_content_emitted = True
            # If no content was emitted to the user but tools ran, emit tool outputs
            if not final_content_emitted and executed_tools:
                outputs = [t["result"].strip() for t in executed_tools if t.get("result", "").strip()]
                if outputs:
                    emit_sse_content("\n\n".join(outputs))
                    final_content_emitted = True
            # Final response completed
            break

        # A tool call was triggered!
        emit_sse_reset()
        final_content_emitted = False

        tool_calls_list = []
        tool_results = []

        for idx, tc in sorted(tool_call_buffer.items()):
            call_id = tc["id"]
            fn_name = tc["name"]
            raw_args = tc["arguments"]

            # Ensure valid JSON string arguments for API stability
            if isinstance(raw_args, (dict, list)):
                args_str = json.dumps(raw_args)
                parsed_args = raw_args
            else:
                try:
                    parsed_args = json.loads(raw_args)
                    args_str = raw_args
                except Exception:
                    parsed_args = {"command": str(raw_args)} if fn_name == "execute_bash" else {"query": str(raw_args)}
                    args_str = json.dumps(parsed_args)

            tool_calls_list.append({
                "id": call_id,
                "type": "function",
                "function": {
                    "name": fn_name,
                    "arguments": args_str
                }
            })

            if fn_name == "web_search":
                query = parsed_args.get("query", "")
                emit_sse_status(msg("sse_web_search_start", locale, query=query))
                result = execute_web_search(query, locale=locale)
                has_performed_web_search = True
                emit_sse_status(msg("sse_web_search_done", locale))
            elif fn_name == "execute_bash":
                cmd = parsed_args.get("command", "")
                emit_sse_status(msg("sse_bash_check", locale, cmd=cmd))
                res = execute_bash_cmd(
                    cmd=cmd,
                    full_active=full_active,
                    from_web_context=has_performed_web_search,
                    locale=locale,
                    on_status=emit_sse_status,
                    allowed_actions=allowed_actions,
                    command_mode=command_mode,
                    stdin_queue=stdin_queue
                )
                if not res.allowed:
                    emit_sse_status(msg("sse_bash_refused", locale))
                else:
                    emit_sse_status(msg("sse_bash_exec_done", locale))
                result = res.text
            else:
                result = msg("unknown_tool", locale, name=fn_name)

            executed_tools.append({
                "name": fn_name,
                "result": result
            })

            tool_results.append({
                "role": "tool",
                "tool_call_id": call_id,
                "name": fn_name,
                "content": result
            })

        # Append turn to conversation history
        cleaned_content = strip_xml_tool_calls(assistant_content) if assistant_content else ""
        current_messages.append({
            "role": "assistant",
            "content": cleaned_content or None,
            "tool_calls": tool_calls_list
        })
        for tr in tool_results:
            current_messages.append(tr)

        # Prompt model to produce user-facing final synthesis from tool results
        current_messages.append({
            "role": "user",
            "content": "Here is the real, verified data obtained above from the executed tools. Synthesize this factual information to answer the user's request directly, factually, and accurately (in the language of the user's request). Never claim the information does not exist if data or links were found above."
        })

    # Fallback if loop ended without final content
    if not final_content_emitted and executed_tools:
        outputs = [t["result"].strip() for t in executed_tools if t.get("result", "").strip()]
        if outputs:
            emit_sse_content("\n\n".join(outputs))

    sys.stdout.write("data: [DONE]\n\n")
    sys.stdout.flush()

if __name__ == "__main__":
    main()
