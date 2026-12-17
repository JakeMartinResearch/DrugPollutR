# Hosted app deployment

DrugPollutR is hosted on **Posit Connect Cloud** following its migration from
shinyapps.io on 17 December 2026.

- Public app: <https://jakemartinresearch-drugpollutr.share.connect.posit.cloud/>
- Connect Cloud content ID: `01a28232-213f-394a-3804-d621835456c1`
- Shiny app directory in this repository: `inst/app`
- Runtime files: `app.R`, `data/env_data.rds`, and `data/compound_key.rds`

## Updating the app

The Shiny app calls functions from the installed DrugPollutR package. Before
publishing a code update, install the intended GitHub commit of DrugPollutR in
the deployment library and verify that its `RemoteSha` matches that commit.
Check that `rsconnect::appDependencies()` resolves DrugPollutR to that GitHub
source, so the hosted app uses the same package code as the tested update.

Use an authenticated Connect Cloud account for the following commands. From
the repository root, the local deployment record can be redirected to the
existing content item with:

```r
rsconnect::migrateToConnectCloud(
  appPath = "inst/app",
  contentId = "01a28232-213f-394a-3804-d621835456c1"
)
```

Run that migration when establishing or repairing the local Connect Cloud
deployment record. It updates the local record; it does not upload new code.
For later app updates, publish the app directory to the existing content item:

```r
rsconnect::deployApp(
  appDir = "inst/app",
  appFiles = c("app.R", "data/env_data.rds", "data/compound_key.rds"),
  appId = "01a28232-213f-394a-3804-d621835456c1",
  server = "connect.posit.cloud",
  appMode = "shiny",
  launch.browser = FALSE,
  quarto = FALSE
)
```

If several Connect Cloud accounts are configured, supply the intended account
explicitly. Verify the hosted version, a compound search, a dose series, and
the downloads after publishing.

Pushing code to GitHub and publishing the app are separate steps in this
workflow. A GitHub push republishes automatically only when the Connect Cloud
content is connected to that repository and branch with **Automatically
publish on push** enabled. Do not assume the migration enabled that setting.

Historical scripts and deployment records under `sandpit/` describe earlier
shinyapps.io publications. Use the Connect Cloud destination above for future
updates. Keep local deployment records and credentials out of Git.

## Posit documentation

- [Migrate a deployment record](https://rstudio.github.io/rsconnect/reference/migrateToConnectCloud.html)
- [Deploy and update a Shiny app on Connect Cloud](https://docs.posit.co/connect-cloud/how-to/r/shiny-r.html)
