#' Component repos
#' @description
#' * `mighty_repo()`: Create a component repo from a spec.
#' * `mighty_repo_class`: Abstract parent class of all component repos. It has
#'   no properties and cannot be created directly.
#'
#' Specs have the form `type::path`. Supported types:
#' * `local`: A local directory, e.g. `local::inst/examples`.
#'   A spec without a prefix is treated as local.
#' * `github`: A GitHub repository, e.g. `github::owner/repo/subdir@ref`.
#'   See [mighty_repo_github()].
#' * `url`: Raw files under a base URL, e.g.
#'   `url::https://example.com/components`. See [mighty_repo_url()].
#'
#' All repo types share one layout. A component `name` is the file
#' `<name>.R` or `<name>.mustache`, either directly in the repo or in a
#' directory named after the component (`<name>/<name>.R`). A name with an
#' extension only matches that file.
#'
#' @param spec `character(1)` repo spec. See description.
#' @returns `mighty_repo()`: An object inheriting from `mighty_repo_class`.
#' @examples
#' path <- system.file("examples", package = "mighty.component")
#' mighty_repo(path)
#' mighty_repo(paste0("local::", path))
#' @seealso [mighty_repo_local()], [mighty_repo_github()], [mighty_repo_url()],
#'   [mighty_repos()]
#' @export
mighty_repo <- function(spec) {
  check_string(spec)

  type <- if (grepl(pattern = "::", x = spec, fixed = TRUE)) {
    sub(pattern = "::.*", replacement = "", x = spec)
  } else {
    "local"
  }

  path <- sub(pattern = "^[^:]*::", replacement = "", x = spec)

  is_github_like <- !grepl(pattern = "::", x = spec, fixed = TRUE) &&
    grepl(
      pattern = "^[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9._-]+(/[^@]+)?(@.+)?$",
      x = spec,
      perl = TRUE
    )

  if (is_github_like) {
    return(
      rlang::try_fetch(
        mighty_repo_local(path = path),
        error = \(e) {
          cli::cli_abort(
            c(
              "Spec {.val {spec}} can't be used as a local repo.",
              i = "Did you mean {.val github::{spec}}?"
            ),
            parent = e
          )
        }
      )
    )
  }

  switch(
    EXPR = type,
    local = mighty_repo_local(path = path),
    github = mighty_repo_github(spec = path),
    url = mighty_repo_url(url = path),
    cli::cli_abort("Unknown repo type {.val {type}} in {.val {spec}}.")
  )
}

#' @rdname mighty_repo
#' @usage NULL
#' @export
mighty_repo_class <- S7::new_class(
  name = "mighty_repo_class",
  abstract = TRUE
)

#' @noRd
validate_string <- function(value) {
  if (length(value) != 1 || is.na(value) || !nzchar(value)) {
    "must be a single non-empty string"
  }
}
