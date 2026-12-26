# Editing the homepage

After any change to the files below, run `quarto render` (or press Render in RStudio), then commit and push.

## Publications

On GitHub, open **Actions > Add a publication > Run workflow**, paste the DOI and press the green button. The details are looked up, the list is updated and the site is rebuilt, which takes a few minutes. Run `git pull` before you next work on your own computer.

- **Status** is `published` unless you choose `in press` or `under review`.
- When a preprint or in-press paper comes out, just add the new DOI. If the title is the same, it takes the old entry's place. If the title changed, also type some words of the old title in the last field.
- The citation figures above the list are in `content/metrics.yml`. Copy them from Google Scholar now and then, and change the date with them.
- To correct a detail, edit `assets/bib/publications_html.bib`. Work without a DOI is added there by hand.

## CV

Everything is in `content/cv.yml`: positions, education, funding, leadership and the summary paragraph. The CV section and `assets/pdf/CV_Timo_Roettger.pdf` are both rebuilt from it, and the PDF takes its publication list from the same place as the homepage. The look of the PDF is in `assets/cv/cv.typ`.

## Projects

One file per project in `content/projects/`. The number at the start of the file name sets the order. To add a project, copy a file and change it. To retire one, delete it or start its name with `_`.

    ---
    title: ICONIC
    subtitle: One line under the title
    summary: One sentence, shown on the card
    photo: my-photo.jpg              # in assets/img/projects/; leave out if none
    photo_alt: What the photo shows
    funder: Research Council of Norway, 2024–2028
    collaborators:
      - name: Bodo Winter
        url: https://...             # optional
    papers:                          # keys from assets/bib/publications_html.bib
      - faytak-etal_Bigteam_journalarticle_press
    links:
      - text: Project page
        url: https://...
    ---
    The blurb, in Markdown.

The card shows the title, subtitle and summary. Everything else opens with its More button.

## Lab

Everyone is in `content/lab.yml`. Photos go in `assets/img/people/`; without one, initials are shown. When someone leaves, move their entry to `Alumni`. A group with nobody in it is not shown.
