import os


def get_version() -> dict[str, str]:
    build_sha = os.environ.get("BUILD_SHA", "dev")
    return {"version": build_sha, "commit": build_sha}
