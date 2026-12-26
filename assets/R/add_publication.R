# Add a paper to assets/bib/publications_html.bib from its DOI.
#
#   Rscript assets/R/add_publication.R <doi> [status] [replaces]
#
# status    published (default), "in press" or "under review"
# replaces  a few words from the title of an entry this one takes over from,
#           for a preprint that came out under a different title. The same title,
#           or the same DOI, is recognised without it.
#
# The form on GitHub (Actions > Add a publication) runs this script.

bib_file <- "assets/bib/publications_html.bib"
`%or%` <- function(a, b) if (is.null(a) || !length(a) || is.na(a[[1]]) || !nzchar(a[[1]])) b else a
plain <- function(x) gsub("[^a-z0-9]", "", tolower(iconv(gsub("<[^>]+>", "", x), "UTF-8", "ASCII//TRANSLIT")))
clean_doi <- function(x) tolower(sub("^(https?://)?(dx\\.)?(doi\\.org/|doi:\\s*)", "", trimws(x), ignore.case = TRUE))

fetch_doi <- function(doi) {
  if (!grepl("^10\\.[0-9]{4,}/[^[:space:]\"'<>\\\\{}]+$", doi)) stop("This does not look like a DOI: ", doi, call. = FALSE)
  out <- tempfile()
  code <- system2("curl", c("-sSL", "--retry", "3", "--max-time", "60", "-o", shQuote(out), "-w", shQuote("%{http_code}"),
                            "-H", shQuote("Accept: application/vnd.citationstyles.csl+json"),
                            shQuote(paste0("https://doi.org/", doi))), stdout = TRUE)
  if (!identical(code, "200")) stop("doi.org found no record for ", doi, " (answer ", code, ")", call. = FALSE)
  jsonlite::fromJSON(out, simplifyVector = FALSE)
}

# Entries as line ranges, so the rest of the file stays exactly as it is
find_entries <- function(lines) {
  starts <- grep("^\\s*@[A-Za-z]+\\{", lines)
  lapply(starts, function(s) {
    depth <- cumsum(vapply(lines[s:length(lines)], function(l)
      nchar(gsub("[^{]", "", l)) - nchar(gsub("[^}]", "", l)), 1))
    text <- lines[s:(s + which(depth <= 0)[1] - 1)]
    field <- function(name) {
      l <- grep(paste0("^\\s*", name, "\\s*="), text, ignore.case = TRUE, value = TRUE)
      if (length(l)) gsub("^[^=]*=\\s*|[{}\"]|,\\s*$", "", l[length(l)]) else ""
    }
    list(from = s, to = s + length(text) - 1, key = sub("^\\s*@[A-Za-z]+\\{([^,]+),.*$", "\\1", text[1]),
         title = field("title"), doi = clean_doi(field("doi")))
  })
}

# rec[["issue"]], not rec$issue: R would fall back to "issued" when there is no issue
make_entry <- function(rec, doi, status, taken) {
  first <- function(x) if (!is.list(x)) x else if (length(x)) x[[1]]
  title <- trimws(gsub("[[:space:]\u00a0]+", " ", gsub("<[^>]+>", "", first(rec[["title"]]) %or% "")))
  if (!nzchar(title)) stop("The record for ", doi, " has no title", call. = FALSE)
  if (!length(rec[["author"]])) stop("The record for ", doi, " has no authors", call. = FALSE)
  authors <- vapply(rec[["author"]], function(a) {
    if (is.null(a$family)) return(paste0("{", a$literal %or% a$name %or% "", "}"))
    paste0(a$family, if (!is.null(a$given)) paste0(", ", a$given))
  }, "")
  # Catches a mistyped DOI before someone else's paper goes on the homepage
  if (!any(grepl("rottger|roettger", plain(authors)))) stop(doi, " is \"", title, "\", which does not list Roettger as an author", call. = FALSE)
  year <- as.character(unlist(rec[["issued"]]$`date-parts`)[1])
  if (status == "published" && is.na(year)) stop("The record for ", doi, " has no year", call. = FALSE)

  words <- strsplit(gsub("[^A-Za-z ]", "", iconv(title, "UTF-8", "ASCII//TRANSLIT")), " +")[[1]]
  word <- c(words[nchar(words) > 3], words, "Paper")[1]
  who <- plain(rec[["author"]][[1]]$family %or% rec[["author"]][[1]]$literal %or% "anon")
  if (length(authors) == 2) who <- paste0(who, "-", plain(rec[["author"]][[2]]$family %or% "other"))
  if (length(authors) > 2) who <- paste0(who, "-etal")
  tail <- switch(status, published = year, `in press` = "press", `under review` = "review")
  type <- if (identical(rec[["type"]], "book") || identical(rec[["type"]], "monograph")) "book" else "journalarticle"
  key <- paste(who, word, type, tail, sep = "_")
  n <- 1
  while (key %in% taken) { n <- n + 1; key <- paste(who, paste0(word, n), type, tail, sep = "_") }

  venue <- first(rec[["container-title"]]) %or% NULL
  safe <- function(x) gsub("([&%#])", "\\\\\\1", gsub("&amp;", "&", gsub("[{}\\\\]", "", x)))
  fields <- list(title = safe(title), author = gsub("([&%#])", "\\\\\\1", paste(authors, collapse = " and ")),
                 year = if (status == "under review") NULL else if (is.na(year)) NULL else year,
                 pubstate = if (status != "published") status,
                 journal = if (type != "book" && !is.null(venue)) safe(venue),
                 publisher = if (type == "book" || is.null(venue)) safe(first(rec[["institution"]])$name %or% rec[["group-title"]] %or% rec[["publisher"]] %or% ""),
                 volume = rec[["volume"]], number = rec[["issue"]],
                 pages = gsub("-+", "--", rec[["page"]] %or% rec[["article-number"]] %or% ""), doi = doi)
  fields <- Filter(function(x) !is.null(x) && nzchar(x), fields)
  kind <- if (type == "book") "book" else if (is.null(venue)) "misc" else "article"
  c(paste0("@", kind, "{", key, ","),
    paste0("  ", names(fields), " = {", unlist(fields), "}", c(rep(",", length(fields) - 1), "")), "}")
}

add_publication <- function(doi, status = "published", replaces = "", file = bib_file, fetch = fetch_doi) {
  status <- match.arg(status, c("published", "in press", "under review"))
  doi <- clean_doi(doi)
  rec <- fetch(doi)
  lines <- readLines(file, encoding = "UTF-8", warn = FALSE)
  entries <- find_entries(lines)
  title <- plain(unlist(rec[["title"]])[1] %or% "")

  hit <- if (nzchar(trimws(replaces)))
    Filter(function(e) grepl(plain(replaces), plain(e$title), fixed = TRUE), entries) else
    Filter(function(e) e$doi == doi || (nzchar(title) && plain(e$title) == title), entries)
  if (nzchar(trimws(replaces)) && length(hit) != 1)
    stop(length(hit), " entries match \"", replaces, "\"; use more or fewer words of the old title", call. = FALSE)
  if (length(hit) > 1) stop("Several entries already have this DOI or title: ",
                            paste(vapply(hit, `[[`, "", "key"), collapse = ", "), call. = FALSE)

  old <- if (length(hit)) hit[[1]]
  taken <- setdiff(vapply(entries, `[[`, "", "key"), old$key)
  entry <- make_entry(rec, doi, status, taken)
  key <- sub("^@[a-z]+\\{(.*),$", "\\1", entry[1])
  lines <- if (is.null(old)) append(lines, c(entry, ""), entries[[1]]$from - 1) else
    c(lines[seq_len(old$from - 1)], entry, lines[-seq_len(old$to)])
  writeLines(enc2utf8(lines), file, useBytes = TRUE)

  # Projects refer to papers by key
  if (!is.null(old) && old$key != key) for (f in list.files("content/projects", "\\.md$", full.names = TRUE)) {
    text <- readLines(f, encoding = "UTF-8", warn = FALSE)
    if (any(grepl(old$key, text, fixed = TRUE))) writeLines(enc2utf8(gsub(old$key, key, text, fixed = TRUE)), f, useBytes = TRUE)
  }
  message(if (is.null(old)) "Added " else paste0("Replaced ", old$key, " with "), key)
  invisible(entry)
}

if (sys.nframe() == 0) {
  args <- commandArgs(trailingOnly = TRUE)
  if (!length(args)) stop("Give a DOI")
  entry <- add_publication(args[1], args[2] %or% "published", args[3] %or% "")
  cat(entry, sep = "\n")
}
