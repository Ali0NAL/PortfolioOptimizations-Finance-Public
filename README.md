# Portfolio Optimizations - Finance

This repository contains MATLAB datasets and MATLAB implementations used for
portfolio optimization experiments.

## Scope

Included:

- `Data/MatlabData`: Excel datasets used by the MATLAB scripts.
- `Scripts/MatlabScript`: MATLAB implementations of optimization algorithms.
- `Algoritmalar.jpg`: reference image used in the original project notes.

Excluded:

- Generated output workbooks.
- Old experiment folders.
- Python trial scripts.
- Compressed archives and temporary files.

## Important License Notice

This repository is public for academic review and transparency only.

The code and datasets are not open source. Copying, redistributing,
republishing, sublicensing, selling, or using this work in another project is
not permitted without prior written permission from the copyright holder.

See `LICENSE` and `NOTICE.md` before using any file in this repository.

## Project Structure

```text
Data/
  MatlabData/
    1v8/ ... 1v24/
    Orijinial/
Scripts/
  MatlabScript/
    ABC.m
    BA.m
    BBBC.m
    BBO.m
    BH.m
    CBO.m
    CFO.m
    DA.m
    DE.m
    ES.m
    FA.m
    GbSA.m
    GE.m
    GP.m
    GSA.m
    GWO.m
    HS.m
    ICA.m
    PBIL.m
    PSO.m
    SA.m
    SBA.m
    TLBO.m
    TS.m
```

## How To Run

1. Open MATLAB.
2. Set the MATLAB current folder to the repository root.
3. Open a script from `Scripts/MatlabScript`.
4. Run the selected `.m` file.

The scripts read Excel files from `Data/MatlabData` and write result workbooks
according to the output path defined inside each MATLAB script.

## Notes

- The optimization algorithms use randomized initialization and randomized
  update steps. Results can differ between runs unless a fixed random seed is
  added.
- The provided scripts are research/academic experiment scripts, not a packaged
  production library.
- Some scripts contain hard-coded dataset paths, sheet names, and output paths.

## Algorithms

The MATLAB scripts include implementations or experiment variants for:

ABC, BA, BBBC, BBO, BH, CBO, CFO, DA, DE, ES, FA, GbSA, GE, GP, GSA, GWO, HS,
ICA, PBIL, PSO, SA, SBA, TLBO, and TS.
