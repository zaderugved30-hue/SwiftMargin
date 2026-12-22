# Day 1 | From one order to a working database

Plan for 90–120 minutes, plus any installation time. Work in Windows PowerShell and pgAdmin. Keep the original CSVs unchanged.

## 1. Read one order by hand · 15 minutes

A dark store is a local warehouse for online deliveries. Ask whether the money collected on an order covers the costs directly caused by that order.

Look at the first order in `data/raw/orders.csv`. Find its three rows in `order_items.csv` using order_id 1. Look up each product in `products.csv`.

| Product | Quantity | Selling amount | Product cost |
| --- | ---: | ---: | ---: |
| P001 Milk | 1 | ₹66 | ₹54 |
| P002 Curd | 1 | ₹48 | ₹38 |
| P021 Rice | 1 | ₹110 | ₹88 |
| Total | 3 | ₹224 | ₹180 |

The customer pays ₹224 − ₹10 discount + ₹19 fee = ₹233. The store spends ₹180 on products, ₹38 on delivery and ₹7 on packing. Contribution is ₹8. The store must still pay for waste and fixed costs.

If you join orders to items and sum delivery costs immediately, the query will count ₹38 three times. Add the products first, then join their total to the order. This is why you need to understand what each row means before writing SQL.

## 2. Check tools and files · 15 minutes

Install [PostgreSQL for Windows](https://www.postgresql.org/download/windows/) with the server, pgAdmin 4 and command-line tools. Keep your database password private. Use the default port 5432 if available and remember any alternate port. Skip Stack Builder for this case study. Install [Git for Windows](https://git-scm.com/install/windows) if needed. [Power BI Desktop](https://learn.microsoft.com/en-us/power-bi/fundamentals/desktop-get-the-desktop) is needed on Day 5. Any text editor works.

Extract the ZIP once. Place the inner SwiftMargin folder directly on D drive, or adjust the path below. Do not overwrite a folder you already use. Run these commands inside PowerShell.

```powershell
Set-Location 'D:\SwiftMargin'
git --version
Get-ChildItem -Force
Get-ChildItem '.\data\raw\*.csv' | ForEach-Object {
    [pscustomobject]@{ File = $_.Name; Rows = (Import-Csv -LiteralPath $_.FullName | Measure-Object).Count }
}
```

Compare the six counts with the guide. Import-Csv treats the first line as column names. This check reads one record at a time and may take a moment. If the files are missing, check for a nested SwiftMargin folder. The correct directory contains README.md, .gitignore and the data folder.

## 3. Create a separate database · 10 minutes

Open pgAdmin 4. Expand Servers and connect to your local PostgreSQL server. Right-click Databases, choose Create → Database, enter `swiftmargin` and save. If it already exists, check that it belongs to this project before continuing. Right-click that database and open Query Tool. Run the following.

```sql
SELECT current_database(), current_user;
```

The first value must be swiftmargin. The second identifies your database user. If the first value is postgres, reopen Query Tool under swiftmargin. This prevents putting tables in the wrong database.

## 4. Create and import the stores table · 20 minutes

Use the Query Tool's file button to open `sql/01_create_stores.sql`. Execute the script. A schema groups related tables. The primary key identifies each store uniquely. TEXT keeps IDs like S01 intact. NOT NULL rejects missing values.

On a fresh database the script should return swiftmargin and 0. If it returns 12, verify the existing table before doing anything else. If another count appears, investigate before importing. Never import a second copy over an unexpected table.

1. Refresh Schemas. Expand raw → Tables and right-click stores.
2. Choose Import/Export Data. Select **Import** and browse to `D:\SwiftMargin\data\raw\stores.csv`.
3. Choose CSV and UTF8. Under Options set Header to Yes and Delimiter to comma. Leave quotation and escape settings at their CSV defaults.
4. Confirm the column order is store_id, area, city. Click OK and wait for success.

Header skips the column names. The delimiter separates the fields. CSV import uses column position, so checking the order prevents area and city from being swapped.

## 5. Verify the result · 10 minutes

Open `sql/02_validate_stores.sql` and highlight and execute each statement separately. Check all three results.

- 12 total rows, 12 unique store IDs, 3 cities and zero blank rows.
- Mumbai, Navi Mumbai and Pune have 4 stores each.
- S01 is Andheri in Mumbai and S07 is Kharghar in Navi Mumbai.

COUNT(*) counts records. DISTINCT removes repeats for that count. GROUP BY produces one result per city. ORDER BY makes the output easy to compare. A row count alone cannot reveal a swapped column.

## 6. Save the first GitHub checkpoint · 20 minutes

Open [GitHub's new repository page](https://github.com/new). Check the account under Owner. Name the repository SwiftMargin. Start private if you want time to review the work before sharing. Leave README, .gitignore and license unselected since the local project already has files. Create the repository and copy its HTTPS URL.

Use the following commands only for the first setup in a fresh extracted folder. Run them one block at a time. If a command fails, fix it before continuing.

```powershell
Set-Location 'D:\SwiftMargin'
git init -b main
git config user.name "Rugved Zade"
$Email = Read-Host 'Paste the GitHub no-reply email from Settings > Emails'
git config user.email "$Email"
git add .gitattributes .gitignore README.md data docs sql powerbi reports
git status --short
```

Git init starts local history. The two configuration commands set the author for this repository. Copy the no-reply address shown in [GitHub email settings](https://github.com/settings/emails) to prevent a privacy rejection. Git add selects the files. Check that the six synthetic CSVs and both SQL files are listed. Keep passwords, tokens and unrelated files out of commits.

```powershell
git commit -m "Day 1: Add synthetic data, store setup and validation queries"
$RepoUrl = Read-Host 'Paste the empty repository HTTPS URL ending in .git'
git remote add origin "$RepoUrl"
git remote -v
```

A commit is a local snapshot. Origin is the name of the GitHub destination. Verify its owner and repository before pushing. Use the normal GitHub browser sign-in if prompted.

```powershell
git push -u origin main
git status
git log -1 --oneline
```

Push uploads the snapshot and links the local main branch to GitHub. Refresh GitHub and verify that README.md, sql and data/raw appear. A clean local status by itself does not prove a push succeeded. Save the commit ID for your next chat.

## If something differs

| Symptom | Action |
| --- | --- |
| Git command unavailable | Reopen PowerShell after installation and try git --version. |
| raw.stores missing | Check the current database and refresh Schemas. Review the first SQL script's messages. |
| Duplicate key during import | Run the verification queries before retrying. A previous import may already be complete. |
| A row contains the word city | Header may have been off. Inspect the imported records before making corrections. |
| Git says origin already exists | Inspect git remote -v and check the project folder. Do not blindly replace it. |
| Push fails with GH007 | Verify the repository's no-reply email. For a single unpushed first commit, correct the email, run git commit --amend --reset-author --no-edit and retry the push. |
| Repository unavailable or push rejected | Check the owner, signed-in account and URL. If there are remote commits, inspect them before merging. Avoid a force push. |

## Finish

Record the counts, any errors and the latest commit ID. Use the Day 2 prompt from the project guide. Only stores should be loaded at this point.
