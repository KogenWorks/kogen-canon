1. Start with one disposable database. Roll back ordinary tests. Give concurrent fixtures distinct values for every globally unique key, even when their workspace IDs differ.
2. For committed writes, try a private schema per case. Set the search path on every connection, including external clients. Assert current_schema() before seeding and scope catalog queries to that schema.
3. Run real migrations for upgrade tests. If a test changes database-wide state, isolate it in a separate database. Close clients before cloning a migrated template or dropping a clone.
4. Budget connections across all worker pools, seeders and observers. Leave room for maintenance. Check for leaked roles, schemas and clients after success and failure. Measure wall time separately from database count.
