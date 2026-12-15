"""Read-only Simulink package v1 checks shared by the PowerShell entry points."""
import base64
import json
from pathlib import Path, PureWindowsPath
import re
import sys

try:
    import yaml
except ImportError:
    sys.exit("Simulink package validation requires Python 3 with PyYAML.")

SCHEMA = "obsidian-simulink-package/v1"
TYPES = {
    "package_status": str, "source_path": str, "source_file": str,
    "processing_depth": list, "screenshots_requested": list,
    "simulation_requested": bool, "simulation_executed": bool, "simulation_status": str,
    "required_files": list, "conditional_artifacts": dict, "artifact_status": dict,
    "missing_files": list, "known_issues": list,
}
STATUSES = ("complete", "degraded", "incomplete", "contract-mismatch")
RUN_STATES = {(False, False, "not-requested"), (True, False, "blocked"),
              (True, True, "passed"), (True, True, "failed")}


class PackageLoader(yaml.SafeLoader):
    """Never let duplicate keys or aliases hide a declared artifact."""
    def compose_node(self, parent, index):
        if self.check_event(yaml.AliasEvent):
            raise ValueError("YAML aliases are unsupported")
        return super().compose_node(parent, index)

    def construct_mapping(self, node, deep=False):
        if not isinstance(node, yaml.MappingNode):
            raise ValueError("Expected a YAML mapping")
        values = {}
        for key, value in node.value:
            name = self.construct_object(key, deep=deep)
            if not isinstance(name, str) or name in values:
                raise ValueError(f"Non-string or duplicate key at line {key.start_mark.line + 1}")
            values[name] = self.construct_object(value, deep=deep)
        return values


def read_metadata(path):
    text = path.read_text(encoding="utf-8-sig")
    parts = re.split(r"(?m)^---[ \t]*$", text, maxsplit=2)
    if len(parts) != 3 or parts[0].strip():
        raise ValueError("Missing metadata frontmatter delimiters")
    data = yaml.load(parts[1], Loader=PackageLoader)
    if not isinstance(data, dict):
        raise ValueError("Expected a frontmatter mapping")
    return data, parts[2]


def local_path(root, name):
    rel = PureWindowsPath(name)
    if rel.anchor or ".." in rel.parts or not rel.parts or ":" in name or "\0" in name:
        raise ValueError("Invalid relative path")
    path = root.joinpath(*rel.parts)
    resolved = path.resolve()
    if resolved == root or root not in resolved.parents:
        raise ValueError("Path outside package")
    return path


def nonempty(path):
    if path.is_dir():
        return any(f.is_file() for f in path.rglob("*"))
    return path.is_file() and path.stat().st_size > 0


def has_reason(text, name, state):
    # Match one statement or table row. Never borrow a reason from another artifact.
    status = r"\bskipped\b|跳过|未请求|未确认" if state == "skipped" else r"\bfailed\b|失败|错误|阻断"
    reason = r"because|since|due to|not (?:requested|found|referenced|confirmed)|no (?:direct|external)|out of scope|unavailable|unsupported|blocked|原因|由于|因为|未请求|未确认|未发现|没有|未引用|阻断|范围|风险|无法"
    target = re.compile(r"(?<![\w./-])" + re.escape(name) + r"(?![\w./-])", re.I)
    for line in re.split(r"[\n;；]", text):
        if not target.search(line):
            continue
        if "|" in line:
            cells = [v.strip().strip("`") for v in line.strip().strip("|").split("|")]
            if len(cells) == 3 and cells[0] == name and cells[1] == state and cells[2].strip():
                return True
        detail = target.sub("", line)
        if re.search(r"[\w/-]+\.(?:md|png|json|mat|csv)\b", detail, re.I):
            continue
        if re.search(status, detail, re.I) and re.search(reason, detail, re.I):
            return True
    return False


def screenshot_reasons(package, states):
    """Older exports identify screenshots by subsystem in checks.md."""
    if states.get("dependency_facts.json") != "generated" or not any(v != "generated" for v in states.values()):
        return set()
    try:
        facts = json.loads(local_path(package, "dependency_facts.json").read_text(encoding="utf-8-sig"))
        rows = facts.get("screenshots") if isinstance(facts, dict) else None
        if not isinstance(rows, list):
            return set()
        return {(row["path"], row["status"]) for row in rows
                if isinstance(row, dict) and isinstance(row.get("path"), str)
                and row["path"].lower().endswith(".png") and row.get("status") in ("skipped", "failed")
                and isinstance(row.get("reason"), str) and row["reason"].strip()}
    except (OSError, ValueError, RecursionError):
        return set()


def validate(package, vault):
    issues = []
    result = dict(PackagePath=str(package), MetadataParseStatus="parsed", SchemaVersion=None,
                  DeclaredStatus=None, ContentStatus=None, ComputedStatus=None,
                  StatusConsistent=False, SourcePath=None, SourceFile=None, SourceVerified=False,
                  SimulationRequested=None, SimulationExecuted=None, SimulationStatus=None,
                  SimulationTupleValid=False, RequiredFilesMissing=[], GeneratedFilesMissing=[],
                  MissingFilesDeclared=[], FailedArtifacts=[], ConditionalArtifactIssues=[],
                  ContractIssues=[], PendingVerification=[], ConditionalCount=0, CheckedArtifacts=[],
                  BlockImport=True, RequiresExplicitConfirmation=False, Findings=issues)

    def report(rule, message, severity="P2", *, pending=False, contract=True):
        issues.append(dict(rule_id="SIM-" + rule, severity=severity, evidence=message,
                           finding_type="pending_verification" if pending else "defect"))
        if pending:
            result["PendingVerification"].append(message)
        elif contract:
            result["ContractIssues"].append(message)
        if rule.startswith(("ARTIFACT-", "SKIPPED-", "GENERATED-")):
            result["ConditionalArtifactIssues"].append(message)

    try:
        path = local_path(package, "metadata.md")
        data, body = read_metadata(path)
    except FileNotFoundError:
        result.update(MetadataParseStatus="missing", RequiredFilesMissing=["metadata.md"],
                      ContentStatus="contract-mismatch", ComputedStatus="contract-mismatch")
        report("METADATA-MISSING", "Missing metadata.md")
        return result
    except (yaml.YAMLError, ValueError, OSError, RecursionError, OverflowError) as exc:
        result["MetadataParseStatus"] = "failed"
        report("METADATA-PARSE-FAILED", str(exc), pending=True)
        return result

    schema = data.get("schema_version")
    if isinstance(schema, str):
        result["SchemaVersion"] = schema
    if isinstance(data.get("package_status"), str):
        result["DeclaredStatus"] = data["package_status"]
    if schema != SCHEMA:
        report("UNSUPPORTED-SCHEMA", f"Missing or unsupported schema: {schema!r}", "P3", pending=True)
        return result
    if data.get("artifact_type") != "simulink-model":
        report("CONTRACT-FIELD-INVALID", "Expected artifact_type: simulink-model")

    valid = {}
    for key, kind in TYPES.items():
        value = data.get(key)
        if key not in data:
            report("CONTRACT-FIELD-MISSING", f"Required v1 contract field is missing: {key}.")
        elif (type(value) is not kind or (kind is str and not value.strip())
              or (kind is list and any(not isinstance(v, str) or not v.strip() for v in value))
              or (kind is dict and any(not k.strip() or not isinstance(v, str) or not v.strip()
                                       for k, v in value.items()))):
            report("CONTRACT-FIELD-INVALID", f"Invalid field type or entry: {key}.")
        else:
            valid[key] = value

    source, filename = valid.get("source_path"), valid.get("source_file")
    result.update(SourcePath=source, SourceFile=filename)
    if source and filename:
        try:
            if not source.startswith("raw/"):
                raise ValueError("Invalid raw path")
            raw = (vault / "raw").resolve() if vault else Path.cwd().resolve()
            path = local_path(raw, source[4:])
            if path.name != filename:
                report("SOURCE-FILE-MISMATCH", f"source_file does not match {source}", "P0")
            elif not vault:
                report("SOURCE-UNVERIFIED", "Supply -VaultRoot to verify source identity.", pending=True)
            elif not path.is_file():
                report("SOURCE-MISSING", f"Missing raw file: {source}", "P0")
            else:
                result["SourceVerified"] = True
        except (ValueError, OSError):
            report("SOURCE-PATH-INVALID", f"Invalid raw source path: {source}", "P0")

    run = tuple(valid.get(k) for k in ("simulation_requested", "simulation_executed", "simulation_status"))
    result.update(SimulationRequested=run[0], SimulationExecuted=run[1],
                  SimulationStatus=run[2], SimulationTupleValid=run in RUN_STATES)
    if None not in run and run not in RUN_STATES:
        report("SIMULATION-STATE-INCONSISTENT", f"Invalid simulation tuple: {run}", "P1" if run[2] == "passed" else "P2")

    required = valid.get("required_files", [])
    if "required_files" in valid and not required:
        report("CONTRACT-FIELD-INVALID", "required_files cannot be empty.")
    if data.get("generated_by") == "obsidian-simulink-extract" and required:
        core = {"metadata.md", "full.md", "model_overview.md", "dependencies.md", "checks.md"}
        for absent in sorted(core.difference(required)):
            report("CONTRACT-FIELD-INVALID", f"Extractor omitted a core required_files entry: {absent}")
    declared_missing = valid.get("missing_files", [])
    result["MissingFilesDeclared"] = declared_missing
    for name in dict.fromkeys(required + declared_missing):
        try:
            path = local_path(package, name)
            if name in required and not (path.is_file() and path.stat().st_size):
                result["RequiredFilesMissing"].append(name)
                report("REQUIRED-MISSING", f"Required file missing or empty: {name}", "P1", contract=False)
        except (ValueError, OSError):
            report("ARTIFACT-PATH-INVALID", f"Invalid required or missing path: {name}", "P1")

    conditions = valid.get("conditional_artifacts", {})
    states = valid.get("artifact_status", {})
    if run[1] is True and ("run_report.md" not in conditions or states.get("run_report.md") != "generated"):
        report("RUN-REPORT-UNDECLARED", "An executed simulation requires run_report.md as a generated conditional artifact.", "P1")
    result["ConditionalCount"] = len(conditions)
    reasons = [body, *valid.get("known_issues", [])]
    try:
        checks = local_path(package, "checks.md")
        if checks.is_file():
            reasons.append(checks.read_text(encoding="utf-8-sig"))
    except (ValueError, OSError) as exc:
        report("CHECKS-UNREADABLE", str(exc), pending=True)
    explanation = "\n".join(reasons)
    screenshots = screenshot_reasons(package, states)
    for name in sorted(conditions.keys() | states.keys()):
        if name not in conditions or name not in states:
            report("ARTIFACT-DECLARATION-MISMATCH", f"Unpaired conditional artifact: {name}")
            continue
        state = states[name]
        if state not in ("generated", "skipped", "failed"):
            report("ARTIFACT-STATUS-UNSUPPORTED", f"Invalid artifact status for {name}: {state}")
            continue
        try:
            path = local_path(package, name)
            if state == "generated" and (not nonempty(path) or (name == "run_report.md" and not path.is_file())):
                result["GeneratedFilesMissing"].append(name)
                report("GENERATED-MISSING", f"Generated artifact missing or empty: {name}", "P1", contract=False)
            if state == "skipped" and path.exists():
                report("SKIPPED-PRESENT", f"Skipped artifact exists: {name}")
            result["CheckedArtifacts"].append(name)
        except (ValueError, OSError):
            report("ARTIFACT-PATH-INVALID", f"Invalid conditional path: {name}", "P1")
            continue
        if state == "failed":
            result["FailedArtifacts"].append(name)
        if state != "generated" and (name, state) not in screenshots and not has_reason(explanation, name, state):
            report("ARTIFACT-REASON-UNVERIFIED", f"Verify the {state} reason for {name}.", pending=True)

    missing = set(result["RequiredFilesMissing"] + result["GeneratedFilesMissing"])
    delta = missing.symmetric_difference(declared_missing)
    if delta and "missing_files" in valid:
        report("MISSING-FILES-MISMATCH", "Reconcile missing_files: " + ", ".join(sorted(delta)), contract=False)
    declared = result["DeclaredStatus"]
    if "package_status" in valid and declared not in STATUSES:
        report("PACKAGE-STATUS-UNSUPPORTED", f"Unsupported package_status: {declared}")
    if result["ContractIssues"]:
        content = "contract-mismatch"
    elif missing or declared_missing:
        content = "incomplete"
    elif result["FailedArtifacts"]:
        content = "degraded"
    else:
        content = "complete"

    # Missing status already has its own finding. Keep the underlying failure visible.
    if declared in STATUSES and declared != content:
        report("PACKAGE-STATUS-MISMATCH", f"Declared {declared}, calculated {content}.")
    effective = content if declared == content else "contract-mismatch"
    result.update(ContentStatus=content, ComputedStatus=effective, StatusConsistent=declared == content,
                  BlockImport=effective in ("incomplete", "contract-mismatch") or bool(result["PendingVerification"]),
                  RequiresExplicitConfirmation=effective == "degraded")
    return result


if __name__ == "__main__":
    request = json.loads(base64.b64decode(sys.stdin.buffer.read()))
    root = Path(request["VaultRoot"]).resolve() if request["VaultRoot"] else None
    results = [validate(Path(item).resolve(), root) for item in request["PackagePath"]]
    print(json.dumps({"results": results}, ensure_ascii=True))
