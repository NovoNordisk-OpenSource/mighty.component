# mighty_repo suggests github:: for bare GitHub-like specs

    Code
      mighty_repo(spec = "owner/repo/subdir@main")
    Condition
      Error in `mighty_repo()`:
      ! Spec "owner/repo/subdir@main" can't be used as a local repo.
      i Did you mean "github::owner/repo/subdir@main"?
      Caused by error in `mighty_repo_local()`:
      ! <mighty.component::mighty_repo_local> object is invalid:
      - Directory 'owner/repo/subdir@main' does not exist. See `?mighty.component::mighty_repo()` for repo specs.

