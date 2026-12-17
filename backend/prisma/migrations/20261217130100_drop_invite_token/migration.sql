-- Invitations are now accepted from the in-app list (GET /me/invitations), not via emailed tokens.
DROP INDEX "business_members_invite_token_hash_key";
ALTER TABLE "business_members" DROP COLUMN "invite_token_hash";
