# Knits every NN_*.Rmd in this folder against one CSV, each in its own R session.
# Run: Rscript render_all.R path/to/CaseStudy1-data.csv

args <- commandArgs(trailingOnly = TRUE)
csv  <- normalizePath(if (length(args) > 0) args[1] else "CaseStudy1-data.csv", mustWork = TRUE)
here <- dirname(normalizePath(sub("^--file=", "",
          grep("^--file=", commandArgs(FALSE), value = TRUE)[1])))
files <- sort(list.files(here, pattern = "^[0-9]{2}_.*\\.Rmd$", full.names = TRUE))

ok <- sapply(files, function(f) {
  expr <- sprintf('rmarkdown::render(%s, params = list(csv = %s), quiet = TRUE)',
                  deparse(f), deparse(csv))
  status <- system2(file.path(R.home("bin"), "Rscript"), c("-e", shQuote(expr)))
  cat(sprintf("%-4s %s\n", if (status == 0) "OK" else "FAIL", basename(f)))
  status == 0
})
cat(sprintf("\n%d of %d figures rendered\n", sum(ok), length(ok)))
