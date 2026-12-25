-- CreateTable
CREATE TABLE "stored_files" (
    "storage_key" VARCHAR(255) NOT NULL,
    "data" BYTEA NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "stored_files_pkey" PRIMARY KEY ("storage_key")
);
