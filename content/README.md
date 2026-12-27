# Editing the homepage

Everything here can be edited on GitHub: open a file, press the pencil, change it and press **Commit changes**. The site rebuilds itself, which takes a few minutes. If something is wrong with the change, GitHub emails you and the site stays as it was. The runs are listed under **Actions**.

Run `git pull` before you next work on your own computer.

## Publications

**Add a paper, or swap a preprint for the published version:** open **Actions > Add a publication > Run workflow** and paste the DOI. If the title is the same, the new entry takes the old one's place. If the title changed, also type some words of the old title in the last field.

**Change an existing entry:** edit [publications_html.bib](https://github.com/timo-b-roettger/timo-b-roettger.github.io/edit/main/assets/bib/publications_html.bib). The top of the file explains how. The list is in APA style, so write titles with capitals only for the first word, the word after a colon, and names. A title that came in with a DOI may need this. This is also where work without a DOI is added.

**Citation figures:** edit `content/metrics.yml`. Copy them from Google Scholar now and then, and change the date with them.

## CV

The button on the homepage opens `assets/pdf/New_CV_Timo_Roettger.pdf`. It does not update by itself. To update your CV, open [assets/pdf](https://github.com/timo-b-roettger/timo-b-roettger.github.io/tree/main/assets/pdf), press **Add file > Upload files** and upload the new PDF under exactly that name.

## Projects

One file per project in `content/projects/`. The number at the start of the file name sets the order. To add a project, copy a file and change it. To retire one, delete it or start its name with `_`.

    ---
    title: ICONIC
    subtitle: One line under the title
    summary: One sentence, shown on the card
    icon: kiki.svg                   # white picture in assets/img/icons/; leave out if none
    photo: my-photo.jpg              # in assets/img/projects/; leave out if none
    photo_alt: What the photo shows
    funder: Research Council of Norway, 2024–2028
    collaborators:
      - name: Bodo Winter
        url: https://...             # optional
    papers:                          # keys from assets/bib/publications_html.bib
      - faytak-etal_Team_journalarticle_2026
    links:
      - text: Project page
        url: https://...
    ---
    The blurb, in Markdown.

The card shows the title, subtitle and summary. Everything else opens with its More button.

## Lab

Everyone is in `content/lab.yml`. Photos go in `assets/img/people/`; without one, initials are shown. The page shows them round and in black and white. When someone leaves, move their entry to `Alumni`. A group with nobody in it is not shown.
