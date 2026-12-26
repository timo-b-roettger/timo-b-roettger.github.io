# The CV section of the homepage, and the data for the PDF (assets/cv/cv.typ).
# The content is in content/cv.yml.

cv_html <- function(file = "content/cv.yml") {
  cv <- yaml::read_yaml(file)
  cv$sections <- Filter(function(s) !isTRUE(s$pdf_only), cv$sections)
  line <- function(x, class) if (!is.null(x)) sprintf('<p class="%s">%s</p>', class, esc(x))
  entry <- function(e) paste0('<li><span class="when">', esc(e$when), "</span><div>", line(e$title, "t"),
                              line(e$place, "a"), line(e$note, "a"), "</div></li>")
  groups <- vapply(cv$sections, function(s) paste0(
    '<div class="year"><h3>', esc(s$title), '</h3><ul class="pubs cv">',
    paste(vapply(s$entries, entry, ""), collapse = ""), "</ul></div>"), "")
  raw_html(paste(groups, collapse = "\n"))
}

# Publications as plain data for Typst, which gets no HTML
cv_publications <- function(pubs) {
  text <- function(x) {
    x <- gsub("<[^>]+>", "", x)
    for (i in list(c("&lt;", "<"), c("&gt;", ">"), c("&quot;", '"'), c("&amp;", "&"))) x <- gsub(i[1], i[2], x, fixed = TRUE)
    x
  }
  one <- function(e) {
    bits <- strsplit(author_line(e), "<b>|</b>")[[1]]  # every second piece is my name
    list(title = text(e$title), url = link_of(e) %or% "", venue = text(venue_line(e)),
         authors = lapply(seq_along(bits), function(i) list(text = text(bits[i]), me = i %% 2 == 0)))
  }
  lapply(pub_groups(pubs), function(g) list(label = as.character(g$label), items = lapply(g$entries, one)))
}
