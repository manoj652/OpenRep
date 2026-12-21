# Third-party data

## MoveKit Open Exercise Database

OpenRep's exercise library uses the MoveKit Open Exercise Database.

- Source: https://movekit-dev.github.io/exercise-database/ (repository: https://github.com/movekit-dev/exercise-database)
- Exercise metadata by MoveKit (https://movekit.com), licensed under
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- Changes: OpenRep reads the data as published. It does not alter the records; it only
  filters and displays them.

The CC BY 4.0 licence covers the **data only**. It grants no rights to MoveKit's media.
MoveKit states that the watermarked previews on `previews.movekit.com` (posters and videos)
are for local development, staging and evaluation only. For that reason:

- Release builds of OpenRep never load or show MoveKit images or videos.
- Debug builds have an off-by-default developer switch to view previews while developing.

If you want exercise images or videos in a shipped app, license MoveKit's media packs or use
media you have the rights to.

"ExerciseDB" is a trademark of its owner. Neither MoveKit nor OpenRep is affiliated with it.
