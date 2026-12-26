# Builds the PDF CV. Quarto runs this before each full render, see _quarto.yml.
source("assets/R/publications.R")
source("assets/R/cv.R")

dir.create(".quarto", showWarnings = FALSE)
data <- cv_publications(read_pubs("assets/bib/publications_html.bib"))
writeLines(jsonlite::toJSON(data, auto_unbox = TRUE), ".quarto/cv-publications.json", useBytes = TRUE)

quarto <- Sys.getenv("QUARTO_BIN_PATH")
quarto <- if (nzchar(quarto)) file.path(quarto, "quarto") else "quarto"
months <- c("January", "February", "March", "April", "May", "June", "July", "August",
            "September", "October", "November", "December")
updated <- paste(months[as.integer(format(Sys.Date(), "%m"))], format(Sys.Date(), "%Y"))
code <- system2(quarto, c("typst", "compile", "--root", ".", "--font-path", "assets/fonts",
                          "--input", shQuote(paste0("updated=", updated)),
                          "assets/cv/cv.typ", "assets/pdf/CV_Timo_Roettger.pdf"))
if (code != 0) stop("The CV could not be built")
