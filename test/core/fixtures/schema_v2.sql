CREATE TABLE "items" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "home_place" TEXT NOT NULL, "note" TEXT NOT NULL DEFAULT '', "photo_path" TEXT NULL, "icon" TEXT NULL, "search_text" TEXT NOT NULL, "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL);
CREATE TABLE "loans" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "direction" TEXT NOT NULL, "item_id" INTEGER NULL REFERENCES items (id) ON DELETE SET NULL, "item_name" TEXT NOT NULL, "person" TEXT NOT NULL, "lent_at" INTEGER NOT NULL, "due_at" INTEGER NULL, "returned_at" INTEGER NULL, "note" TEXT NOT NULL DEFAULT '', "search_text" TEXT NOT NULL, CHECK (direction = 'lentOut' OR item_id IS NULL), CHECK (due_at IS NULL OR due_at >= lent_at), CHECK (returned_at IS NULL OR returned_at >= lent_at));
CREATE TABLE "boards" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "photo_path" TEXT NULL, "photo_width" INTEGER NULL, "photo_height" INTEGER NULL, "search_text" TEXT NOT NULL, "created_at" INTEGER NOT NULL);
CREATE TABLE "circuits" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "board_id" INTEGER NOT NULL REFERENCES boards (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "name" TEXT NOT NULL, "area" TEXT NOT NULL DEFAULT '', "feeds" TEXT NOT NULL DEFAULT '', "x" REAL NULL, "y" REAL NULL, "search_text" TEXT NOT NULL, CHECK ((x IS NULL AND y IS NULL) OR (x BETWEEN 0 AND 1 AND y BETWEEN 0 AND 1)));
CREATE UNIQUE INDEX loans_one_active_per_item ON loans (item_id) WHERE returned_at IS NULL;
CREATE INDEX loans_returned_at ON loans (returned_at);
CREATE INDEX circuits_board ON circuits (board_id);
CREATE TRIGGER loans_lent_out_requires_item BEFORE INSERT ON loans
WHEN NEW.direction = 'lentOut' AND NEW.item_id IS NULL
BEGIN
  SELECT RAISE(ABORT, 'a lent-out loan must reference an item');
END;
