# Editing the homepage

After any change, run `quarto render` (or press Render in RStudio), then commit and push.

## Projects

One file per project in `content/projects/`. The number at the start of the file name sets the order. To add a project, copy a file and change it. To retire one, delete it or start its name with `_`.

    ---
    title: ICONIC
    subtitle: One line under the title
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

## Lab

Everyone is in `content/lab.yml`. Photos go in `assets/img/people/`; without one, initials are shown. When someone leaves, move their entry to `Alumni`. A group with nobody in it is not shown.
