test_that("mighty_component", {
  component <- test_path("_components", "test_component.mustache")

  test_component <- mighty_component$new(
    template = readLines(component),
    id = "test"
  ) |>
    expect_no_condition() |>
    expect_s3_class("mighty_component")

  expect_snapshot(test_component)

  test_component$code |>
    expect_equal(
      "{{{domain}}}$NEWVAR <- {{{x1}}} * Y$B + {{{domain}}}$A - {{{x2}}}"
    )

  test_component$template |>
    expect_equal(readLines(component))

  test_component$type |>
    expect_equal("column")

  test_component$origin |>
    expect_equal("Derived")

  test_component$method |>
    expect_equal("Some method text")

  test_component$depends |>
    expect_s3_class("data.frame") |>
    expect_equal(
      data.frame(
        domain = c("{{{domain}}}", "Y"),
        column = c("A", "B")
      )
    )

  test_component$outputs |>
    expect_equal("NEWVAR")

  test_component$params |>
    expect_equal(
      data.frame(
        name = c(
          "domain",
          "x1",
          "x2"
        ),
        description = c(
          "`character` Name of new domain being created",
          "First input",
          "Second input"
        )
      )
    )

  test_component_rendered <- test_component$render(
    domain = "domain",
    x1 = 1,
    x2 = 2
  ) |>
    expect_no_condition() |>
    expect_s3_class("mighty_component_rendered")

  expect_snapshot(test_component_rendered)

  test_component_rendered$code |>
    expect_equal(
      "domain$NEWVAR <- 1 * Y$B + domain$A - 2"
    )

  grepl(pattern = "\\{\\{|\\}\\}", x = test_component_rendered$template) |>
    any() |>
    expect_false()

  test_component_rendered$type |>
    expect_equal("column")

  test_component_rendered$origin |>
    expect_equal("Derived")

  test_component_rendered$method |>
    expect_equal("Some method text")

  test_component_rendered$depends |>
    expect_s3_class("data.frame") |>
    expect_equal(
      data.frame(
        domain = c("domain", "Y"),
        column = c("A", "B")
      )
    )

  test_component_rendered$outputs |>
    expect_equal("NEWVAR")

  test_component_rendered$params |>
    expect_equal(
      data.frame(
        name = character(0),
        description = character(0)
      )
    )

  test_component_rendered$render() |>
    expect_equal(test_component_rendered)
})

test_that("@origin and @method are required", {
  template <- c(
    "#' @title My test component",
    "#' @description desc",
    "#' @type column",
    "#' @origin Derived",
    "#' @method Some method text",
    "#' @outputs NEWVAR",
    "#' @code",
    "{{{domain}}}$NEWVAR <- 1"
  )

  mighty_component$new(template = template, id = "test") |>
    expect_no_condition()

  mighty_component$new(
    template = template[-grep("@origin", template)],
    id = "test"
  ) |>
    expect_error(regexp = "Multiple or no matches found for tag: origin")

  mighty_component$new(
    template = template[-grep("@method", template)],
    id = "test"
  ) |>
    expect_error(regexp = "Multiple or no matches found for tag: method")
})

test_that("@code tag must appear exactly once", {
  template <- c(
    "#' @title Code tag example",
    "#' @description Example.",
    "#' @param domain `character` Name of the domain",
    "#' @type column",
    "#' @origin Derived",
    "#' @method Constant",
    "#' @outputs MYCOL",
    "{{{domain}}}$MYCOL <- 1"
  )

  mighty_component$new(template = template, id = "test") |>
    expect_error(
      regexp = "Template must contain exactly one `@code` tag; found 0\\."
    )

  mighty_component$new(
    template = append(template, c("#' @code", "#' @code"), 7),
    id = "test"
  ) |>
    expect_error(
      regexp = "Template must contain exactly one `@code` tag; found 2\\."
    )

  mighty_component$new(
    template = append(template, "#' @code_extra", 7),
    id = "test"
  ) |>
    expect_error(
      regexp = "Template must contain exactly one `@code` tag; found 0\\."
    )

  mighty_component$new(
    template = append(template, "#' @code   ", 7),
    id = "test"
  ) |>
    expect_no_condition()

  f_none <- withr::local_tempfile(fileext = ".mustache", lines = template)
  get_rendered_component(f_none, list(domain = "ADSL")) |>
    expect_error(
      regexp = "Template must contain exactly one `@code` tag; found 0\\."
    )

  f_two <- withr::local_tempfile(
    fileext = ".mustache",
    lines = append(template, c("#' @code", "#' @code"), 7)
  )
  get_rendered_component(f_two, list(domain = "ADSL")) |>
    expect_error(
      regexp = "Template must contain exactly one `@code` tag; found 2\\."
    )

  wrap_subset_marker(template, list(domain = "ADSL", subset = "TRUE")) |>
    expect_error(
      regexp = "Template must contain exactly one `@code` tag; found 0\\."
    )

  wrap_subset_marker(
    append(template, c("#' @code", "#' @code"), 7),
    list(domain = "ADSL", subset = "TRUE")
  ) |>
    expect_error(
      regexp = "Template must contain exactly one `@code` tag; found 2\\."
    )
})

test_that("get_tags", {
  get_tag(template = "#' @mytag content", tag = "mytag") |>
    expect_equal("content")

  get_tags(
    template = c(
      "#' @mytag content1",
      "#' @mytag content2",
      "something else",
      "#' @myothertag content",
      "#' @mytag content3"
    ),
    tag = "mytag"
  ) |>
    expect_equal(c("content1", "content2", "content3"))

  get_tags(
    template = c("#' @myothertag content", "also unrelated"),
    tag = "mytag"
  ) |>
    expect_equal(character(0))
})

test_that("get_tag", {
  get_tag(template = "#' @mytag myvalue", tag = "mytag") |>
    expect_equal("myvalue")

  get_tag(
    template = c("#' @mytag myvalue", "#' @myothertag myothervalue"),
    tag = "mytag"
  ) |>
    expect_equal("myvalue")

  get_tag(
    template = c("#' @mytag myvalue", "#' @mytag myothervalue"),
    tag = "mytag"
  ) |>
    expect_error(regexp = "Multiple or no matches found for tag")

  get_tag(
    template = c("#' @mytag myvalue", "#' @mytag myothervalue"),
    tag = "myothertag"
  ) |>
    expect_error(regexp = "Multiple or no matches found for tag")

  get_tag(template = "#' @mytag", tag = "mytag") |>
    expect_error(regexp = "@mytag tag must not be empty")

  get_tag(template = "#' @mytag   ", tag = "mytag") |>
    expect_error(regexp = "@mytag tag must not be empty")
})

test_that("tags_to_params", {
  tags_to_params("myparam myvalue") |>
    expect_equal(
      data.frame(
        name = "myparam",
        description = "myvalue"
      )
    )

  tags_to_params(c("tag1 value1", "tag2 value2")) |>
    expect_equal(
      data.frame(
        name = c("tag1", "tag2"),
        description = c("value1", "value2")
      )
    )
})

test_that("tags_to_depends", {
  tags_to_depends("mydata myvariable") |>
    expect_equal(
      data.frame(domain = "mydata", column = "myvariable")
    )

  tags_to_depends(c("data1 var1", "data2 var2")) |>
    expect_equal(
      data.frame(
        domain = c("data1", "data2"),
        column = c("var1", "var2")
      )
    )

  tags_to_depends(character(0)) |>
    expect_s3_class("data.frame") |>
    expect_named(c("domain", "column")) |>
    nrow() |>
    expect_equal(0)

  tags_to_depends("USUBJID") |>
    expect_error("must have both a domain and column")

  tags_to_depends(c("data1 var1", "USUBJID")) |>
    expect_error("must have both a domain and column")
})

test_that("print", {
  test_path("_components", "test_component.mustache") |>
    get_component() |>
    print() |>
    expect_invisible() |>
    expect_s3_class("mighty_component") |>
    expect_snapshot()
})

test_that("create_bullets", {
  create_bullets(
    header = "nothing to list",
    bullets = character(0)
  ) |>
    expect_no_message()

  create_bullets(
    header = "mytest",
    bullets = c("first item", "second item")
  ) |>
    expect_snapshot()
})

test_that("render", {
  test_component <- test_path("_components", "test_component.mustache") |>
    get_component()

  eval_method(
    x = test_component,
    method = "render",
    args = list(x1 = 5, 2)
  ) |>
    expect_error(
      regexp = "All parameters must be named"
    )

  eval_method(
    x = test_component,
    method = "render",
    args = list(x1 = 5)
  ) |>
    expect_error(
      regexp = "Parameter names not matching component requirements"
    )

  eval_method(
    x = test_component,
    method = "render",
    args = list(domain = "domain", x1 = 5, x2 = 4)
  ) |>
    expect_no_condition()
})

test_that("document", {
  skip_if_not_installed("knitr")
  withr::local_options(mighty.component.verbosity_level = "verbose")

  test_component <- test_path("_components", "test_component.mustache") |>
    get_component()

  expect_snapshot(test_component$document())

  docs <- test_component$document() |>
    suppressMessages() |>
    expect_invisible()

  docs |>
    expect_type("character") |>
    expect_length(1)

  test_component$document() |>
    suppressMessages() |>
    expect_silent()

  withr::with_options(
    new = list(mighty.component.verbosity_level = "quiet"),
    code = test_component$document()
  ) |>
    expect_silent() |>
    expect_equal(docs)
})
