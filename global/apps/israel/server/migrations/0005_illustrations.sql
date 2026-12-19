-- Private, read-only to the tutor. No client endpoints serve the media.
CREATE TABLE il_illustrations (
  filename TEXT PRIMARY KEY,
  jpeg TEXT NOT NULL
);
CREATE TABLE il_question_images (
  question TEXT PRIMARY KEY,
  filename TEXT NOT NULL REFERENCES il_illustrations(filename)
);
