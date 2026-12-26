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
    e$shown <- !e$type %in% c("paper-conference", "report")
    e$status <- e[["status"]] %or% "published"
    e$year <- suppressWarnings(as.integer(unlist(e$issued$`date-parts`) %or% NA))[1]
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

venue_line <- function(e, year = FALSE) {
  venue <- e$`container-title` %or% e$publisher %or% ""
  numbers <- paste0(e$volume %or% "", if (!is.null(e$volume) && !is.null(e[["issue"]])) paste0("(", e[["issue"]], ")"))
  where <- paste(c(if (nzchar(venue)) paste0("<i>", venue, "</i>"),
                   if (nzchar(numbers)) numbers), collapse = " ")
  if (!is.null(e$page)) where <- paste0(where, ", ", gsub("-+", "–", e$page))
  if (year) where <- paste(c(if (nzchar(where)) where, e$year), collapse = ", ")
  where
}

pub_item <- function(e, year = FALSE) {
  url <- link_of(e)
  title <- if (is.null(url)) e$title else
    sprintf('<a href="%s">%s</a>', htmltools::htmlEscape(url, TRUE), e$title)
  where <- venue_line(e, year)
  sprintf('<li><p class="t">%s</p><p class="a">%s</p>%s</li>', title, author_line(e),
          if (nzchar(where)) paste0('<p class="v">', where, "</p>") else "")
}

# Under review, in press, then each year from the latest
pub_groups <- function(pubs) {
  is <- function(status) Filter(function(e) e$shown && e$status == status, pubs)
  published <- is("published")
  no_year <- Filter(function(e) is.na(e$year), published)
  if (length(no_year)) stop("Needs a year, or a pubstate: ", no_year[[1]]$id)
  years <- sort(unique(vapply(published, function(e) e$year, 1L)), decreasing = TRUE)
  groups <- c(list(list(label = "Under review", year = Inf, entries = is("under review")),
                   list(label = "In press", year = Inf, entries = is("in press"))),
              lapply(years, function(y) list(label = y, year = y, entries = Filter(function(e) e$year == y, published))))
  Filter(function(g) length(g$entries) > 0, groups)
}

# Everything on the homepage; years before `open_from` start folded
print_pubs <- function(pubs, open_from) {
  groups <- pub_groups(pubs)
  html <- function(gs) paste(vapply(gs, function(g) paste0(
    '<div class="year"><h3>', g$label, '</h3><ul class="pubs">',
    paste(vapply(g$entries, pub_item, ""), collapse = "\n"), "</ul></div>\n"), ""), collapse = "")
  old <- Filter(function(g) g$year < open_from, groups)
  raw_html(html(Filter(function(g) g$year >= open_from, groups)),
           if (length(old)) paste0("<details><summary>Show ", sum(lengths(lapply(old, `[[`, "entries"))),
                                   " earlier publications, ", old[[length(old)]]$year, "–", open_from - 1, "</summary>",
                                   html(old), "</details>"))
}
