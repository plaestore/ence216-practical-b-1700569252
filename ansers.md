
`_refresh()` must call `setState()` because changing the database does not automatically update the Flutter UI.

Even though the new data is already saved in the database, Flutter will still show the old screen until it is told to rebuild.

`setState()` tells Flutter to rebuild the widget and display the updated data stored in `_students`.

Without `setState()`, the data would change in the database, but the screen would not update.

