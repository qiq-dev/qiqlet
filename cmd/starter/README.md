# My app

A guestbook, made with [qiqlet](https://github.com/qiq-dev/qiqlet), to change into an app of your own.

```sh
qiq run main.qiq             # serve it at http://127.0.0.1:8080
qiq test                     # run the tests
qiq wisp build               # after changing a template in templates/
qiq build main.qiq -o app    # make one program, with everything in it
```

- `app.qiq` has the pages, and `entries.qiq` the data and its rules.
- `templates/` has the HTML, as [wisp](https://github.com/qiq-dev/wisp) templates.
- `public/` has the files browsers ask for. They go in the program, so build or run it again after changing one.

To put it online, see [qiqlet's guide](https://github.com/qiq-dev/qiqlet/blob/main/DEPLOY.md).
