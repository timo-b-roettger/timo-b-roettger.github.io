# Turn the .bib file into the publication lists on the homepage.
# Needs only rmarkdown (and the pandoc that comes with Quarto).

`%or%` <- function(a, b) if (is.null(a) || !length(a) || !nzchar(a[[1]])) b else a

read_pubs <- function(file) {
  # Double braces keep titles capitalised exactly as they are in the .bib file
  bib <- readLines(file, encoding = "UTF-8", warn = FALSE)
  bib <- sub("^(\\s*title\\s*=\\s*)(\\{.*\\})(,?\\s*)$", "\\1{\\2}\\3", bib, ignore.case = TRUE)
  tmp <- tempfile(fileext = ".bib")
  writeLines(enc2utf8(bib), tmp, useBytes = TRUE)
  entries <- rmarkdown::pandoc_citeproc_convert(tmp, type = "list")
  lapply(entries, function(e) {
    e$title <- sub("\\.$", "", gsub("</?span[^>]*>", "", e$title))
    key <- strsplit(e$id, "_")[[1]]
    e$type_check <- key[3]
    e$status <- key[4]
    e$year <- suppressWarnings(as.integer(unlist(e$issued$`date-parts`)[1]))
    e
  })
}

author_line <- function(e) {
  who <- vapply(e$author, function(a) {
    if (!is.null(a$literal)) return(a$literal)
    given <- strsplit(a$given %or% "", "[ .]+")[[1]]
    initials <- paste0(substr(given[nzchar(given)], 1, 1), ".", collapse = " ")
    family <- paste(c(a$`non-dropping-particle`, a$`dropping-particle`, a$family), collapse = " ")
    trimws(paste(if (length(given)) initials, family))
  }, "")
  me <- grepl("R(oe|\u00f6)ttger$", who)
  who[me] <- paste0("<b>", who[me], "</b>")
  if (length(who) <= 6) return(paste(who, collapse = ", "))
  # Long author lists: the first three, and me wherever I am in the list
  pos <- which(me)[1]
  line <- paste(who[1:3], collapse = ", ")
  if (is.na(pos) || pos <= 3) return(paste0(line, " et al."))
  paste0(line, if (pos > 4) ", … ", if (pos == 4) ", ", who[pos],
         if (pos < length(who)) " et al.")
}

link_of <- function(e) {
  doi <- e$DOI %or% NULL
  if (is.null(doi)) return(e$URL %or% NULL)
  if (grepl("^http", doi)) doi else paste0("https://doi.org/", doi)
}

pub_item <- function(e, year = FALSE) {
  url <- link_of(e)
  title <- if (is.null(url)) e$title else
    sprintf('<a href="%s">%s</a>', htmltools::htmlEscape(url, TRUE), e$title)
  venue <- e$`container-title` %or% e$publisher %or% ""
  numbers <- paste0(e$volume %or% "", if (!is.null(e$volume) && !is.null(e[["issue"]])) paste0("(", e[["issue"]], ")"))
  where <- paste(c(if (nzchar(venue)) paste0("<i>", venue, "</i>"),
                   if (nzchar(numbers)) numbers), collapse = " ")
  if (!is.null(e$page)) where <- paste0(where, ", ", gsub("-+", "–", e$page))
  if (year) where <- paste(c(if (nzchar(where)) where, e$year), collapse = ", ")
  sprintf('<li><p class="t">%s</p><p class="a">%s</p>%s</li>', title, author_line(e),
          if (nzchar(where)) paste0('<p class="v">', where, "</p>") else "")
}

html_out <- function(...) cat("\n```{=html}\n", ..., "\n```\n", sep = "")

# A short hand-picked list, by the start of each title
print_selected <- function(pubs, titles) {
  items <- vapply(titles, function(t) {
    hit <- Filter(function(e) startsWith(tolower(gsub("<[^>]+>", "", e$title)), tolower(t)), pubs)
    if (length(hit) != 1) stop("Expected one publication titled: ", t)
    pub_item(hit[[1]], year = TRUE)
  }, "")
  html_out('<ul class="pubs">', items, "</ul>")
}

pub_group <- function(label, entries) {
  if (!length(entries)) return("")
  items <- vapply(entries, pub_item, "")
  paste0('<div class="year"><h3>', label, '</h3><ul class="pubs">',
         paste(items, collapse = "\n"), "</ul></div>\n")
}

# Everything, by year; years before `open_from` start folded
print_pubs <- function(pubs, open_from) {
  is <- function(type, status) Filter(function(e) e$type_check %in% type && e$status %in% status, pubs)
  published <- Filter(function(e) e$type_check %in% c("journalarticle", "book") &&
                        !e$status %in% c("press", "review", "preparation"), pubs)
  years <- sort(unique(vapply(published, function(e) e$year, 1L)), decreasing = TRUE)
  groups <- vapply(years, function(y) {
    pub_group(y, Filter(function(e) e$year == y, published))
  }, "")
  n_old <- sum(vapply(published, function(e) e$year < open_from, NA))
  html_out(
    pub_group("Under review", is("journalarticle", "review")),
    pub_group("In press", is("journalarticle", "press")),
    paste(groups[years >= open_from], collapse = ""),
    "<details><summary>Show ", n_old, " earlier publications, ", min(years), "–", open_from - 1, "</summary>",
    paste(groups[years < open_from], collapse = ""), "</details>"
  )
}
