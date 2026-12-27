# The publication list for the PDF CV (assets/cv/cv.typ).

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
