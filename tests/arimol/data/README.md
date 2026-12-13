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
