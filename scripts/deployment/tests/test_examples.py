"""Offline checks for setup examples; no credentials required."""
from __future__ import annotations

import re
import unittest
from pathlib import Path

from deployment.models import DeploymentConfig


REPO_ROOT = Path(__file__).resolve().parents[3]


class DeploymentExampleTest(unittest.TestCase):
    def test_testnet_example_loads_with_public_parser(self) -> None:
        # Validate without resolving identities, placeholders, or artifacts.
        config = DeploymentConfig.load(
            REPO_ROOT / "deployment" / "config.testnet.json"
        )
        self.assertEqual(config.profile, "development")
        self.assertTrue(config.contracts)
        self.assertEqual(len(config.ordered_contracts()), len(config.contracts))
        for contract in config.contracts:
            with self.subTest(contract=contract.name):
                self.assertIn("${wasm_dir}", contract.artifact)
                arguments = (
                    contract.initialize_args
                    if contract.deployment_mode == "initialize"
                    else contract.constructor_args
                )
                self.assertEqual(arguments["admin"], "${admin}")


class DeploymentExampleSecretsTest(unittest.TestCase):
    """Guard example configs against realistic secrets or real identities."""

    # Assembled from parts so this file never contains a secret-shaped literal.
    SECRET_PATTERNS = (
        ("stellar secret key", re.compile(r"\bS[A-Z2-7]{55}\b")),
        ("private key block", re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----")),
        ("seed phrase", re.compile(
            r"\b(?:[a-z]{3,8}\s+){11}[a-z]{3,8}\b", re.IGNORECASE
        )),
        ("bearer token", re.compile(r"\bBearer\s+[A-Za-z0-9._\-]{16,}")),
        ("api key assignment", re.compile(
            r"(?i)\b(?:api[_-]?key|secret|password|token)\b\s*[:=]\s*"
            r"[\"']?[A-Za-z0-9._\-]{16,}"
        )),
    )
    # Public Stellar addresses are fine, but real-looking ones should be
    # replaced with clearly marked placeholders in examples.
    PUBLIC_KEY = re.compile(r"\bG[A-Z2-7]{55}\b")

    def example_configs(self) -> list[Path]:
        paths = [
            REPO_ROOT / "deployment" / "config.testnet.json",
            REPO_ROOT / "deployment" / "config.mainnet.example.json",
        ]
        paths.extend(sorted((REPO_ROOT / "deployment" / "examples").glob(
            "*/config.json"
        )))
        return [path for path in paths if path.is_file()]

    def test_example_configs_exist(self) -> None:
        found = {path.name for path in self.example_configs()}
        self.assertIn("config.testnet.json", found)
        self.assertIn("config.mainnet.example.json", found)

    def test_example_configs_contain_no_secret_like_values(self) -> None:
        for path in self.example_configs():
            text = path.read_text(encoding="utf-8")
            with self.subTest(config=path.relative_to(REPO_ROOT).as_posix()):
                for label, pattern in self.SECRET_PATTERNS:
                    self.assertIsNone(
                        pattern.search(text),
                        f"{path.name}: possible {label} found",
                    )
                self.assertIsNone(
                    self.PUBLIC_KEY.search(text),
                    f"{path.name}: real-looking public key found; "
                    "use a placeholder",
                )

    def test_example_configs_mark_placeholders(self) -> None:
        for path in self.example_configs():
            text = path.read_text(encoding="utf-8")
            with self.subTest(config=path.relative_to(REPO_ROOT).as_posix()):
                self.assertRegex(
                    text,
                    r"\$\{[A-Za-z_][A-Za-z0-9_]*\}|<[A-Za-z0-9_\- ]+>|"
                    r"REPLACE_ME|placeholder",
                    f"{path.name}: expected clearly marked placeholder values",
                )


class DockerEnvironmentExampleTest(unittest.TestCase):
    def test_example_defines_compose_interpolation_variables(self) -> None:
        example = (REPO_ROOT / ".env.docker.example").read_text(encoding="utf-8")
        defined = set(re.findall(
            r"^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=",
            example,
            re.MULTILINE,
        ))
        compose_files = sorted({
            path
            for pattern in ("docker-compose*.yml", "docker-compose*.yaml",
                            "compose*.yml", "compose*.yaml")
            for path in REPO_ROOT.glob(pattern)
        })
        self.assertTrue(compose_files, "No root compose files found")
        # Scan the interpolation syntax used in this repository, including
        # default/required forms. Escaped $$ is container-side text.
        variable = re.compile(
            r"\$(?:\{([A-Za-z_][A-Za-z0-9_]*)(?=[}:?+\-])"
            r"|([A-Za-z_][A-Za-z0-9_]*))"
        )
        for compose in compose_files:
            with self.subTest(compose=compose.name):
                text = "\n".join(
                    line for line in compose.read_text(encoding="utf-8").splitlines()
                    if not line.lstrip().startswith("#")
                ).replace("$$", "")
                referenced = {
                    braced or plain for braced, plain in variable.findall(text)
                }
                missing = sorted(referenced - defined)
                self.assertFalse(
                    missing,
                    f"{compose.name}: missing names in .env.docker.example: "
                    + ", ".join(missing),
                )


if __name__ == "__main__":
    unittest.main()
