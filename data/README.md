# Data guide

This directory provides the summary tables and bibliography accompanying *A Comprehensive Survey of Ensemble Clustering*. All CSV files use UTF-8 encoding. Join benchmark tables using the `M` (method variant) and `D` (dataset) identifiers.

## Benchmark tables

| Files | Unit and interpretation |
| --- | --- |
| [Papers](papers.csv) · [Screening](audit.csv) · [Annual counts](annual_counts.csv) | Fig. 1 counts each retained paper once by publication year. The screening record documents 581 kept, 22 merged, 2 excluded, and 2 cross-check additions (583 unique papers in total). Use the `subcategory` column for taxonomy grouping. |
| [Variants](variants.csv) · [Code](code.csv) · [Datasets](datasets.csv) | Maps each variant ID (`M1`–`M76`) to its paper ID and Table S2 setup. Local implementation paths are relative to the repository root. Table S1 provides profiles for all 86 datasets (`D1`–`D86`, with `Glass` at `D28`). |
| [Scores](scores.csv) · [Common means](methods40.csv) · [Available means](methods86.csv) | One row per variant–dataset pair; unavailable pairs leave the metric columns empty. Table 5 reports means on the common set (`D1`–`D40`), and Table S5 reports available-case means and completion counts across `D1`–`D86`. |
| [Times](runtime.csv) · [Category means](averages.csv) | Single-run consensus times in seconds for all 3,040 pairs on `D1`–`D40`. `MeanSec` and `MedSec` summarize each variant across the 40 datasets. Fig. 5 plots category means, and Fig. 6a uses variant medians for the time axis and Pareto frontier. |
| [Tuned dimensions](dimensions.csv) · [Fixed settings](calibration.csv) | Fig. 7 and Table S4. `Dimensions` counts searched hyperparameters (a value of `0` may still include preset constants). Each fixed configuration maximizes the product of the six mean metrics over `D1`–`D40`; `Change` is fixed minus per-dataset `Avg6`. |
| [Target count](target_k.csv) | Fig. 6b. `Offset` is the target cluster count minus the reference class count. `MeanShift` is the mean change in `Avg6`, and `MeanAbsoluteShift` averages the absolute shift. `All` uses all eligible datasets at each offset; `CommonOffsets` fixes the 21 datasets valid across `−2`, `−1`, `+1`, and `+2`. |
| [Generator and noise results by category](category_metrics.csv) · [By variant](variant_base_noise_metrics.csv) | Tables S6–S7. `KM`, `SP`, and `GM` use clean k-means, spectral, and Gaussian mixture base partitions. `N10`–`N80` randomly perturb the stated percentage of k-means base assignments. |
| [Dataset SDs](std.csv) · [Variant SDs](variant_sd.csv) | Table S8. Within-dataset sample standard deviations across ten runs averaged over `D1`–`D40` for the 44 variants with complete per-run logs (1,760 pairs). `Avg6` SD is computed from each run's `Avg6`. |
| [Friedman](friedman.csv) · [Wilcoxon](wilcoxon.csv) | Table S9. Category-level paired analysis across `D1`–`D40` using all 76 variants (one category mean per dataset). Each metric includes 21 two-sided Wilcoxon signed-rank tests with Holm correction; `W`, `L`, and `T` denote wins, losses, and ties for `A` relative to `B`. |
| [Input comparison](input_comparison.csv) · [Per dataset](input_by_dataset.csv) | Table S10. Compares cluster-indicator (`Ind`) and original-feature (`Feat`) inputs across 6 representation-enhancement variants × 40 datasets × 10 trials. `Delta` equals `Feat` minus `Ind`, and `SD` summarizes within-dataset ten-run variation in `Avg6`. |
| [Scaling experiment](scalability.csv) | Fig. S4. Single-run consensus times (in seconds, 20 base partitions) across five workloads up to 1,000,000 samples (`LR` denotes Letter Recognition; `ResCE` on `TB1M` uses a memory-efficient implementation, completing in 4,215.156 s). |

## Literature selection

The literature search covered DBLP, IEEE Xplore, ACM Digital Library, ScienceDirect, SpringerLink, Google Scholar, and citation tracing using search terms including *ensemble clustering*, *clustering ensemble*, *cluster ensemble*, *consensus clustering*, and *clustering aggregation*. The survey retains English-language, peer-reviewed publications in which combining multiple partitions is central to the method, analysis, or application, excluding incidental mentions and unrelated work.

Starting from 605 initial entries, title and identifier deduplication merged 22 duplicates, eligibility screening excluded 1 non-English article and 1 unverified preprint, and taxonomy/benchmark cross-checking added 2 core studies, resulting in 583 unique papers (2001–2025). Each retained paper is counted once using its journal issue year or conference year.

<a id="protocol-and-limits"></a>
## Evaluation protocol and notes

The main benchmark samples 20 base partitions per trial from a pool of 100 k-means clusterings, averages performance across ten trials, and sets the consensus target cluster count to the reference class count. `Avg6` assigns equal weight to NMI, ARI, F1, Purity, ACC, and Kappa, with F1 computed from per-run precision and recall. Rankings in Table 5 use unrounded `Avg6` means.

In the fixed-hyperparameter study (Fig. 7, Table S4), each tuned variant's single global configuration is calibrated over `D1`–`D40` by maximizing the product of the six mean metrics. This quantifies the performance impact of removing per-dataset tuning on the common benchmark; fully label-free and out-of-distribution parameter selection remain important open directions discussed in Section 8.6. Consistent with Section 7.4 of the paper, GTLEC (`M9`) and TMEC (`M23`) are sensitive to sample ordering on class-ordered datasets, which should be taken into account when interpreting their rankings.

For the main benchmark (Table 5), `M65`, `M69`, and `M70` use concatenated binary cluster-indicator matrices, `M66` treats base partitions as separate views, and `M67` and `M68` execute their consensus modules directly. In the dedicated input-mode comparison (Table S10), `M67` and `M68` train their feature encoders under both indicator and raw-feature inputs; results should therefore be interpreted within each respective protocol.

Runtime measurements reflect single consensus runs of the evaluated implementations in their benchmark environments (`M65`, `M66`, `M69`, and `M70` were executed with GPU acceleration as recorded in `runtime.csv`, and the remaining 72 variants on CPU). In the scalability experiment (Fig. S4), all six scalable methods completed workloads up to 1,000,000 samples (`TB1M`); because dataset dimensionality, class count, and partition structure vary across the five workloads, these timings reflect observed scaling behavior rather than fixed capacity ceilings.

## Verification

Run `python tools/verify.py` to recompute means, runtime summaries, Holm-adjusted p-values, and input-mode comparisons. Pass `--pdf` (with Poppler's `pdftotext` on `PATH`) to verify all 76 rows of Table 5 and Table S5 against the accompanying PDFs.

Run `python tools/catalog.py` from the repository root (Python 3.10+) to validate annual counts, variant mappings, and local code paths, and to regenerate the bibliography and code tables in `README.md`. The released CSVs contain aggregated metrics and metadata; reproducing the full benchmark requires the underlying datasets and third-party implementations (which retain their respective original licenses).
