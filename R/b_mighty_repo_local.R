#' Local component repo
#' @description
#' A component repo in a local directory. See [mighty_repo()] for the
#' component layout. An error is raised if more than one file matches a
#' component.
#' @param path `character(1)` Path to an existing directory.
#' @returns A `mighty_repo_local` object.
#' @examples
#' path <- system.file("examples", package = "mighty.component")
#' mighty_repo_local(path = path)
#' @export
mighty_repo_local <- S7::new_class(
  name = "mighty_repo_local",
  parent = mighty_repo_class,
  properties = list(
    path = S7::new_property(
      class = S7::class_character,
      validator = \(value) {
        validate_string(value)
      }
    )
  ),
  constructor = function(path) {
    S7::new_object(S7::S7_object(), path = path)
  },
  validator = \(self) {
    validate_local(self)
  }
)

#' @noRd
validate_local <- function(self) {
  if (!dir.exists(self@path)) {
    cli::format_inline(
      "Directory {.path {self@path}} does not exist. ",
      "See {.help mighty.component::mighty_repo} for repo specs."
    )
  }
}

#' @noRd
S7::method(format, mighty_repo_local) <- function(x, ...) {
  paste0("local::", x@path)
}

#' @noRd
component_files <- function(path) {
  files <- list.files(path = path, pattern = "\\.(R|mustache)$")
  files[!dir.exists(file.path(path, files))]
}

#' @noRd
component_candidates <- function(component) {
  name <- sub(pattern = "\\.(R|mustache)$", replacement = "", x = component)
  candidates <- c(file.path(name, component), component)

  if (grepl(pattern = "\\.(R|mustache)$", x = component)) {
    return(candidates)
  }

  lapply(
    X = c(".mustache", ".R"),
    FUN = \(x) paste0(candidates, x)
  ) |>
    unlist()
}

#' @noRd
new_component <- function(template, file) {
  if (tools::file_ext(file) == "R") {
    check_custom_r(code = template)
  }

  mighty_component$new(
    template = template,
    id = tools::file_path_sans_ext(basename(file))
  )
}

#' @noRd
ids_from_files <- function(files) {
  ids <- files[grepl(pattern = "\\.(R|mustache)$", x = files)] |>
    tools::file_path_sans_ext()
  is_nested <- grepl(pattern = "^([^/]+)/\\1$", x = ids, perl = TRUE)
  ids <- c(
    ids[!grepl(pattern = "/", x = ids, fixed = TRUE)],
    dirname(ids[is_nested])
  )
  unique(ids[!startsWith(x = ids, prefix = "test-")])
}

#' @noRd
S7::method(component_ids, mighty_repo_local) <- function(repos) {
  dirs <- list.dirs(path = repos@path, full.names = FALSE, recursive = FALSE)
  nested <- lapply(
    X = dirs,
    FUN = \(dir) {
      file.path(dir, component_files(path = file.path(repos@path, dir)))
    }
  )

  ids_from_files(files = c(component_files(path = repos@path), unlist(nested)))
}

#' @noRd
S7::method(repo_find_component, mighty_repo_local) <- function(
  repos,
  component
) {
  file <- Filter(
    f = \(f) {
      basename(f) %in% component_files(path = file.path(repos@path, dirname(f)))
    },
    x = component_candidates(component = component)
  ) |>
    assert_single_match()

  if (!length(file)) {
    return(NULL)
  }

  template <- readLines(con = file.path(repos@path, file))

  new_component(template = template, file = file)
}
