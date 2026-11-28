"""Rebuild bronze from every batch folder, in batch order. Also loads the injection manifest."""
import duckdb

from config import BATCH_DIR, WAREHOUSE_PATH
from load_bronze import load_batch


def main() -> None:
    batches = sorted(p for p in BATCH_DIR.iterdir() if p.is_dir())
    WAREHOUSE_PATH.parent.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect(str(WAREHOUSE_PATH))
    con.execute("DROP SCHEMA IF EXISTS bronze CASCADE")
    con.execute("CREATE SCHEMA bronze")
    for d in batches:
        loaded = load_batch(con, d, d.name, verbose=False)
        print(f"{d.name:28} orders={loaded.get('orders', 0):>6,}  tables={len(loaded)}")

    manifest = BATCH_DIR / "injected_manifest.csv"
    if manifest.exists():
        con.execute(
            "CREATE TABLE bronze.injected_manifest AS SELECT * FROM "
            f"read_csv('{manifest.as_posix()}', header=true, all_varchar=true)"
        )
        n = con.execute("SELECT count(*) FROM bronze.injected_manifest").fetchall()[0][0]
        print(f"\ninjected_manifest: {n} rows")
    con.close()
    print(f"{len(batches)} batches loaded into {WAREHOUSE_PATH}")


if __name__ == "__main__":
    main()