# Turn content/projects/*.md, content/lab.yml and content/metrics.yml into homepage sections.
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
  projects <- lapply(files, function(f) {
    lines <- readLines(f, encoding = "UTF-8", warn = FALSE)
    marks <- which(lines == "---")
    p <- yaml::yaml.load(paste(lines[(marks[1] + 1):(marks[2] - 1)], collapse = "\n"))
    if (is.null(p$summary)) stop("No summary in ", f)
    p$blurb <- lines[-seq_len(marks[2])]
    p$file <- f
    p$id <- paste0("project-", sub("^[0-9]+-", "", tools::file_path_sans_ext(basename(f))))
    p
  })

  # The cards
  raw_html('<ul class="cards">', paste(vapply(projects, function(p) paste0(
    "<li>", if (!is.null(p$icon)) sprintf('<img class="icon" src="%s" alt="">', photo_path("icons", p$icon)),
    '<div class="text"><h3>', esc(p$title), "</h3>", if (!is.null(p$subtitle)) paste0('<p class="sub">', esc(p$subtitle), "</p>"),
    "<p>", esc(p$summary), '</p></div><button type="button" class="button" data-opens="', p$id,
    '" aria-label="More about ', esc(p$title), '">More</button></li>'), ""), collapse = ""), "</ul>")

  # What each More button opens
  for (p in projects) {
    raw_html('<dialog class="project" id="', p$id, '" aria-labelledby="', p$id, '-title">',
             '<form method="dialog"><button class="close" aria-label="Close">&times;</button></form>',
             if (!is.null(p$photo)) sprintf('<img src="%s" alt="%s" loading="lazy">',
                                            photo_path("projects", p$photo), esc(p$photo_alt %or% "")),
             '<h3 id="', p$id, '-title">', esc(p$title), "</h3>",
             if (!is.null(p$subtitle)) paste0('<p class="sub">', esc(p$subtitle), "</p>"))
    cat("\n", p$blurb, "\n", sep = "\n")

    people <- vapply(p$collaborators, function(x) link_to(x$name, x$url), "")
    links <- vapply(p$links, function(x) link_to(x$text, x$url), "")
    fact <- function(label, x) if (length(x)) paste0("<dt>", label, "</dt><dd>", paste(x, collapse = ", "), "</dd>")
    papers <- vapply(p$papers, function(key) {
      hit <- Filter(function(e) e$id == key, pubs)
      # A renamed or deleted entry must not keep the rest of the site from updating
      if (!length(hit)) {
        cat("Left out: no publication with key ", key, " (in ", p$file, ")\n", sep = "", file = stderr())
        return("")
      }
      pub_item(hit[[1]])
    }, "")
    raw_html("<dl>", fact("With", people), fact("Funded by", if (!is.null(p$funder)) esc(p$funder)),
             fact("Links", links), "</dl>",
             if (length(papers)) paste0('<ul class="pubs">', paste(papers, collapse = ""), "</ul>"),
             "</dialog>")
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

print_metrics <- function(file = "content/metrics.yml", profile = "https://scholar.google.com/citations?user=aw5VPREAAAAJ&hl=en") {
  m <- yaml::read_yaml(file)
  figure <- function(label, x) if (!is.null(x)) paste0("<div><dt>", label, "</dt><dd>", esc(x), "</dd></div>")
  raw_html('<div class="metrics"><dl>', figure("Citations", m$citations), figure("h-index", m$h_index),
           figure("i10-index", m$i10_index), "</dl><p>", esc(trimws(m$disclaimer)), " Source: ",
           link_to("Google Scholar", profile), ", ", esc(m$as_of), ".</p></div>")
}
