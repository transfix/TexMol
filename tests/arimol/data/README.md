# arimol's test fixtures

- `1grl.pdb`: PDB entry 1GRL, a subunit of the bacterial chaperonin GroEL (4,186 atoms: 547
  residues with their polar hydrogens; 19 helices and 11 sheet strands), as the Protein Data Bank
  distributed it in 1995, the copy libcvc's tests and demos read (its
  `examples/data/molecules/1grl.pdb`).

  Source: https://www.rcsb.org/structure/1GRL. Braig K, Otwinowski Z, Hegde R, Boisvert DC,
  Joachimiak A, Horwich AL, Sigler PB (1994), "The crystal structure of the bacterial chaperonin
  GroEL at 2.8 Å", Nature 371: 578-586. License: CC0 1.0 (the PDB archive's files are free of
  copyright restrictions); cite the structure's authors.

- `1bna.cif`: PDB entry 1BNA, the Drew-Dickerson B-DNA dodecamer (566 atoms: 486 in two chains
  and 80 waters), in PDBx/mmCIF as the RCSB serves it (`https://files.rcsb.org/download/1BNA.cif`,
  fetched 2026-12-12), the copy libcvc's mmCIF tests read (its `src/cvc/tests/data/mmcif/`).

  Source: https://www.rcsb.org/structure/1BNA. Drew HR, Wing RM, Takano T, Broka C, Tanaka S,
  Itakura K, Dickerson RE (1981), "Structure of a B-DNA dodecamer: conformation and dynamics",
  Proc Natl Acad Sci USA 78: 2179-2183. License: CC0 1.0; cite the structure's authors.

- `tiny.rawiv`: an 8 x 8 x 8 volume of bytes, and `tet.off`: a tetrahedron, the fixtures arirov's
  tests use (transfix/volrover's `tests/arirov/data`), for a volume and a surface beside the
  molecule.

- `1ACB_R_U.pqr` and `1ACB_L_U.pqr`: PDB entry 1ACB's receptor (3,576 atoms) and ligand (1,124
  atoms), unbound (`_R_U`, `_L_U`: the protein-protein docking benchmark's naming), with charges
  and radii, as PQR files PDB2PQR 1.3.0 wrote with the AMBER force field. They are F2Dock's own
  test inputs (transfix/F2Dock@62ee363, `tests/`), copied byte for byte.

  Source: https://github.com/transfix/F2Dock (`tests/1ACB_R_U.pqr`, `tests/1ACB_L_U.pqr`), from
  https://www.rcsb.org/structure/1ACB. License: LGPL-2.1, as F2Dock is; the structure is the PDB
  archive's, CC0 1.0 (cite the structure's authors).

- `1ACB_smoke_out.txt`: F2Dock's results docking that ligand to that receptor (its 1ACB smoke run,
  54 poses; best RMSD 16.1 Å at rank 18), the pose table libcvc's dock_results decoder and its tests
  read (transfix/libcvc v4.0.18, `src/cvc/tests/data/f2dock-goldens/1ACB_smoke_out.txt`, from
  transfix/libcvc#1882), copied byte for byte. F2Dock names its results `<name>_out.txt`, which
  arimol opens as `dock_results`. License: LGPL-2.1, as libcvc and F2Dock are.
