# Turn content/projects/*.md and content/lab.yml into homepage sections.
# How to edit those files is described in content/README.md.

esc <- function(x) htmltools::htmlEscape(x, TRUE)
link_to <- function(text, url) if (is.null(url)) esc(text) else sprintf('<a href="%s">%s</a>', esc(url), esc(text))
raw_html <- function(...) cat("\n```{=html}\n", ..., "\n```\n", sep = "")

photo_path <- function(folder, file) {
  path <- file.path("assets/img", folder, file)
  if (!file.exists(path)) stop("Photo not found: ", path)
  path
}

print_projects <- function(pubs, dir = "content/projects") {
  files <- sort(list.files(dir, "^[^_].*\\.md$", full.names = TRUE))
  for (f in files) {
    lines <- readLines(f, encoding = "UTF-8", warn = FALSE)
    marks <- which(lines == "---")
    p <- yaml::yaml.load(paste(lines[(marks[1] + 1):(marks[2] - 1)], collapse = "\n"))
    blurb <- lines[-seq_len(marks[2])]

    picture <- if (is.null(p$photo)) sprintf('<div class="pic name" aria-hidden="true">%s</div>', esc(p$title)) else
      sprintf('<img class="pic" src="%s" alt="%s" loading="lazy">', photo_path("projects", p$photo), esc(p$photo_alt %or% ""))
    raw_html('<article class="project">', picture, '<div class="text"><h3>', esc(p$title), "</h3>",
             if (!is.null(p$subtitle)) paste0('<p class="sub">', esc(p$subtitle), "</p>"))
    cat("\n", blurb, "\n", sep = "\n")

    people <- vapply(p$collaborators, function(x) link_to(x$name, x$url), "")
    links <- vapply(p$links, function(x) link_to(x$text, x$url), "")
    fact <- function(label, x) if (length(x)) paste0("<dt>", label, "</dt><dd>", paste(x, collapse = ", "), "</dd>")
    papers <- vapply(p$papers, function(key) {
      hit <- Filter(function(e) e$id == key, pubs)
      if (length(hit) != 1) stop("No publication with key ", key, " (in ", f, ")")
      pub_item(hit[[1]], year = TRUE)
    }, "")
    raw_html("<dl>", fact("With", people), fact("Funded by", if (!is.null(p$funder)) esc(p$funder)),
             fact("More", links), "</dl>",
             if (length(papers)) paste0('<ul class="pubs">', paste(papers, collapse = ""), "</ul>"),
             "</div></article>")
  }
}

print_lab <- function(file = "content/lab.yml") {
  lab <- yaml::read_yaml(file)
  person <- function(x) {
    words <- strsplit(x$name, " ")[[1]]
    initials <- paste0(substr(words[c(1, length(words))], 1, 1), collapse = "")
    face <- if (is.null(x$photo)) sprintf('<span class="face" aria-hidden="true">%s</span>', initials) else
      sprintf('<img class="face" src="%s" alt="" loading="lazy">', photo_path("people", x$photo))
    paste0("<li>", face, "<div><h4>", link_to(x$name, x$url), "</h4>",
           if (!is.null(x$about)) paste0("<p>", esc(x$about), "</p>"), "</div></li>")
  }
  groups <- vapply(lab$groups, function(g) {
    if (!length(g$people)) return("")
    paste0('<div class="year"><h3>', esc(g$title), '</h3><ul class="people">',
           paste(vapply(g$people, person, ""), collapse = ""), "</ul></div>")
  }, "")
  raw_html('<p class="lead">', esc(trimws(lab$intro)), "</p>", paste(groups, collapse = "\n"))
}
