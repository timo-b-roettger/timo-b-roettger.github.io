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

link_of <- function(e) {
  doi <- e$DOI %or% NULL
  if (is.null(doi)) return(e$URL %or% NULL)
  if (grepl("^http", doi)) doi else paste0("https://doi.org/", doi)
}

# The next two are for the PDF CV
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

venue_line <- function(e) {
  venue <- e$`container-title` %or% e$publisher %or% ""
  numbers <- paste0(e$volume %or% "", if (!is.null(e$volume) && !is.null(e[["issue"]])) paste0("(", e[["issue"]], ")"))
  where <- paste(c(if (nzchar(venue)) paste0("<i>", venue, "</i>"),
                   if (nzchar(numbers)) numbers), collapse = " ")
  if (!is.null(e$page)) where <- paste0(where, ", ", gsub("-+", "–", e$page))
  where
}

# Names the APA way, "Roettger, T. B.", with mine in bold
apa_names <- function(e) {
  who <- vapply(e$author, function(a) {
    if (!is.null(a$literal)) return(a$literal)
    given <- strsplit(a$given %or% "", "[ .]+")[[1]]
    initials <- vapply(strsplit(given[nzchar(given)], "-"), function(x)
      paste0(toupper(substr(x[nzchar(x)], 1, 1)), ".", collapse = "-"), "")
    family <- paste(c(a$`non-dropping-particle`, a$`dropping-particle`, a$family), collapse = " ")
    paste(c(family, if (length(initials)) paste(initials, collapse = " ")), collapse = ", ")
  }, "")
  me <- grepl("^R(oe|\u00f6)ttger,", who)
  who[me] <- paste0("<b>", who[me], "</b>")
  list(who = who, me = which(me)[1])
}

all_names <- function(who) {
  n <- length(who)
  if (n < 2) who else paste0(paste(who[-n], collapse = ", "), ", &amp; ", who[n])
}

# At most `show` names: the first ones, and me in my place, with … for the names left out
short_names <- function(who, me, show = 5) {
  if (length(who) <= show) return(all_names(who))
  if (is.na(me) || me <= show) return(paste0(paste(who[1:show], collapse = ", "), ", …"))
  paste0(paste(who[1:(show - 1)], collapse = ", "), ", … ", who[me], if (me < length(who)) ", …")
}

# One reference in APA style (7th edition)
pub_item <- function(e) {
  names <- apa_names(e)
  n <- length(names$who)
  short <- short_names(names$who, names$me)
  journal <- e$`container-title`
  title <- if (is.null(journal)) paste0("<i>", e$title, "</i>") else e$title
  source <- if (is.null(journal)) e$publisher else {
    pages <- gsub("-+", "–", e$page %or% "")
    issue <- if (!is.null(e[["issue"]])) paste0("(", e[["issue"]], ")")
    paste(c(paste0("<i>", paste(c(journal, e$volume), collapse = ", "), "</i>", if (!is.null(e$volume)) issue),
            if (nzchar(pages)) if (grepl("–", pages)) pages else paste("Article", pages)), collapse = ", ")
  }
  url <- link_of(e)
  if (!is.null(url)) url <- htmltools::htmlEscape(url, TRUE)
  paste0('<li><p class="ref">', short, " (", if (e$status == "published") e$year else e$status, '). <span class="t">',
         title, "</span>", if (!grepl("[.?!]$", e$title)) ".", if (length(source)) paste0(" ", source, "."),
         if (!is.null(url)) sprintf(' <a href="%s">%s</a>', url, url), "</p>",
         if (n > 5) paste0('<details class="authors"><summary><span class="more">View all authors</span>',
                           '<span class="less">Hide all authors</span></summary><p>',
                           all_names(names$who), "</p></details>"), "</li>")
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
