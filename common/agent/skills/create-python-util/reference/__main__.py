import argparse
import asyncio
import logging
import os
import sys
import tempfile
from pathlib import Path

from dotenv import find_dotenv, load_dotenv

from .example_client import ExampleClient
from .types import ExampleConfig


def _load_dotenv() -> None:
    # Prefer a .env discovered from the invoking project's working directory
    # (walking up parents) over the one bundled next to this package.
    invocation_env = find_dotenv(usecwd=True)
    load_dotenv(invocation_env) if invocation_env else load_dotenv()


_load_dotenv()

# >>> EXAMPLE: replace with the util's own defaults, or delete if it has none.
_DEFAULT_SETTING = "default-value"
_DEFAULT_LIMIT = 10
# <<< EXAMPLE


def _build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="example-util",
        description="Example Util - one sentence on what the command does.",
    )

    # >>> EXAMPLE: replace with the util's real arguments. These only show the
    # patterns: a positional, an option group, and the env-var-backed default.
    parser.add_argument(
        "target",
        help="What the command operates on.",
    )

    group = parser.add_argument_group("example group")
    group.add_argument(
        "--setting",
        default=os.environ.get("EXAMPLE_SETTING", _DEFAULT_SETTING),
        help=f"Example option backed by EXAMPLE_SETTING (default: {_DEFAULT_SETTING}).",
    )
    group.add_argument(
        "--limit",
        type=int,
        default=int(os.environ.get("EXAMPLE_LIMIT", _DEFAULT_LIMIT)),
        help=f"Example typed option backed by EXAMPLE_LIMIT (default: {_DEFAULT_LIMIT}).",
    )
    # <<< EXAMPLE

    # >>> OPTIONAL: keep only if the util writes intermediate files or output.
    parser.add_argument(
        "--work-dir",
        type=Path,
        default=None,
        metavar="DIR",
        help="Working directory for intermediate files. Defaults to a system temp directory.",
    )
    parser.add_argument(
        "-o",
        "--output",
        type=Path,
        default=None,
        metavar="PATH",
        help="Output folder (default: ./<target>).",
    )
    # <<< OPTIONAL

    parser.add_argument(
        "-l",
        "--log-level",
        default="INFO",
        choices=["DEBUG", "INFO", "WARNING", "ERROR"],
        help="Logging verbosity (default: INFO).",
    )
    return parser


async def _main() -> None:
    args = _build_arg_parser().parse_args()

    logging.basicConfig(
        level=getattr(logging, args.log_level),
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )

    # >>> EXAMPLE: pattern for a required secret - read from env/.env, fail loudly.
    # Delete if the util needs no secret.
    secret = os.environ.get("EXAMPLE_SECRET")
    if not secret:
        print("error: EXAMPLE_SECRET is not set (environment or .env).", file=sys.stderr)
        sys.exit(1)
    # <<< EXAMPLE

    # >>> EXAMPLE: replace with the util's real wiring and work.
    config = ExampleConfig(setting=args.setting, limit=args.limit)
    client = ExampleClient(config=config, secret=secret)

    work_dir_ctx = (
        tempfile.TemporaryDirectory() if args.work_dir is None else _nullctx(args.work_dir)
    )

    with work_dir_ctx as work_dir_str:
        work_dir = Path(work_dir_str)
        try:
            print(f"\nProcessing {args.target} ...")
            try:
                result = await client.process(target=args.target, work_dir=work_dir)
            except Exception as exc:
                print(f"error: processing failed: {exc}", file=sys.stderr)
                sys.exit(1)

            output_path = args.output or Path(args.target)
            output_path.mkdir(parents=True, exist_ok=True)
            (output_path / "result.json").write_text(
                result.model_dump_json(indent=2), encoding="utf-8"
            )
            print(f"Result written to {output_path}.")
        finally:
            await client.close()
    # <<< EXAMPLE


class _nullctx:
    """Context manager wrapping an existing path (no cleanup)."""

    def __init__(self, path: Path) -> None:
        self._path = path

    def __enter__(self) -> str:
        self._path.mkdir(parents=True, exist_ok=True)
        return str(self._path)

    def __exit__(self, *_: object) -> None:
        pass


def main() -> None:
    asyncio.run(_main())


if __name__ == "__main__":
    main()
